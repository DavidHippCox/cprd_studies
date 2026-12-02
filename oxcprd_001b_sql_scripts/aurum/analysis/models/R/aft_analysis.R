# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# AFT mortality workflow: raw patients, selected distributions, fit/curves/save.
# Loaded by ../load_models.R; do not source implementation modules individually.
# Read top to bottom: raw-input entry, prepared-patient jobs, single-model stages.

# Public raw-input AFT entry point. Accept supplied raw patients or read them
# from the database, prepare covariates once, then run the AFT workflow.
mortality_aft_main <- function(
  output_dir = config$output_dir, config = mortality_aft_config(),
  data = NULL, settings = database_settings(),
  allow_existing = FALSE
) {
  validate_model_config(config)
  check_output_directory(output_dir, allow_existing)
  if (is.null(data)) data <- read_model_database(config, settings)
  input_source <- attr(data, "input_source")
  prepared_patients <- prepare_data(data, config)
  attr(prepared_patients, "input_source") <- input_source
  run_mortality_aft(prepared_patients, config, output_dir, allow_existing)
}

# Input: prepared patient rows, not likelihood-only rows. Keep the AFT job
# ordering and per-job table checkpoints; standardisation still includes
# selected patients who contribute zero at time zero to the likelihood.
run_mortality_aft <- function(
  prepared_data, config, output_dir = config$output_dir,
  allow_existing = FALSE
) {
  validate_model_config(config)
  check_output_directory(output_dir, allow_existing)
  # Validate/setup this run before constructing its selected patient jobs.
  config$output_dir <- output_dir
  adjustment_covariates <- config$covariates$death
  adjustment_covariates <-
    adjustment_covariates[names(adjustment_covariates) %in% config$adjustments]
  required_covariates <- unique(unlist(adjustment_covariates, use.names = FALSE))
  outcome_definition <- outcome_config(config)[[1L]]
  endpoint_patients <- make_endpoint(prepared_data, outcome_definition)
  require_columns(prepared_data, required_covariates)
  ensure_output_directory(output_dir)
  write_run_metadata(
    output_dir, config, attr(prepared_data, "input_source"),
    data.frame(
      analysis_plan = config$analysis_plan, analysis_variant = config$analysis_variant,
      model = "AFT", n_input = nrow(prepared_data),
      time_scale = mortality_time_scale(mortality_landmark_days(config)),
      time_offset_days = mortality_landmark_days(config),
      age_method = "Continuous age at diagnosis (centred years)",
      age_centre = attr(prepared_data, "age_centre"),
      zero_time = if (mortality_landmark_days(config) > 0) {
        "Exclude all deaths and censoring on or before the landmark"
      } else {
        "Exclude deaths; retain censored patients in cohort, with zero likelihood contribution"
      },
      created = as.character(Sys.time())
    )
  )
  if (isTRUE(config$save_input)) {
    saveRDS(prepared_data, file.path(
      output_dir,
      "analysis_data.rds"
    ))
  }
  model_jobs_table <- build_model_jobs(config, method = "aft")
  # Select patient samples explicitly; fitting keeps method-specific stages visible.
  model_results <- missingness_reports <- list()
  for (comparison_group in unique(model_jobs_table$comparison)) {
    comparison_selection <- comparison_data(
      endpoint_patients, outcome_definition,
      comparison_group
    )
    eligible_patients <- comparison_selection$candidates
    if (length(required_covariates)) {
      missingness_reports[[length(missingness_reports) + 1L]] <-
        data.frame(
          outcome = "death", comparison = paste0(comparison_group, "_vs_A"),
          variable = required_covariates, n_candidates = nrow(eligible_patients),
          n_missing = vapply(
            eligible_patients[required_covariates],
            function(covariate_values) sum(is.na(covariate_values)), integer(1)
          )
        )
    }
    common_analysis_sample <-
      if (config$complete_cases == "common") {
        select_analysis_sample(
          eligible_patients,
          required_covariates
        )
      }
    for (job_index in which(model_jobs_table$comparison == comparison_group)) {
      adjustment_level <- model_jobs_table$adjustment[job_index]
      distribution <- model_jobs_table$distribution[job_index]
      model_covariates <- adjustment_covariates[[adjustment_level]]
      analysis_sample <- if (config$complete_cases == "common") {
        common_analysis_sample
      } else {
        select_analysis_sample(eligible_patients, model_covariates)
      }
      model_report_record <- model_report(
        comparison_selection, analysis_sample$analysis_patients,
        analysis_sample$n_excluded,
        outcome_definition, comparison_group, adjustment_level, "aft", model_covariates
      )
      model_report_record$distribution <- distribution
      model_report_record$analysis_plan <- config$analysis_plan
      model_report_record$analysis_variant <- config$analysis_variant
      model_report_record$n_likelihood <- sum(analysis_sample$analysis_patients$time > 0)
      model_report_record$n_zero_time_censored <-
        sum(analysis_sample$analysis_patients$time == 0 & analysis_sample$analysis_patients$event == 0)
      model_report_record$n_excluded_index_day_deaths <-
        sum(comparison_selection$data$followup == 0 & comparison_selection$data$death_event == 1)
      model_report_record$scale <- NA_real_
      model_progress(
        "AFT: ", comparison_group, " / ", adjustment_level, " / ", distribution,
        "."
      )
      model_result <- fit_and_save_mortality_aft(
        analysis_sample$analysis_patients,
        model_covariates, model_report_record, output_dir, config
      )
      model_results[[length(model_results) + 1L]] <- model_result
      model_jobs_table$status[job_index] <- model_result$diagnostics$status
      model_jobs_table$available <- file.exists(file.path(
        output_dir,
        model_jobs_table$model_file
      ))
      output_tables <- list(
        estimates = do.call(rbind, lapply(model_results, `[[`, "estimates")),
        diagnostics = do.call(rbind, lapply(model_results, `[[`, "diagnostics")),
        missingness = do.call(rbind, missingness_reports), model_jobs = model_jobs_table
      )
      write_model_csv_tables(output_tables, output_dir)
    }
  }
  landmark_results <- run_landmark_sensitivity(
    prepared_data, config,
    output_dir, allow_existing, run_mortality_aft
  )
  if (!is.null(landmark_results)) output_tables$landmark <- landmark_results
  invisible(output_tables)
}

