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
