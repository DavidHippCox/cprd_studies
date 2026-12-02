# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2 and v3
# Model formulas, numerical fits and coefficient tables; no file writes.
# Loaded by ../load_models.R. Do not source other implementation files here.

model_formula <- function(covariates, response) {
  stats::reformulate(c("exposure", covariates),
    response = response, env = asNamespace("survival")
  )
}

# Input: selected patient rows; method chooses Cox, logistic or Fine-Gray.
# Return the fitted model, coefficient covariance and effect-estimate table.
# Equations, reference categories and variance methods are unchanged.
fit_model <- function(data, covariates, method) {
  if (nlevels(droplevels(data$exposure)) != 2L) {
    stop("Both exposure groups must be present.")
  }
  if (!sum(data$event)) stop("No outcome events in this sample.")

  if (method == "logistic") {
    if (all(data$event == 1)) stop("No outcome-negative patients.")
    fit <- stats::glm(
      model_formula(covariates, "event"),
      data = data,
      family = stats::binomial(), na.action = stats::na.fail,
      singular.ok = FALSE
    )
    if (!fit$converged || fit$boundary) stop("Unstable logistic fit.")
  } else if (method == "fine_gray") {
    # The first status level is censoring; death is a competing event.
    # Estimate censoring weights by exposure; retain patient IDs to group expanded rows.
    expanded_model_rows <- survival::finegray(
      model_formula(
        c(covariates, "patid", "strata(exposure)"),
        "Surv(time, status)"
      ),
      data = data, etype = "outcome", na.action = stats::na.fail
    )
    fit <- survival::coxph(
      model_formula(covariates, "Surv(fgstart, fgstop, fgstatus)"),
      data = expanded_model_rows, weights = fgwt, cluster = patid,
      ties = "efron", model = TRUE,
      na.action = stats::na.fail, singular.ok = FALSE
    )
  } else {
    fit <- survival::coxph(
      model_formula(covariates, "Surv(time, event)"),
      data = data, ties = "efron",
      x = TRUE, model = TRUE, na.action = stats::na.fail, singular.ok = FALSE
    )
  }

  # Ordinary model-based inference; Fine-Gray groups its expanded rows by patient.
  coefficient_covariance <- stats::vcov(fit)
  coefficient_estimates <- stats::coef(fit)
  coefficient_standard_errors <- sqrt(diag(coefficient_covariance))
  if (any(!is.finite(coefficient_estimates)) ||
    any(!is.finite(coefficient_standard_errors) |
      coefficient_standard_errors <= 0)) {
    stop("Non-estimable coefficients or standard errors.")
  }
  normal_critical_value <- stats::qnorm(0.975)
  list(
    fit = fit, covariance = coefficient_covariance,
    coefficients = data.frame(
      term = names(coefficient_estimates),
      measure = switch(method,
        cox = "HR",
        logistic = "OR",
        fine_gray = "sHR"
      ),
      log_estimate = unname(coefficient_estimates),
      std_error = unname(coefficient_standard_errors),
      estimate = exp(coefficient_estimates),
      conf_low = exp(
        coefficient_estimates - normal_critical_value * coefficient_standard_errors
      ),
      conf_high = exp(
        coefficient_estimates + normal_critical_value * coefficient_standard_errors
      ),
      p_value = 2 * stats::pnorm(-abs(
        coefficient_estimates / coefficient_standard_errors
      )), row.names = NULL
    )
  )
}

