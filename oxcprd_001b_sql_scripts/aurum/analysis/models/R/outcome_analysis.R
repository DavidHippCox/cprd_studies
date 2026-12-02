# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# Outcome workflow: raw patients, selected model jobs, fit/diagnostics/save.
# Loaded by ../load_models.R; do not source implementation modules individually.
# Read top to bottom: raw-input entry, prepared-patient jobs, single-model stages.

# Read and prepare raw data once; run_models() also accepts a saved prepared cohort.
# Keep output_dir and config first for existing callers.
# Public raw-input entry point for v2 outcomes. data is an optional raw patient
# table; a database read occurs only when it is NULL. Prepare once, preserve
# input-source metadata, and delegate fitting/writing to run_models().
model_main <- function(
  output_dir = config$output_dir, config = model_config(), data = NULL,
  settings = database_settings(),
  allow_existing = FALSE
) {
  validate_model_config(config)
  check_output_directory(output_dir, allow_existing = allow_existing)
  if (is.null(data)) {
    model_progress("Reading model data from database.")
    data <- read_model_database(config, settings)
  }
  model_progress("Preparing analysis data (", nrow(data), " input rows).")
  input_source <- attr(data, "input_source")
  prepared_patients <- prepare_data(data, config)
  attr(prepared_patients, "input_source") <- input_source
  run_models(prepared_patients, config, output_dir, allow_existing = allow_existing)
}

# Mortality-only baseline-age Cox entry point for the v3.1 plan.
mortality_cox_main <- function(
  output_dir = config$output_dir, config = mortality_cox_config(), data = NULL,
  settings = database_settings(), allow_existing = FALSE
) {
  model_main(output_dir = output_dir, config = config, data = data,
    settings = settings, allow_existing = allow_existing)
}

