# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2, v3 and v3.1
# Model manifests, archive paths and CSV/RDS/PDF export operations.
# Loaded by ../load_models.R. Do not source other implementation files here.

write_model_tables <- function(estimates, diagnostics, ph_tests,
                               missingness, output_dir) {
  tables <- lapply(
    list(
      estimates = estimates, diagnostics = diagnostics,
      ph_tests = ph_tests, missingness = missingness
    ),
    function(rows) do.call(rbind, rows)
  )
  write_model_csv_tables(tables, output_dir, na = "")
  tables
}

save_curve_pdf <- function(curve, path) {
  grDevices::pdf(path, width = 8, height = 6.5, compress = TRUE, useDingbats = FALSE)
  on.exit(grDevices::dev.off())
  plot_saved_curve(curve)
  invisible(path)
}

save_curve_files <- function(curve, prefix) {
  time_context <- curve_time_context(metadata = curve$metadata, outcome = curve)
  for (field in names(time_context)) curve[[field]] <- time_context[[field]]
  saveRDS(curve, paste0(prefix, ".rds"))
  for (name in c("estimates", "timepoints", "risk_table", "median_survival")) {
    if (!is.null(curve[[name]])) {
      curve_table <- curve[[name]]
      for (field in c("landmark_days", "analysis_type", "time_origin")) {
        curve_table[[field]] <- rep(time_context[[field]], nrow(curve_table))
      }
      utils::write.csv(curve_table, paste0(prefix, "_", name, ".csv"),
        row.names = FALSE, na = ""
      )
    }
  }
  save_curve_pdf(curve, paste0(prefix, ".pdf"))
  invisible(curve)
}

save_adjusted_curve <- function(saved, output_dir, config = model_config()) {
  metadata <- saved$metadata
  directory <- outcome_directory(output_dir, metadata$outcome, "adjusted_curves")
  curve <- adjusted_survival_curve(saved, config)
  key <- cox_curve_key(curve$outcome, curve$comparison, curve$adjustment)
  save_curve_files(curve, file.path(directory, key))
  file.path(outcome_folder(metadata$outcome), "adjusted_curves", paste0(key, ".rds"))
}

save_mortality_aft_curve <- function(saved, output_dir, config) {
  survival_curve <- mortality_aft_survival_curve(saved, config)
  curve_directory <- outcome_directory(output_dir, "death", "adjusted_curves")
  curve_key <- paste("death", survival_curve$comparison, survival_curve$adjustment,
    survival_curve$distribution, "aft",
    sep = "__"
  )
  save_curve_files(survival_curve, file.path(curve_directory, curve_key))
  file.path("death", "adjusted_curves", paste0(curve_key, ".rds"))
}

save_mortality_lexis_curve <- function(saved, output_dir, config) {
  survival_curve <- mortality_lexis_survival_curve(saved, config)
  curve_directory <- outcome_directory(output_dir, "death", "adjusted_curves")
  curve_key <- cox_curve_key(
    "death", survival_curve$comparison, survival_curve$adjustment
  )
  save_curve_files(survival_curve, file.path(curve_directory, curve_key))
  file.path(outcome_folder("death"), "adjusted_curves", paste0(curve_key, ".rds"))
}


# Read and filter the current run manifest, including its recorded model paths.
saved_model_jobs <- function(run_dir, config) {
  jobs <- utils::read.csv(file.path(run_dir, "model_jobs.csv"),
    stringsAsFactors = FALSE)
  required_columns <- c("outcome", "comparison", "adjustment", "method", "model_file")
  if (!all(required_columns %in% names(jobs))) {
    stop("model_jobs.csv must contain outcome, comparison, adjustment, method and model_file.")
  }
  configured_jobs <- model_jobs(config)
  job_key <- function(rows) {
    paste(rows$outcome, sub("_vs_A$", "", rows$comparison),
      rows$adjustment, rows$method, sep = "__")
  }
  jobs[job_key(jobs) %in% job_key(configured_jobs), , drop = FALSE]
}