# Fit an AFT distribution to positive-follow-up likelihood patients.
# The separate standardisation population still includes day-zero censoring.
# Return time ratios with the existing Wald interval and covariance fields.
fit_mortality_aft <- function(data, covariates, distribution) {
  # A zero-time censored patient contributes log S(0) = 0. Keep them in
  # the cohort and standardisation, but omit them from the numerical fit.
  likelihood_patients <- select_analysis_sample(
    data[data$time > 0, , drop = FALSE], covariates
  )$analysis_patients
  if (nlevels(droplevels(likelihood_patients$exposure)) != 2L) {
    stop("Both exposure groups must have positive follow-up for AFT fitting.")
  }
  if (!sum(likelihood_patients$event)) stop("No mortality events in this sample.")
  fit <- survival::survreg(
    model_formula(covariates, "Surv(time, event)"),
    data = likelihood_patients, dist = distribution, model = TRUE, x = TRUE, y = TRUE,
    na.action = stats::na.fail
  )
  coefficient_estimates <- stats::coef(fit)
  coefficient_covariance <- stats::vcov(fit)[
    names(coefficient_estimates), names(coefficient_estimates),
    drop = FALSE
  ]
  coefficient_standard_errors <- sqrt(diag(coefficient_covariance))
  if (any(!is.finite(coefficient_estimates)) ||
    any(!is.finite(coefficient_standard_errors) |
      coefficient_standard_errors <= 0)) {
    stop("Non-estimable AFT coefficients or standard errors.")
  }
  keep <- names(coefficient_estimates) != "(Intercept)"
  coefficient_estimates <- coefficient_estimates[keep]
  coefficient_standard_errors <- coefficient_standard_errors[keep]
  normal_critical_value <- stats::qnorm(0.975)
  list(fit = fit, covariance = coefficient_covariance, coefficients = data.frame(
    term = names(coefficient_estimates), measure = "TR",
    log_estimate = unname(coefficient_estimates),
    std_error = unname(coefficient_standard_errors),
    estimate = exp(coefficient_estimates),
    conf_low = exp(
      coefficient_estimates - normal_critical_value * coefficient_standard_errors
    ),
    conf_high = exp(
      coefficient_estimates + normal_critical_value * coefficient_standard_errors
    ),
    p_value = 2 * stats::pnorm(-abs(
      coefficient_estimates / coefficient_standard_errors
    )), row.names = NULL
  ))
}

# Input: attained-age interval model rows, with repeated patient identifiers.
# Fit one counting-process Cox model with the existing model-based variance.
# Interval expansion does not create additional independent patients.
fit_mortality_lexis <- function(data, covariates) {
  if (nlevels(droplevels(data$exposure)) != 2L) {
    stop("Both exposure groups must be present.")
  }
  if (!sum(data$event)) stop("No mortality events in this sample.")
  # survSplit can discard factor contrast attributes. Restore treatment
  # coding for every predictor, keeping A and the lowest age band as references.
  for (name in unique(c("exposure", covariates))) {
    if (is.factor(data[[name]])) {
      data[[name]] <- droplevels(data[[name]])
      if (nlevels(data[[name]]) > 1L) {
        contrasts(data[[name]]) <- stats::contr.treatment(levels(data[[name]]))
      }
    }
  }
  # Splitting a single-death history does not add independent patients.
  # Retain v2 model-based inference; id records the patient's interval path.
  fit <- survival::coxph(
    model_formula(covariates, "Surv(tstart, tstop, event)"),
    data = data, id = patid, robust = FALSE, ties = "efron",
    x = TRUE, y = TRUE, model = TRUE,
    na.action = stats::na.fail, singular.ok = FALSE
  )
  coefficient_covariance <- stats::vcov(fit)
  coefficient_estimates <- stats::coef(fit)
  coefficient_standard_errors <- sqrt(diag(coefficient_covariance))
  if (any(!is.finite(coefficient_estimates)) ||
    any(!is.finite(coefficient_standard_errors) |
      coefficient_standard_errors <= 0)) {
    stop("Non-estimable coefficients or standard errors.")
  }
  normal_critical_value <- stats::qnorm(0.975)
  list(fit = fit, covariance = coefficient_covariance, coefficients = data.frame(
    term = names(coefficient_estimates), measure = "HR",
    log_estimate = unname(coefficient_estimates),
    std_error = unname(coefficient_standard_errors),
    estimate = exp(coefficient_estimates),
    conf_low = exp(
      coefficient_estimates - normal_critical_value * coefficient_standard_errors
    ),
    conf_high = exp(
      coefficient_estimates + normal_critical_value * coefficient_standard_errors
    ),
    p_value = 2 * stats::pnorm(-abs(
      coefficient_estimates / coefficient_standard_errors
    )), row.names = NULL
  ))
}
