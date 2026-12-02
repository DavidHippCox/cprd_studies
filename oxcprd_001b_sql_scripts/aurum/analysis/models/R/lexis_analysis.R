# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# Lexis mortality workflow: raw patients, attained-age intervals, fit/curves/save.
# Loaded by ../load_models.R; do not source implementation modules individually.
# Read top to bottom: raw-input entry, prepared-patient jobs, single-model stages.

# Public raw-input Lexis entry point. Prepare patient-level birth-year and
# covariate data here; interval expansion occurs later for each fitted model.
mortality_lexis_main <- function(
  output_dir = config$output_dir, config = mortality_lexis_config(),
  data = NULL, settings = database_settings(),
  allow_existing = FALSE
) {
  validate_model_config(config)
  check_output_directory(output_dir, allow_existing)
  if (is.null(data)) data <- read_model_database(config, settings)
  input_source <- attr(data, "input_source")
  prepared_patients <- prepare_mortality_lexis(data, config)
  attr(prepared_patients, "input_source") <- input_source
  run_mortality_lexis(prepared_patients, config, output_dir, allow_existing)
}

# Input: patients prepared by prepare_mortality_lexis(), before interval rows.
# Select patients before each model expansion. Preserve running/completed
# manifest checkpoints, PH reports and per-patient curve standardisation.
run_mortality_lexis <- function(
  prepared_data, config, output_dir = config$output_dir,
  allow_existing = FALSE
) {
  check_output_directory(output_dir, allow_existing)
  # Validate/setup this run before constructing its selected patient jobs.
  config$output_dir <- output_dir
  adjustment_covariates <- config$covariates$death
  adjustment_covariates <-
    adjustment_covariates[names(adjustment_covariates) %in% config$adjustments]
  required_covariates <- unique(unlist(adjustment_covariates, use.names = FALSE))
  validate_model_config(config)
  require_columns(prepared_data, required_covariates)
  ensure_output_directory(output_dir)
  model_progress("Results folder: ", normalizePath(output_dir, mustWork = FALSE))
  write_run_metadata( output_dir, config, attr(prepared_data, "input_source"),
    data.frame(
      analysis_plan = config$analysis_plan, analysis_variant = config$analysis_variant,
      n_input = nrow(prepared_data),
      time_scale = mortality_time_scale(mortality_landmark_days(config)),
      time_offset_days = mortality_landmark_days(config),
      initial_start_day = if (mortality_landmark_days(config) > 0) 0 else -0.5,
      age_method = "Time-varying categorical attained-age bands",
      birth_date_assumption = "1 January of recorded birth year",
      created = as.character(Sys.time()) ) )
  if (isTRUE(config$save_input)) {
    saveRDS(prepared_data, file.path(output_dir, "analysis_data.rds"))
  }
  model_progress("Exporting descriptive survival curves.")
  descriptive_curve_diagnostics <- export_survival_curves(prepared_data, output_dir, config)
  model_progress("Descriptive survival curve exports complete.")
  outcome_definition <- outcome_config(config)[[1L]]
  endpoint_patients <- make_endpoint(prepared_data, outcome_definition)
  model_jobs_table <- build_model_jobs(config)
  model_jobs_table <- write_model_jobs(model_jobs_table, output_dir)
  # Select patient samples explicitly; fitting keeps method-specific stages visible.
  model_results <- missingness_reports <- list()
  for (comparison_group in unique(model_jobs_table$comparison)) {
    comparison_selection <- comparison_data(endpoint_patients, outcome_definition,
      comparison_group)
    eligible_patients <- comparison_selection$candidates
    if (length(required_covariates)) {
      missingness_reports[[length(missingness_reports) + 1L]] <- data.frame(
        outcome = "death", comparison = paste0(comparison_group, "_vs_A"),
        variable = required_covariates, n_candidates = nrow(eligible_patients),
        n_missing = vapply(eligible_patients[required_covariates],
          function(covariate_values) sum(is.na(covariate_values)), integer(1)) )
    }
    common_analysis_sample <- if (config$complete_cases == "common") {
      select_analysis_sample(eligible_patients, required_covariates)
    }
    for (job_index in which(model_jobs_table$comparison == comparison_group)) {
      adjustment_level <- model_jobs_table$adjustment[job_index]
      model_covariates <- adjustment_covariates[[adjustment_level]]
      analysis_sample <- if (config$complete_cases == "common") {
        common_analysis_sample
      } else {
        select_analysis_sample(eligible_patients, model_covariates)
      }
      model_report_record <- model_report(
        comparison_selection, analysis_sample$analysis_patients, analysis_sample$n_excluded,
        outcome_definition, comparison_group, adjustment_level, "cox",
        model_covariates
      )
      model_report_record$formula <- paste(deparse(model_formula(
        model_covariates, "Surv(tstart, tstop, event)"
      )), collapse = " ")
      model_report_record$analysis_plan <- config$analysis_plan
      model_report_record$analysis_variant <- config$analysis_variant
      model_report_record$time_scale <- mortality_time_scale(mortality_landmark_days(config))
      model_report_record$age_breaks <- paste(config$age_breaks, collapse = ",")
      model_report_record$person_years <- sum(analysis_sample$analysis_patients$time) / 365.25
      model_report_record$index_day_deaths <-
        sum(analysis_sample$analysis_patients$followup == 0 & analysis_sample$analysis_patients$death_event == 1)
      model_report_record$n_excluded_index_day_deaths <-
        sum(comparison_selection$data$followup == 0 & comparison_selection$data$death_event == 1)
      model_report_record$n_zero_time_censored <-
        sum(analysis_sample$analysis_patients$time == 0 & analysis_sample$analysis_patients$event == 0)
      model_report_record$initial_start_day <- if (mortality_landmark_days(config) > 0) 0 else -0.5
      model_progress(
        "Mortality ", config$analysis_variant, ": ", comparison_group, " / ", adjustment_level,
        " (", nrow(analysis_sample$analysis_patients), " patients)."
      )
      model_jobs_table$status[job_index] <- "running"
      model_jobs_table <- write_model_jobs(model_jobs_table, output_dir)
      model_result <- fit_and_save_mortality_lexis(
        analysis_sample$analysis_patients, model_covariates,
        model_report_record, output_dir,
        config
      )
      model_results[[length(model_results) + 1L]] <- model_result
      model_jobs_table$status[job_index] <- model_result$diagnostics$status
      output_tables <- write_model_tables( lapply(model_results, `[[`, "estimates"),
        lapply(model_results, `[[`, "diagnostics"), lapply(model_results, `[[`, "ph_tests"),
        missingness_reports,
        output_dir
      )
      model_jobs_table <- write_model_jobs(model_jobs_table, output_dir)
    }
  }
  if (!is.null(descriptive_curve_diagnostics) &&
    any(descriptive_curve_diagnostics$status != "ok")) {
    model_progress("Review curve_diagnostics.csv for descriptive curve errors.")
  }
  model_progress( nrow(output_tables$diagnostics), " mortality fits attempted; ",
    sum(output_tables$diagnostics$status == "failed"),
    " failed. Review diagnostics.csv."
  )
  landmark_results <- run_landmark_sensitivity(prepared_data, config,
    output_dir, allow_existing, run_mortality_lexis)
  if (!is.null(landmark_results)) output_tables$landmark <- landmark_results
  invisible(output_tables)
}