# Fit from prepare_data() output or readRDS("analysis_data.rds").
# New fits require a fresh results directory unless reuse is explicitly requested.
# Input: prepared patient rows from prepare_data(), with age-centre metadata.
# Run the explicit outcome/comparison/adjustment jobs. Common complete cases
# are selected within each outcome/comparison. Existing output table schemas
# and per-outcome checkpoint timing are retained.
run_models <- function(
  prepared_data, config, output_dir = config$output_dir,
  allow_existing = FALSE
) {
  run_started_seconds <- proc.time()[["elapsed"]]
  validate_model_config(config)
  check_output_directory(output_dir, allow_existing = allow_existing)
  # Validate/setup this run before constructing its selected patient jobs.
  config$output_dir <- output_dir
  prepared_patients <- prepared_data
  age_centre <- attr(prepared_patients, "age_centre")
  if (length(age_centre) != 1L || !is.finite(age_centre)) {
    stop("Supply prepared data from prepare_data() or a saved analysis_data.rds.")
  }
  outcome_definitions <- outcome_config(config)
  model_jobs_table <- build_model_jobs(config)
  adjustment_covariates_by_family <- lapply(config$covariates,
    function(family_covariate_sets) {
      family_covariate_sets[names(family_covariate_sets) %in% config$adjustments]
    })
  # Check each covariate once, before writing a partial results folder.
  outcome_families <- unique(vapply(outcome_definitions,
    function(outcome_definition) outcome_definition$family, character(1)))
  require_columns(
    prepared_patients,
    unique(unlist(adjustment_covariates_by_family[outcome_families], use.names = FALSE)) )
  ensure_output_directory(output_dir)
  model_progress("Results folder: ", normalizePath(output_dir, mustWork = FALSE))
  write_run_metadata(
    output_dir, config, input_source = attr(prepared_patients, "input_source"),
    run_info = data.frame(age_centre = age_centre, n_input = nrow(prepared_patients),
      analysis_plan = config$analysis_plan,
      mortality_landmark_days = mortality_landmark_days(config),
      mortality_time_scale = mortality_time_scale(mortality_landmark_days(config)),
      created = as.character(Sys.time())))
  model_jobs_table <- write_model_jobs(model_jobs_table, output_dir, na = "")
  if (config$save_input) {
    model_progress("Saving prepared cohort to analysis_data.rds.")
    saveRDS(prepared_patients, file.path(output_dir, "analysis_data.rds"))
  }
  model_progress("Exporting descriptive survival curves.")
  descriptive_curve_diagnostics <- export_survival_curves(prepared_patients, output_dir,
    config)
  model_progress("Descriptive survival curve exports complete.")

  # Select patient samples explicitly; fitting keeps method-specific stages visible.
  model_results <- missingness_reports <- list()
  for (outcome_definition in outcome_definitions) {
    model_progress("Preparing outcome: ", outcome_definition$id, ".")
    endpoint_patients <- make_endpoint(prepared_patients, outcome_definition)
    family_adjustment_covariates <- adjustment_covariates_by_family[[outcome_definition$family]]
    required_covariates <- unique(unlist(family_adjustment_covariates, use.names = FALSE))
    outcome_job_indices <- which(model_jobs_table$outcome == outcome_definition$id)
    for (comparison_group in unique(model_jobs_table$comparison[outcome_job_indices])) {
      comparison_selection <- comparison_data(endpoint_patients, outcome_definition,
        comparison_group)
      eligible_patients <- comparison_selection$candidates
      if (length(required_covariates)) {
        missingness_reports[[length(missingness_reports) + 1L]] <- data.frame(
          outcome = outcome_definition$id, comparison = paste0(comparison_group, "_vs_A"),
          variable = required_covariates, n_candidates = nrow(eligible_patients),
          n_missing = vapply(
            eligible_patients[required_covariates],
            function(covariate_values) sum(is.na(covariate_values)), integer(1) ) )
      }
      common_analysis_sample <- if (config$complete_cases == "common") {
        select_analysis_sample(eligible_patients, required_covariates)
      }
      comparison_job_indices <-
        outcome_job_indices[model_jobs_table$comparison[outcome_job_indices] == comparison_group]
      for (adjustment_level in unique(model_jobs_table$adjustment[comparison_job_indices])) {
        model_covariates <- family_adjustment_covariates[[adjustment_level]]
        analysis_sample <- if (config$complete_cases == "common") {
          common_analysis_sample
        } else {
          select_analysis_sample(eligible_patients, model_covariates)
        }
        adjustment_job_indices <- comparison_job_indices[
          model_jobs_table$adjustment[comparison_job_indices] == adjustment_level
        ]
        for (job_index in adjustment_job_indices) {
          model_report_record <- model_report(
            comparison_selection, analysis_sample$analysis_patients, analysis_sample$n_excluded,
            outcome_definition, comparison_group, adjustment_level,
            model_jobs_table$method[job_index],
            model_covariates
          )
          model_report_record$analysis_variant <- if (outcome_definition$family == "death") {
            "v3.1_cox"
          } else "v3.1_outcomes"
          model_result <- fit_and_save_model(
            analysis_sample$analysis_patients, model_covariates, model_report_record, output_dir,
            config, age_centre
          )
          model_results[[length(model_results) + 1L]] <- model_result
          model_jobs_table$status[job_index] <- model_result$diagnostics$status
        }
      }
    }
    # Checkpoint tables after each endpoint; models have already been saved.
    model_progress("Saving summary tables after outcome: ", outcome_definition$id, ".")
    output_tables <- write_model_tables(
      lapply(model_results, `[[`, "estimates"), lapply(model_results, `[[`, "diagnostics"),
      lapply(model_results, `[[`, "ph_tests"), missingness_reports,
      output_dir
    )
    model_jobs_table <- write_model_jobs(model_jobs_table, output_dir, na = "")
  }
  model_progress( nrow(output_tables$diagnostics), " model fits attempted; ",
    sum(output_tables$diagnostics$status == "failed"),
    " failed. Total elapsed = ", round(proc.time()[["elapsed"]] - run_started_seconds, 1),
    " s. Review diagnostics.csv and PH plots."
  )
  if (!is.null(descriptive_curve_diagnostics) &&
    any(descriptive_curve_diagnostics$status != "ok")) {
    model_progress("Some curve exports failed; review curve_diagnostics.csv.")
  }
  landmark_results <- run_landmark_sensitivity(prepared_patients, config,
    output_dir, allow_existing, run_models)
  if (!is.null(landmark_results)) output_tables$landmark <- landmark_results
  invisible(output_tables)
}