# Supply prepared analysis_data.rds to add/recreate curves without regression fits.
export_survival_curves <- function(data, output_dir, config = model_config()) {
  if (!length(config$curve_outcomes)) {
    return(invisible(NULL))
  }
  if (length(setdiff(config$curve_outcomes, "death"))) {
    stop("Descriptive curves support death only. Use adjusted_curve_outcomes for nonfatal survival curves.")
  }
  outcomes <- Filter(
    function(x) x$id %in% config$curve_outcomes && x$family == "death",
    outcome_config(config, selected = FALSE)
  )
  reports <- list()
  for (outcome in outcomes) {
    curve_dir <- outcome_directory(output_dir, outcome$id, "curves")
    endpoint <- make_endpoint(data, outcome)
    for (comparison in config$comparisons) {
      candidates <- comparison_data(endpoint, outcome, comparison)$candidates
      method <- "km"
      key <- paste(outcome$id, comparison, "unadjusted", method, sep = "__")
      result <- tryCatch(
        {
          curve <- kaplan_meier_curve(candidates, outcome, comparison, config)
          save_curve_files(curve, file.path(curve_dir, key))
          ""
        },
        error = function(e) conditionMessage(e)
      )
      reports[[length(reports) + 1L]] <- data.frame(
        outcome = outcome$id, comparison = paste0(comparison, "_vs_A"),
        method = method, n = nrow(candidates),
        status = if (nzchar(result)) "failed" else "ok", notes = result
      )
    }
  }
  report <- do.call(rbind, reports)
  utils::write.csv(report, file.path(output_dir, "curve_diagnostics.csv"),
    row.names = FALSE
  )
  invisible(report)
}

export_adjusted_curves <- function(
  run_dir,
  output_dir = run_dir, config = NULL
) {
  if (is.null(config)) config <- read_run_config(run_dir)
  validate_model_config(config, check_packages = FALSE)
  curve_ids <- adjusted_curve_ids(config)
  if (!length(curve_ids)) {
    return(invisible(NULL))
  }
  jobs <- saved_model_jobs(run_dir, config)
  jobs <- jobs[jobs$method == "cox" & jobs$outcome %in% curve_ids &
    (jobs$outcome == "death" | jobs$adjustment == "fully"), , drop = FALSE]
  if (!nrow(jobs)) {
    return(invisible(NULL))
  }
  require_model_packages(c("survminer", "ggplot2", "cowplot"))
  ensure_output_directory(output_dir)
  reports <- lapply(seq_len(nrow(jobs)), function(i) {
    model_file <- jobs$model_file[i]
    path <- file.path(run_dir, model_file)
    message(
      "Cox curve: ", jobs$outcome[i], " (", jobs$comparison[i], " vs A; ",
      adjustment_label(jobs$adjustment[i]), ")"
    )
    curve_key <- cox_curve_key(jobs$outcome[i], jobs$comparison[i], jobs$adjustment[i])
    curve_file <- file.path(outcome_folder(jobs$outcome[i]), "adjusted_curves", paste0(curve_key, ".rds"))
    result <- tryCatch(
      {
        if (!file.exists(path)) stop("Cox model archive not found: ", basename(path))
        saved <- readRDS(path)
        save_adjusted_curve(saved, output_dir, config)
        ""
      },
      error = function(e) conditionMessage(e)
    )
    data.frame(
      outcome = jobs$outcome[i], comparison = jobs$comparison[i],
      adjustment = jobs$adjustment[i], adjustment_label = adjustment_label(jobs$adjustment[i]),
      model_file = model_file, curve_file = curve_file,
      status = if (nzchar(result)) "failed" else "ok",
      notes = result
    )
  })
  reports <- do.call(rbind, reports)
  utils::write.csv(reports, file.path(output_dir, "adjusted_curve_diagnostics.csv"),
    row.names = FALSE
  )
  message(
    sum(reports$status == "ok"), " adjusted curves exported; ",
    sum(reports$status == "failed"), " failed. See adjusted_curve_diagnostics.csv."
  )
  invisible(reports)
}

# Reuse archived PH tests (or calculate a missing test) without refitting models.
export_ph_plots <- function(run_dir, output_dir = run_dir, config = NULL) {
  if (is.null(config)) config <- read_run_config(run_dir)
  validate_model_config(config, check_packages = FALSE)
  if (!isTRUE(config$ph_plots)) {
    return(invisible(NULL))
  }
  jobs <- saved_model_jobs(run_dir, config)
  jobs <- jobs[jobs$method == "cox" &
    jobs$adjustment %in% config$ph_adjustments, , drop = FALSE]
  if (!nrow(jobs)) {
    return(invisible(NULL))
  }
  require_model_packages(c("ggplot2", "ggrastr", "cowplot"))
  ensure_output_directory(output_dir)
  reports <- lapply(seq_len(nrow(jobs)), function(i) {
    job <- jobs[i, , drop = FALSE]
    key <- model_key(job$outcome, job$comparison, job$adjustment, "cox")
    plot_file <- file.path(outcome_folder(job$outcome), paste0(key, "_ph.pdf"))
    result <- tryCatch(
      {
        path <- file.path(run_dir, job$model_file)
        if (!file.exists(path)) stop("Cox model archive not found: ", basename(path))
        saved <- readRDS(path)
        if (!inherits(saved$fit, "coxph") || !identical(saved$metadata$method, "cox")) {
          stop("Supply an archived Cox model.")
        }
        test <- saved$ph
        if (is.null(test)) {
          test <- calculate_cox_ph(saved$fit)
          # Preserve the saved-export error path rather than passing an error
          # condition to the plotting code as if it were a diagnostic object.
          if (inherits(test, "error")) stop(test)
        }
        outcome_directory(output_dir, job$outcome)
        save_ph_plots(test, file.path(output_dir, plot_file),
          fit = saved$fit, metadata = saved$metadata, config = config
        )
        ""
      },
      error = function(e) conditionMessage(e)
    )
    data.frame(
      outcome = job$outcome, comparison = job$comparison,
      adjustment = job$adjustment, model_file = job$model_file,
      plot_file = plot_file, status = if (nzchar(result)) "failed" else "ok",
      notes = result, stringsAsFactors = FALSE
    )
  })
  reports <- do.call(rbind, reports)
  utils::write.csv(reports, file.path(output_dir, "ph_plot_diagnostics.csv"),
    row.names = FALSE
  )
  model_progress(
    sum(reports$status == "ok"), " PH plots exported; ",
    sum(reports$status == "failed"), " failed. See ph_plot_diagnostics.csv."
  )
  invisible(reports)
}

