# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# Shared progress reporting and ordered fit-warning capture.
# Loaded by ../load_models.R; do not source implementation modules individually.

model_progress <- function(...) {
  message("[", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "] ", ...)
  invisible(NULL)
}

# Evaluate the supplied fit expression lazily in its caller environment.
capture_model_fit <- function(fit_expression, instability_pattern) {
  warning_messages <- character()
  fit_result <- tryCatch(
    withCallingHandlers(force(fit_expression), warning = function(fit_warning) {
      warning_messages <<- c(warning_messages, conditionMessage(fit_warning))
      invokeRestart("muffleWarning")
    }),
    error = identity
  )
  list(
    result = fit_result,
    warning_messages = warning_messages,
    has_unstable_fit_warning = any(grepl(
      instability_pattern, warning_messages,
      ignore.case = TRUE
    ))
  )
}

# Run the mortality sensitivity on the original prepared patients. Selection
# and residual follow-up are derived by make_endpoint(), so baseline alcohol
# groups and covariates remain fixed and the parent cohort is never changed.
run_landmark_sensitivity <- function(prepared_data, config, output_dir,
                                     allow_existing, runner) {
  days <- config$mortality_landmark_sensitivity_days
  has_mortality <- any(vapply(outcome_config(config), function(outcome) {
    outcome$family == "death"
  }, logical(1)))
  if (is.null(days) || mortality_landmark_days(config) > 0 || !has_mortality) {
    return(NULL)
  }
  landmark_config <- config
  landmark_config$outcomes <- "death"
  landmark_config$include_sensitivity <- FALSE
  landmark_config$mortality_landmark_days <- days
  landmark_config$mortality_landmark_sensitivity_days <- NULL
  landmark_config$output_dir <- file.path(output_dir,
    paste0("landmark_", format(days, scientific = FALSE, trim = TRUE), "d"))
  model_progress("Starting day-", days, " mortality landmark sensitivity: ",
    landmark_config$output_dir, ".")
  runner(prepared_data = prepared_data, config = landmark_config,
    output_dir = landmark_config$output_dir, allow_existing = allow_existing)
}