# Input: one row per selected mortality patient before interval expansion.
# Expand the patient's age path, fit once, then retain the existing early
# archive checkpoint before diagnostics and curves. Return unchanged tables;
# archived interval IDs and patient IDs continue to represent different units.
fit_and_save_mortality_lexis <- function(sample, covariates, report,
                                         output_dir, config) {
  analysis_patients <- sample
  # Expand and archive only the predictors and patient path for this model.
  analysis_patients <- analysis_patients[unique(c(
    "patid", "yob_date", "dementia_index_date",
    intersect(c("analysis_origin_date", "landmark_days"), names(analysis_patients)),
    "time", "event", "exposure",
    covariates
  ))]
  # Stage 1: expand the age intervals and fit with caller-visible row IDs.
  interval_model_rows <- NULL
  model_label <- paste(report$comparison, report$adjustment, sep = " / ")
  fit_started_seconds <- proc.time()[["elapsed"]]
  fit_attempt <- capture_model_fit(
    {
      model_progress("Lexis expansion: ", model_label, " (", nrow(analysis_patients),
        " patients).")
      interval_model_rows <- expand_mortality_lexis(analysis_patients, config$age_breaks)
      model_progress( "Lexis expansion complete: ", nrow(interval_model_rows),
        " intervals; ", round(proc.time()[["elapsed"]] - fit_started_seconds, 1),
        " seconds."
      )
      model_progress("Fitting Lexis Cox model: ", model_label, ".")
      fit_mortality_lexis(interval_model_rows, covariates)
    },
    instability_pattern = "infinite|did not converge|numerically 0 or 1"
  )
  model_result <- fit_attempt$result
  warning_messages <- fit_attempt$warning_messages
  report$n_intervals <- if (is.null(interval_model_rows)) NA_integer_ else nrow(interval_model_rows)
  has_unstable_fit_warning <- fit_attempt$has_unstable_fit_warning
  if (inherits(model_result, "error") || has_unstable_fit_warning) {
    report$status <- "failed"
    report$notes <- paste(unique(c(warning_messages, if (inherits(model_result, "error")) {
      conditionMessage(model_result)
    } else {
      "Unstable fit; estimates withheld."
    })), collapse = "; ")
    model_progress("Lexis model failed: ", model_label, ": ", report$notes)
    return(list(estimates = NULL, diagnostics = report, ph_tests = NULL))
  }
  model_progress(
    "Lexis Cox fit complete: ", model_label, " (",
    paste(model_result$fit$iter, collapse = ","), " iterations)."
  )
  # Stage 2: retain patient IDs, interval IDs and model-specific metadata.
  model_log_likelihood <- stats::logLik(model_result$fit)
  report$log_likelihood <- as.numeric(model_log_likelihood)
  report$model_df <- attr(model_log_likelihood, "df")
  report$AIC <- stats::AIC(model_result$fit)
  model_result$metadata <- report
  model_result$cohort <- analysis_patients
  model_result$patient_ids <- analysis_patients$patid
  model_result$interval_ids <- interval_model_rows$patid
  model_result$age_breaks <- config$age_breaks
  model_file_key <- model_key(report$outcome, report$comparison, report$adjustment, "cox")
  outcome_directory_path <- outcome_directory(output_dir, "death")
  coefficient_metadata <- report[c(
    "analysis_plan", "analysis_variant", "analysis_type", "landmark_days", "time_scale",
    "outcome", "comparison", "adjustment", "adjustment_label",
    "method",
    "variance_method"
  )]
  # Preserve a reusable fit if later diagnostics or curves are interrupted.
  if (isTRUE(config$save_fits)) {
    report$fit_file <- file.path("death", paste0(model_file_key, ".rds"))
    model_result$metadata <- report
    model_progress("Saving fitted Lexis model before diagnostics: ", model_label, ".")
    saveRDS(model_result, file.path(output_dir, report$fit_file))
    model_progress("Lexis model saved: ", report$fit_file, ".")
  }
  # Stage 3: assess PH after the unchanged early model archive checkpoint.
  ph_test_table <- NULL
  model_progress("Lexis PH test: ", model_label, ".")
  ph_test <- calculate_cox_ph(model_result$fit)
  if (inherits(ph_test, "error")) {
    warning_messages <- c(warning_messages, paste("PH diagnostic:", conditionMessage(ph_test)))
  } else {
    model_result$ph <- ph_test
    ph_test_table <- cox_ph_table(ph_test, coefficient_metadata)
    if (isTRUE(config$ph_plots) &&
      report$adjustment %in% config$ph_adjustments) {
      model_progress("Lexis PH plots: ", model_label, ".")
      ph_plot_result <- tryCatch(save_ph_plots(ph_test,
        file.path(outcome_directory_path, paste0(model_file_key, "_ph.pdf")),
        fit = model_result$fit, metadata = coefficient_metadata,
        config = config
      ), error = identity)
      if (inherits(ph_plot_result, "error")) warning_messages <- c(warning_messages,
        paste("PH plot:", conditionMessage(ph_plot_result)))
    }
  }
  # Stage 4: integrate complete patient age paths, then average once per patient.
  if ("death" %in% adjusted_curve_ids(config)) {
    model_progress( "Lexis adjusted curves: ", model_label, " (", nrow(analysis_patients),
      " patient trajectories per exposure group)."
    )
    curve_export_result <- tryCatch(save_mortality_lexis_curve(model_result, output_dir, config),
      error = identity)
    if (inherits(curve_export_result, "error")) {
      warning_messages <- c(warning_messages, paste("Adjusted curve:",
        conditionMessage(curve_export_result)))
    } else {
      report$adjusted_curve_file <- curve_export_result
    }
  }
  # Stage 5: update the archive with diagnostics at the existing final checkpoint.
  if (length(warning_messages)) report$status <- "warning"
  report$notes <- paste(unique(warning_messages), collapse = "; ")
  if (isTRUE(config$save_fits)) {
    report$fit_file <- file.path("death", paste0(model_file_key, ".rds"))
    model_result$metadata <- report
    model_progress("Saving Lexis model with diagnostics: ", model_label, ".")
    saveRDS(model_result, file.path(output_dir, report$fit_file))
  }
  model_progress(
    "Lexis model complete: ", model_label, "; status = ", report$status,
    "; ", round(proc.time()[["elapsed"]] - fit_started_seconds, 1),
    " seconds."
  )
  list( estimates = cbind(coefficient_metadata, model_result$coefficients),
    diagnostics = report,
    ph_tests = ph_test_table
  )
}