# Input: one row per selected mortality patient, including day-zero censoring.
# The fitter selects likelihood patients; the retained cohort still supplies
# standardisation. Preserve fit/curve/archive order and return the existing
# estimates/diagnostics fields. File-writing side effects are explicit here.
fit_and_save_mortality_aft <- function(sample, covariates, report, output_dir, config) {
  analysis_patients <- sample
  # Stage 1: fit the selected AFT distribution and retain its warning rules.
  fit_attempt <- capture_model_fit(
    fit_mortality_aft(analysis_patients, covariates, report$distribution),
    instability_pattern = "did not converge|ran out of iterations|infinite"
  )
  model_result <- fit_attempt$result
  warning_messages <- fit_attempt$warning_messages
  has_unstable_fit_warning <- fit_attempt$has_unstable_fit_warning
  if (inherits(model_result, "error") || has_unstable_fit_warning) {
    report$status <- "failed"
    report$notes <- paste(unique(c(warning_messages, if (inherits(model_result, "error")) {
      conditionMessage(model_result)
    } else {
      "Unstable fit; estimates withheld."
    })), collapse = "; ")
    return(list(estimates = NULL, diagnostics = report))
  }
  # Stage 2: retain both cohort and likelihood-patient identities.
  model_log_likelihood <- stats::logLik(model_result$fit)
  report$log_likelihood <- as.numeric(model_log_likelihood)
  report$model_df <- attr(model_log_likelihood, "df")
  report$AIC <- stats::AIC(model_result$fit)
  report$scale <- model_result$fit$scale
  model_result$metadata <- report
  model_result$distribution <- report$distribution
  model_result$cohort <- analysis_patients[unique(c(
    "patid", "time", "event", "exposure",
    # reason for intersection from prepare_analysis_data.R
    intersect(
      c("dementia_index_date", "analysis_origin_date", "landmark_days"),
      names(analysis_patients)
    ), covariates
  ))]
  model_result$patient_ids <- analysis_patients$patid
  # likelihood_patient_ids <= patient_ids for AFT only
  # - we require person time to be greater than 0
  model_result$likelihood_patient_ids <- analysis_patients$patid[analysis_patients$time > 0]
  model_file_key <- model_key(
    "death", report$comparison, report$adjustment,
    paste0(report$distribution, "__aft")
  )
  # Stage 3: predict over all selected standardisation patients.
  if ("death" %in% adjusted_curve_ids(config)) {
    curve_export_result <- tryCatch(save_mortality_aft_curve(model_result, output_dir, config),
      error = identity
    )
    if (inherits(curve_export_result, "error")) {
      warning_messages <- c(warning_messages, paste(
        "AFT curve:",
        conditionMessage(curve_export_result)
      ))
    } else {
      report$adjusted_curve_file <- curve_export_result
    }
  }
  if (length(warning_messages)) report$status <- "warning"
  report$notes <- paste(unique(warning_messages), collapse = "; ")
  # Stage 4: save after curves, preserving the existing AFT checkpoint order.
  if (isTRUE(config$save_fits)) {
    report$fit_file <- file.path("death", paste0(model_file_key, ".rds"))
    model_result$metadata <- report
    outcome_directory_path <- outcome_directory(output_dir, "death")
    saveRDS(model_result, file.path(outcome_directory_path, paste0(model_file_key, ".rds")))
  }
  coefficient_metadata <- report[c(
    "analysis_plan", "analysis_variant",
    "analysis_type", "landmark_days", "time_scale",
    "outcome", "comparison", "adjustment", "adjustment_label",
    "method", "distribution", "variance_method"
  )]
  list(
    estimates = cbind(coefficient_metadata, model_result$coefficients),
    diagnostics = report
  )
}