# Input: one row per selected analysis patient and the existing model report.
# Fit a v2 outcome model, calculate its applicable diagnostics/curves and
# save using the existing schemas and checkpoint order. Return the current
# estimates, diagnostics and PH-table list; this function writes run artifacts.
fit_and_save_model <- function(sample, covariates, report, output_dir, config, age_centre) {
  analysis_patients <- sample
  fit_started_seconds <- proc.time()[["elapsed"]]
  model_label <- paste(report$outcome, report$comparison, report$adjustment,
    report$method,
    sep = " / "
  )
  coefficient_metadata <- report[c(
    "analysis_plan", "analysis_variant", "analysis_type", "landmark_days", "time_scale",
    "outcome", "comparison", "adjustment", "adjustment_label", "method",
    "variance_method"
  )]
  model_file_key <- model_key(report$outcome, report$comparison, report$adjustment,
    report$method)
  outcome_directory_path <- outcome_directory(output_dir, report$outcome)
  model_progress("Fitting model: ", model_label, " (n = ", nrow(analysis_patients), ").")
  # Stage 1: fit and capture the original ordered warning messages.
  fit_attempt <- capture_model_fit( fit_model(analysis_patients, covariates, report$method),
    instability_pattern = "infinite|did not converge|numerically 0 or 1"
  )
  model_result <- fit_attempt$result
  warning_messages <- fit_attempt$warning_messages
  has_unstable_fit_warning <- fit_attempt$has_unstable_fit_warning
  if (inherits(model_result, "error") || has_unstable_fit_warning) {
    report$status <- "failed"
    failure_reason <- if (inherits(model_result, "error")) {
      conditionMessage(model_result)
    } else {
      "Unstable fit; estimates withheld."
    }
    report$notes <- paste(unique(c(warning_messages, failure_reason)), collapse = "; ")
    model_progress(
      "Model complete: ", model_label, " (status = failed; elapsed = ",
      round(proc.time()[["elapsed"]] - fit_started_seconds, 1), " s). ",
      failure_reason
    )
    return(list(estimates = NULL, diagnostics = report, ph_tests = NULL))
  }

  # Stage 2: assemble the existing fit statistics and archive metadata.
  model_log_likelihood <- stats::logLik(model_result$fit)
  report$log_likelihood <- as.numeric(model_log_likelihood)
  report$model_df <- attr(model_log_likelihood, "df")
  report$AIC <- stats::AIC(model_result$fit)
  model_result$metadata <- report
  model_result$age_centre <- age_centre
  # Stage 3: calculate PH diagnostics only for Cox models.
  ph_test_table <- NULL
  if (report$method == "cox") {
    model_progress("PH test: ", model_label, ".")
    ph_test <- calculate_cox_ph(model_result$fit)
    if (inherits(ph_test, "error")) {
      warning_messages <- c(warning_messages, paste("PH diagnostic:",
        conditionMessage(ph_test)))
    } else {
      model_result$ph <- ph_test
      ph_test_table <- cox_ph_table(ph_test, coefficient_metadata)
      if (config$ph_plots &&
        report$adjustment %in% config$ph_adjustments) {
        model_progress("PH plots: ", model_label, ".")
        ph_plot_result <- tryCatch(
          save_ph_plots(ph_test, file.path(outcome_directory_path, paste0(model_file_key,
            "_ph.pdf")),
          fit = model_result$fit, metadata = coefficient_metadata,
          config = config
          ),
          error = identity
        )
        if (inherits(ph_plot_result, "error")) {
          warning_messages <- c(warning_messages, paste("PH plot:",
            conditionMessage(ph_plot_result)))
        }
      }
    }
  }
  # Stage 4: calculate/export curves for the configured Cox jobs.
  if (report$method == "cox" && report$outcome %in% adjusted_curve_ids(config) &&

    (report$outcome == "death" || report$adjustment == "fully")) {
    model_progress("Adjusted curves: ", model_label, ".")
    curve_export_result <- tryCatch(save_adjusted_curve(model_result, output_dir, config),
      error = identity)
    if (inherits(curve_export_result, "error")) {
      warning_messages <- c(warning_messages, paste("Adjusted curve:",
        conditionMessage(curve_export_result)))
    } else {
      report$adjusted_curve_file <- curve_export_result
    }
  }
  # Stage 5: retain warning status and the original final archive checkpoint.
  if (length(warning_messages)) report$status <- "warning"
  report$notes <- paste(unique(warning_messages), collapse = "; ")
  if (config$save_fits) {
    model_progress("Saving model: ", model_label, ".")
    report$fit_file <- file.path(outcome_folder(report$outcome), paste0(model_file_key,
      ".rds"))
    model_result$metadata <- report
    model_result$patient_ids <- analysis_patients$patid
    saveRDS(model_result, file.path(output_dir, report$fit_file))
  }
  model_progress(
    "Model complete: ", model_label, " (status = ", report$status,
    "; elapsed = ", round(proc.time()[["elapsed"]] - fit_started_seconds, 1), " s)."
  )
  list( estimates = cbind(coefficient_metadata, model_result$coefficients),
    diagnostics = report,
    ph_tests = ph_test_table
  )
}