# Recreate survival curves from saved AFT fits without refitting.
export_mortality_aft_curves <- function(run_dir, output_dir = run_dir, config = NULL) {
  if (is.null(config)) config <- read_run_config(run_dir)
  jobs <- utils::read.csv(file.path(run_dir, "model_jobs.csv"), stringsAsFactors = FALSE)
  jobs <- jobs[jobs$method == "aft" & jobs$available, , drop = FALSE]
  for (file in jobs$model_file) {
    save_mortality_aft_curve(readRDS(file.path(run_dir, file)), output_dir, config)
  }
  invisible(NULL)
}

# Regenerate v3/v3.1 curves from archived counting-process fits, using the original
# run settings by default. The v2 exporter assumes time-fixed covariates.
export_mortality_lexis_curves <- function(
  run_dir, output_dir = run_dir, config = NULL
) {
  if (is.null(config)) config <- read_run_config(run_dir)
  validate_model_config(config, check_packages = FALSE)
  if (!"death" %in% adjusted_curve_ids(config)) return(invisible(NULL))
  model_jobs <- saved_model_jobs(run_dir, config)
  model_jobs <- model_jobs[
    model_jobs$outcome == "death" & model_jobs$method == "cox", ,
    drop = FALSE
  ]
  if (!nrow(model_jobs)) return(invisible(NULL))
  require_model_packages(c("survminer", "ggplot2", "cowplot"))
  ensure_output_directory(output_dir)
  export_reports <- lapply(seq_len(nrow(model_jobs)), function(job_index) {
    model_job <- model_jobs[job_index, , drop = FALSE]
    curve_key <- cox_curve_key(
      "death", model_job$comparison, model_job$adjustment
    )
    curve_file <- file.path("death", "adjusted_curves", paste0(curve_key, ".rds"))
    export_error <- tryCatch(
      {
        model_path <- file.path(run_dir, model_job$model_file)
        saved_model <- readRDS(model_path)
        save_mortality_lexis_curve(saved_model, output_dir, config)
        ""
      },
      error = function(error) conditionMessage(error)
    )
    data.frame(
      outcome = "death", comparison = model_job$comparison,
      adjustment = model_job$adjustment,
      adjustment_label = adjustment_label(model_job$adjustment),
      model_file = model_job$model_file, curve_file = curve_file,
      status = if (nzchar(export_error)) "failed" else "ok",
      notes = export_error, stringsAsFactors = FALSE
    )
  })
  export_reports <- do.call(rbind, export_reports)
  utils::write.csv(export_reports,
    file.path(output_dir, "adjusted_curve_diagnostics.csv"),
    row.names = FALSE
  )
  message(
    sum(export_reports$status == "ok"), " mortality Lexis curves exported; ",
    sum(export_reports$status == "failed"),
    " failed. See adjusted_curve_diagnostics.csv."
  )
  invisible(export_reports)
}


# Write named tables in caller-specified order with the existing CSV schema.
# Keeping NA formatting explicit preserves each workflow's saved convention.
write_model_csv_tables <- function(tables, output_dir, na = "") {
  for (table_name in names(tables)) {
    utils::write.csv(tables[[table_name]],
      file.path(output_dir, paste0(table_name, ".csv")),
      row.names = FALSE, na = na
    )
  }
  invisible(tables)
}

# Check archive availability at the existing checkpoint, write the manifest,
# and return the same catalogue with its availability flags refreshed.
write_model_jobs <- function(jobs, output_dir, na = "NA") {
  jobs$available <- file.exists(file.path(output_dir, jobs$model_file))
  write_model_csv_tables(list(model_jobs = jobs), output_dir, na = na)
  jobs
}

