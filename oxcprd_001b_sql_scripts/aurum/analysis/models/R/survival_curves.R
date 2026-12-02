# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2, v3 and v3.1
# Survival probabilities, standardisation and curve uncertainty.
# Loaded by ../load_models.R. Do not source other implementation files here.

# Saved fit metadata determines the time origin during re-export. Older archives
# have no landmark field and retain their original diagnosis-based time scale.
curve_time_context <- function(metadata = NULL, outcome = NULL, cohort = NULL) {
  declared_days <- metadata$landmark_days
  if (is.null(declared_days)) declared_days <- outcome$landmark_days
  cohort_days <- unique(cohort$landmark_days)
  if (length(cohort_days) &&
    (length(cohort_days) != 1L || anyNA(cohort_days))) {
    stop("A curve cohort must have one nonmissing landmark time.")
  }
  if (is.null(declared_days)) {
    declared_days <- if (length(cohort_days)) cohort_days else 0
  }
  days <- as.numeric(declared_days)
  if (length(days) != 1L || !is.finite(days) || days < 0 ||
    days != floor(days)) {
    stop("Curve landmark_days must be one nonnegative integer.")
  }
  if (length(cohort_days) && days != cohort_days) {
    stop("Saved model and curve cohort landmark times do not match.")
  }
  list(
    landmark_days = days,
    analysis_type = if (days > 0) "landmark_sensitivity" else "primary",
    time_origin = mortality_time_scale(days),
    time_axis_label = mortality_time_axis_label(days)
  )
}

mortality_curve_estimand <- function(landmark_days) {
  if (landmark_days > 0) {
    paste0("All-cause survival after day-", landmark_days,
      " landmark, conditional on survival and observation through the landmark")
  } else {
    "All-cause survival"
  }
}

# These counts describe the actual exposure groups, not the hypothetical
# populations used for standardisation. A patient exiting exactly at t is
# included in the count just before t.
curve_at_risk <- function(data, groups, times_days) {
  number_at_risk <- numeric(length(times_days))
  for (exposure_group in unique(groups)) {
    requested_rows <- groups == exposure_group
    observed_exit_days <- sort(data$time[data$exposure == exposure_group])
    number_at_risk[requested_rows] <- length(observed_exit_days) -
      findInterval(times_days[requested_rows], observed_exit_days,
        left.open = TRUE
      )
  }
  number_at_risk
}

curve_risk_table <- function(data, times_years) {
  risk_table <- expand.grid(
    time_years = times_years,
    group = levels(droplevels(data$exposure)), stringsAsFactors = FALSE
  )
  risk_table$n_at_risk <- curve_at_risk(
    data, risk_table$group, risk_table$time_years * 365.25
  )
  risk_table[c("group", "time_years", "n_at_risk")]
}

# Standardised curves use the same horizon for both exposures: the shorter
# of their maximum observed follow-up times. Keep the requested reporting
# times exactly, in addition to the regular plotting grid. Kaplan-Meier
# curves use each group's observed follow-up instead and do not use this grid.
standardised_curve_times <- function(observed_followup, config) {
  maximum_days <- min(tapply(
    observed_followup$time, observed_followup$exposure, max
  ))
  report_days <- sort(unique(config$curve_times_years * 365.25))
  report_days <- report_days[report_days <= maximum_days]
  prediction_days <- sort(unique(c(
    seq(0, maximum_days, length.out = config$adjusted_curve_points),
    report_days
  )))
  axis_years <- pretty(c(0, max(maximum_days / 365.25, 1 / 365.25)), n = 5)
  axis_years <- axis_years[
    axis_years >= 0 & axis_years * 365.25 <= maximum_days
  ]
  list(
    maximum_days = maximum_days, prediction_days = prediction_days,
    report_days = report_days, axis_years = axis_years
  )
}

kaplan_meier_estimates <- function(fit, data, times_years = NULL) {
  survival_summary <- if (is.null(times_years)) {
    summary(fit, censored = TRUE, data.frame = TRUE)
  } else {
    # Do not extend a group's estimates beyond its observed follow-up.
    summary(fit,
      times = times_years * 365.25,
      extend = FALSE, data.frame = TRUE
    )
  }
  exposure_groups <- sub(
    "^exposure=", "", as.character(survival_summary$strata)
  )
  summary_column <- function(column_name) {
    if (column_name %in% names(survival_summary)) {
      survival_summary[[column_name]]
    } else {
      rep(NA_real_, nrow(survival_summary))
    }
  }
  data.frame(
    group = exposure_groups, state = rep("alive", nrow(survival_summary)),
    time_days = survival_summary$time,
    time_years = survival_summary$time / 365.25,
    estimate = survival_summary$surv,
    conf_low = summary_column("lower"),
    conf_high = summary_column("upper"),
    std_error = summary_column("std.err"),
    n_at_risk = curve_at_risk(data, exposure_groups, survival_summary$time)
  )
}

kaplan_meier_curve <- function(data, outcome, comparison, config) {
  if (nlevels(droplevels(data$exposure)) != 2L) {
    stop("Both exposure groups are required for a comparison curve.")
  }
  if (outcome$family != "death") {
    stop("Descriptive curves support mortality only; use a fully adjusted Cox model for nonfatal outcomes.")
  }
  time_context <- curve_time_context(outcome = outcome, cohort = data)
  confidence_level <- config$curve_conf_level
  survival_formula <- model_formula(character(), "Surv(time, event)")
  fit <- ggsurvfit::survfit2(
    survival_formula,
    data = data,
    se.fit = TRUE, conf.type = "log-log", conf.int = confidence_level,
    influence = FALSE, na.action = stats::na.fail
  )
  maximum_years <- max(data$time) / 365.25
  axis_years <- pretty(c(0, max(maximum_years, 1 / 365.25)), n = 5)
  axis_years <- axis_years[axis_years >= 0 & axis_years <= maximum_years]
  report_years <- sort(unique(c(0, config$curve_times_years)))
  survival_quantiles <- stats::quantile(fit, probs = 0.5, scale = 365.25)
  median_survival <- data.frame(
    group = sub("^exposure=", "", rownames(survival_quantiles$quantile)),
    median_years = as.vector(survival_quantiles$quantile),
    conf_low = as.vector(survival_quantiles$lower),
    conf_high = as.vector(survival_quantiles$upper)
  )
  c(time_context, list(
    fit = fit, method = "km",
    estimand = mortality_curve_estimand(time_context$landmark_days),
    formula = paste(deparse(survival_formula), collapse = " "),
    outcome = outcome$id, comparison = comparison,
    sample = "all eligible patients before covariate complete-case exclusions",
    confidence_intervals = TRUE, confidence_level = confidence_level,
    confidence_method = "Greenwood variance; log-log limits",
    patient_ids = data$patid,
    estimates = kaplan_meier_estimates(fit, data),
    timepoints = kaplan_meier_estimates(fit, data, report_years),
    risk_table = curve_risk_table(data, axis_years),
    median_survival = median_survival, maximum_years = maximum_years,
    plot_settings = config$plot_settings["curve_colours"]
  ))
}

# Shared by the fixed-covariate Cox and attained-age Lexis predictions.
# Centre covariates to match survival's baseline reference. This changes
# the reference used for calculation.
# xbar = coefficient-sensitivity increments used for confidence intervals.
cox_baseline_fit <- function(fit) {
  centred_covariates <- sweep(fit$x, 2, fit$means, "-")
  fitted_relative_hazard <- exp(drop(
    centred_covariates %*% stats::coef(fit)
  ))
  survival::coxsurv.fit(
    ctype = if (fit$method == "efron") 2 else 1,
    stype = 2, se.fit = FALSE,
    varmat = stats::vcov(fit), cluster = NULL,
    y = fit$y, x = centred_covariates,
    wt = rep(1, nrow(centred_covariates)), risk = fitted_relative_hazard,
    position = NULL, strata = NULL, oldid = NULL,
    y2 = NULL, x2 = matrix(0, 1, ncol(centred_covariates)), risk2 = 1,
    strata2 = NULL, id2 = NULL, unlist = FALSE
  )[[1L]]
}

cox_baseline_at_times <- function(fit, times_days) {
  if (!fit$method %in% c("efron", "breslow")) {
    stop("Use Efron or Breslow ties.")
  }
  if (!is.null(fit$weights) && any(fit$weights != 1)) {
    stop("These standardised intervals require an unweighted Cox model.")
  }
  baseline_fit <- cox_baseline_fit(fit)
  # Prepend time-zero values. findInterval selects the last observed
  # baseline cumulative hazard at or before each prediction time
  # (counts how many baseline time points are less than prediction time).
  baseline_time_index <- findInterval(times_days, baseline_fit$time) + 1L #** 1 here because of the 0 cumulative hazard appended below
  cumulative_coefficient_term <- matrix(
    apply(baseline_fit$xbar, 2, cumsum),
    ncol = ncol(fit$x)
  )
  list(
    # "return baseline cumulative hazard at each prediction time"
    cumulative_hazard = c(0, baseline_fit$cumhaz)[baseline_time_index], #**
    cumulative_hazard_variance = c(
      0, cumsum(baseline_fit$varhaz)
    )[baseline_time_index],
    # This term is the negative derivative of baseline cumulative hazard
    # with respect to the Cox coefficients, not the derivative of survival.
    cumulative_hazard_coefficient_term = rbind(
      0, cumulative_coefficient_term
    )[baseline_time_index, , drop = FALSE]
  )
}

# Transform the mean survival probability to log(-log(S)) before forming
# limits, then transform back. This keeps the interval inside [0, 1].
curve_confidence_limits <- function(
  survival_probability, survival_standard_error, confidence_level = 0.95
) {
  lower_limit <- upper_limit <- survival_probability
  interior_probability <- survival_probability > 0 & survival_probability < 1
  log_cumulative_hazard <- log(-log(survival_probability[interior_probability]))
  transformed_standard_error <- survival_standard_error[interior_probability] /
    abs(survival_probability[interior_probability] *
      log(survival_probability[interior_probability]))
  confidence_half_width <- stats::qnorm((1 + confidence_level) / 2) *
    transformed_standard_error
  lower_limit[interior_probability] <- exp(-exp(
    log_cumulative_hazard + confidence_half_width
  ))
  upper_limit[interior_probability] <- exp(-exp(
    log_cumulative_hazard - confidence_half_width
  ))
  data.frame(conf_low = lower_limit, conf_high = upper_limit)
}

# Input: a Cox fit, one standardisation row per patient, and prediction days.
# Average individual survival under each exposure over the identical cohort.
# Return point estimates and pointwise delta-method uncertainty; no file writes.
standardised_cox_estimates <- function(
  fit, standardisation_data, times_days, confidence_level = 0.95
) {
  baseline_at_times <- cox_baseline_at_times(fit, times_days)
  coefficient_covariance <- stats::vcov(fit)
  exposure_groups <- fit$xlevels$exposure
  estimates_by_exposure <- lapply(exposure_groups, function(exposure_group) {
    # Change exposure for everyone, keeping each person's other covariates.
    # Both curves are averaged over this same combined model cohort.
    standardisation_data$exposure <- factor(
      rep(exposure_group, nrow(standardisation_data)),
      levels = exposure_groups
    )
    centred_covariates <- sweep(
      stats::model.matrix(fit, data = standardisation_data), 2, fit$means, "-"
    )
    relative_hazard <- exp(drop(centred_covariates %*% stats::coef(fit)))
    estimates_by_time <- lapply(seq_along(times_days), function(time_index) {
      baseline_cumulative_hazard <-
        baseline_at_times$cumulative_hazard[time_index]
      individual_survival_probability <- exp(
        -baseline_cumulative_hazard * relative_hazard
      )

      # Average probabilities, not relative hazards or covariate values.
      mean_survival_probability <- mean(individual_survival_probability)

      # Delta-method variance for the mean survival at this time. Include
      # baseline and coefficient uncertainty jointly, treating the observed
      # standardisation covariates as fixed. The vector below is the negative
      # survival gradient; its sign cancels in the variance quadratic form.
      # Let H0 be baseline cumulative hazard and a = mean(r_i * S_i).
      # With D the cumulative baseline coefficient term, the gradient is
      # H0 * columnMeans(x_i * r_i * S_i) - a * D.
      # Variance = a^2 * baseline_variance + t(gradient) * Vbeta * gradient.
      relative_hazard_times_survival <-
        relative_hazard * individual_survival_probability
      mean_relative_hazard_times_survival <- mean(relative_hazard_times_survival)
      variance_gradient <- baseline_cumulative_hazard * drop(crossprod(
        centred_covariates, relative_hazard_times_survival
      )) / length(relative_hazard) - mean_relative_hazard_times_survival *
        baseline_at_times$cumulative_hazard_coefficient_term[time_index, ]
      mean_survival_variance <- mean_relative_hazard_times_survival^2 *
        baseline_at_times$cumulative_hazard_variance[time_index] +
        drop(crossprod(
          variance_gradient,
          coefficient_covariance %*% variance_gradient
        ))
      c(
        estimate = mean_survival_probability,
        std_error = sqrt(mean_survival_variance)
      )
    })
    survival_estimates <- as.data.frame(do.call(rbind, estimates_by_time))
    data.frame(
      group = exposure_group,
      time_days = times_days, time_years = times_days / 365.25,
      survival_estimates,
      curve_confidence_limits(
        survival_estimates$estimate, survival_estimates$std_error, confidence_level
      ), row.names = NULL
    )
  })
  do.call(rbind, estimates_by_exposure)
}

# Build a complete curve object from the saved model and its analysis sample.
# The public "adjusted" function names and output fields are retained for
# existing run/export commands; the estimates are marginal standardised curves.
adjusted_survival_curve <- function(saved, config = model_config()) {
  fit <- saved$fit
  metadata <- saved$metadata
  if (!inherits(fit, "coxph") || !identical(metadata$method, "cox")) {
    stop("Supply an archived Cox model (not logistic or Fine-Gray).")
  }
  if (!is.null(fit$naive.var)) {
    stop("These intervals require a fresh Cox fit without clustering/robust variance.")
  }
  if (is.null(fit$model) || is.null(fit$x) || attr(fit$y, "type") != "right" ||
    !is.null(fit$strata) || !is.null(fit$offset)) {
    stop("These curves require a saved, unstratified right-censored Cox model without offsets.")
  }
  standardisation_data <- fit$model
  exposure_groups <- fit$xlevels$exposure
  if (length(exposure_groups) != 2L) {
    stop("The model must compare A with B1 or B2.")
  }
  # Use the fitted model's saved contrasts when building prediction matrices.
  for (variable_name in names(standardisation_data)) {
    if (is.factor(standardisation_data[[variable_name]])) {
      attr(standardisation_data[[variable_name]], "contrasts") <- NULL
    }
  }
  observed_followup <- data.frame(
    time = fit$y[, "time"], exposure = standardisation_data$exposure
  )
  curve_times <- standardised_curve_times(observed_followup, config)
  confidence_level <- config$curve_conf_level
  survival_estimates <- standardised_cox_estimates(
    fit, standardisation_data, curve_times$prediction_days, confidence_level
  )
  is_mortality <- metadata$outcome == "death"
  time_context <- curve_time_context(metadata = metadata)
  c(time_context, list(
    method = "adjusted_cox", outcome = metadata$outcome,
    comparison = sub("_vs_A$", "", metadata$comparison),
    adjustment = metadata$adjustment,
    adjustment_label = adjustment_label(metadata$adjustment),
    formula = paste(deparse(stats::formula(fit)), collapse = " "),
    estimand = if (is_mortality) {
      mortality_curve_estimand(time_context$landmark_days)
    } else {
      "Net event-free survival (death censored)"
    },
    sample = paste(
      "complete-case cohort used for the Cox model:",
      adjustment_label(metadata$adjustment)
    ),
    standardisation = paste(
      "Average individual survival predictions with exposure set",
      "to each group over the same combined model cohort."
    ),
    n_standardised = nrow(standardisation_data), confidence_intervals = TRUE,
    confidence_level = confidence_level,
    confidence_method = paste(
      "Model-based delta method, including baseline and coefficient covariance;",
      "fixed observed standardisation covariates; log-log limits"
    ),
    estimates = survival_estimates,
    timepoints = survival_estimates[
      survival_estimates$time_days %in% curve_times$report_days, ,
      drop = FALSE
    ],
    risk_table = curve_risk_table(observed_followup, curve_times$axis_years),
    maximum_years = curve_times$maximum_days / 365.25,
    metadata = metadata, age_centre = saved$age_centre,
    plot_settings = config$plot_settings["curve_colours"]
  ))
}

# Marginal AFT mortality survival estimates (v3/v3.1) ----------------------------
# Predict survival from each fitted AFT distribution on the log-time scale.
# As for Cox standardisation, change exposure for the same cohort and
# average the individual survival probabilities once per patient. These AFT
# curves contain point estimates; confidence intervals are not calculated.
# Input: an AFT fit, one standardisation row per patient, and prediction days.
# Evaluate each distribution on log time and average survival, including day zero.
# Return the established curve schema with empty uncertainty columns.
standardised_mortality_aft_estimates <- function(
  fit, cohort, times, distribution = fit$dist
) {
  # Prediction uses the fitted model's saved contrasts.
  for (column_name in names(cohort)) {
    if (is.factor(cohort[[column_name]])) {
      attr(cohort[[column_name]], "contrasts") <- NULL
    }
  }
  exposure_groups <- fit$xlevels$exposure
  group_estimates <- lapply(exposure_groups, function(exposure_group) {
    # Set exposure for everyone, retaining each person's other covariates.
    cohort$exposure <- factor(
      rep(exposure_group, nrow(cohort)),
      levels = exposure_groups
    )
    predicted_log_time <- stats::predict(fit, newdata = cohort, type = "lp")
    # Evaluate survival on standardised log time to avoid exponentiating
    # large predicted scale values. Average probabilities once per patient.
    mean_survival_probability <- vapply(times, function(time_days) {
      standardised_log_time <- (log(time_days) - predicted_log_time) / fit$scale
      individual_survival_probability <- switch(distribution,
        weibull = exp(-exp(standardised_log_time)),
        lognormal = stats::pnorm(standardised_log_time, lower.tail = FALSE),
        loglogistic = stats::plogis(standardised_log_time, lower.tail = FALSE)
      )
      mean(individual_survival_probability)
    }, numeric(1))
    data.frame(
      group = exposure_group, time_days = times, time_years = times / 365.25,
      estimate = mean_survival_probability,
      # Empty CI fields retain the shared plot and CSV interface.
      std_error = NA_real_, conf_low = NA_real_, conf_high = NA_real_
    )
  })
  do.call(rbind, group_estimates)
}

mortality_aft_survival_curve <- function(saved, config) {
  fit <- saved$fit
  standardisation_cohort <- saved$cohort
  metadata <- saved$metadata
  distribution <- saved$distribution
  time_context <- curve_time_context(metadata = metadata,
    cohort = standardisation_cohort)
  curve_times <- standardised_curve_times(standardisation_cohort, config)
  survival_estimates <- standardised_mortality_aft_estimates(
    fit, standardisation_cohort, curve_times$prediction_days, distribution
  )
  distribution_labels <- c(
    weibull = "Weibull", lognormal = "Lognormal",
    loglogistic = "Log-logistic"
  )
  c(time_context, list(
    method = "adjusted_aft", outcome = "death",
    comparison = sub("_vs_A$", "", metadata$comparison),
    adjustment = metadata$adjustment,
    adjustment_label = adjustment_label(metadata$adjustment),
    distribution = distribution,
    distribution_label = unname(distribution_labels[distribution]),
    formula = paste(deparse(stats::formula(fit)), collapse = " "),
    estimand = mortality_curve_estimand(time_context$landmark_days),
    sample = paste(
      "complete-case cohort used for the AFT model:",
      adjustment_label(metadata$adjustment)
    ),
    standardisation = paste(
      "Average individual survival predictions once per patient with exposure",
      "set to each group over the same combined model cohort."
    ),
    n_standardised = nrow(standardisation_cohort),
    confidence_intervals = FALSE,
    age_definition = if ("age_c" %in% names(standardisation_cohort)) {
      "Age at dementia diagnosis (continuous, centred years)"
    } else {
      "Unadjusted for age"
    },
    estimates = survival_estimates,
    timepoints = survival_estimates[
      survival_estimates$time_days %in% curve_times$report_days, ,
      drop = FALSE
    ],
    risk_table = curve_risk_table(standardisation_cohort, curve_times$axis_years),
    maximum_years = curve_times$maximum_days / 365.25,
    metadata = metadata,
    plot_settings = config$plot_settings["curve_colours"]
  ))
}

# Input: a Lexis Cox fit and one standardisation row per patient.
# Integrate each complete attained-age prediction path before averaging.
# Each patient receives one weight, regardless of their number of intervals.
standardised_mortality_lexis_estimates <- function(fit, cohort, times, age_breaks) {
  previous_options <- options(contrasts = c("contr.treatment", "contr.poly"))
  on.exit(options(previous_options))
  model_progress("Lexis curves: computing shared baseline cumulative hazard.")
  baseline_fit <- cox_baseline_fit(fit)
  # Index 1 represents H0(t) = 0 before the first baseline event time.
  baseline_cumulative_hazard <- c(0, baseline_fit$cumhaz)
  model_progress(
    "Lexis curves: expanding prediction age paths once for ",
    nrow(cohort), " patients."
  )
  prediction_paths <- mortality_lexis_prediction_paths(
    cohort, max(times), age_breaks
  )
  prediction_paths[] <- lapply(prediction_paths, function(column) {
    if (is.factor(column)) droplevels(column) else column
  })
  patient_ids <- prediction_paths$.lexis_curve_id
  interval_start_event_index <- findInterval(
    prediction_paths$tstart, baseline_fit$time
  )
  interval_stop_event_index <- findInterval(
    prediction_paths$tstop, baseline_fit$time
  )
  interval_end_order <- order(prediction_paths$tstop, patient_ids)
  last_interval_row <- which(!duplicated(patient_ids, fromLast = TRUE))
  coefficients <- stats::coef(fit)
  exposure_groups <- fit$xlevels$exposure
  group_estimates <- lapply(exposure_groups, function(exposure_group) {
    model_progress(
      "Lexis curve exposure ", exposure_group, ": ", length(times),
      " plotting times; ", nrow(prediction_paths), " age intervals."
    )
    # Both exposure curves use the same patients and attained-age paths.
    prediction_paths$exposure <- factor(
      rep(exposure_group, nrow(prediction_paths)),
      levels = exposure_groups
    )
    prediction_matrix <- stats::model.matrix(fit, data = prediction_paths)
    centred_prediction_matrix <- sweep(
      prediction_matrix[, names(coefficients), drop = FALSE],
      2, fit$means, "-"
    )
    relative_hazard <- exp(drop(centred_prediction_matrix %*% coefficients))
    rm(prediction_matrix, centred_prediction_matrix)
    completed_cumulative_hazard <- numeric(nrow(cohort))
    current_interval_row <- which(!duplicated(patient_ids))
    n_processed_intervals <- 0L
    mean_survival_probability <- numeric(length(times))
    last_progress_seconds <- proc.time()[["elapsed"]]
    for (time_index in seq_along(times)) {
      prediction_event_index <- findInterval(times[time_index], baseline_fit$time)
      n_completed_intervals <- findInterval(
        times[time_index], prediction_paths$tstop[interval_end_order]
      )
      if (n_completed_intervals > n_processed_intervals) {
        completed_interval_rows <- interval_end_order[
          seq.int(n_processed_intervals + 1L, n_completed_intervals)
        ]
        # Add relative_hazard * [H0(stop) - H0(start)] for each
        # newly completed age interval, summing by patient.
        baseline_cumulative_hazard_increment <-
          baseline_cumulative_hazard[
            interval_stop_event_index[completed_interval_rows] + 1L
          ] - baseline_cumulative_hazard[
            interval_start_event_index[completed_interval_rows] + 1L
          ]
        patient_interval_increments <- rowsum(
          matrix(relative_hazard[completed_interval_rows] *
            baseline_cumulative_hazard_increment, ncol = 1L),
          patient_ids[completed_interval_rows],
          reorder = FALSE
        )
        completed_patient_ids <- as.integer(rownames(patient_interval_increments))
        completed_cumulative_hazard[completed_patient_ids] <-
          completed_cumulative_hazard[completed_patient_ids] +
          patient_interval_increments[, 1L]
        final_completed_rows <- completed_interval_rows[
          !duplicated(patient_ids[completed_interval_rows], fromLast = TRUE)
        ]
        current_interval_row[patient_ids[final_completed_rows]] <-
          final_completed_rows + 1L
        n_processed_intervals <- n_completed_intervals
      }
      # Completed intervals contribute (start, stop]; the active interval
      # contributes (start, prediction time]. An event at an age boundary
      # therefore uses the preceding interval's attained-age band.
      patient_cumulative_hazard <- completed_cumulative_hazard
      active_patient_ids <- which(current_interval_row <= last_interval_row)
      if (length(active_patient_ids)) {
        active_interval_rows <- current_interval_row[active_patient_ids]
        baseline_cumulative_hazard_increment <-
          baseline_cumulative_hazard[prediction_event_index + 1L] -
          baseline_cumulative_hazard[
            interval_start_event_index[active_interval_rows] + 1L
          ]
        patient_cumulative_hazard[active_patient_ids] <-
          patient_cumulative_hazard[active_patient_ids] +
          relative_hazard[active_interval_rows] *
            baseline_cumulative_hazard_increment
      }
      # Convert each patient's accumulated hazard to survival, then average
      # once per patient. Patients with more age intervals get no extra weight.
      mean_survival_probability[time_index] <-
        mean(exp(-patient_cumulative_hazard))
      elapsed_seconds <- proc.time()[["elapsed"]]
      if (time_index == length(times) ||
        elapsed_seconds - last_progress_seconds >= 30) {
        model_progress(
          "Lexis curve exposure ", exposure_group,
          ": plotting time ", time_index, "/", length(times), " complete."
        )
        last_progress_seconds <- elapsed_seconds
      }
    }
    data.frame(
      group = exposure_group, time_days = times, time_years = times / 365.25,
      estimate = mean_survival_probability,
      std_error = NA_real_, conf_low = NA_real_, conf_high = NA_real_
    )
  })
  do.call(rbind, group_estimates)
}

mortality_lexis_survival_curve <- function(saved, config) {
  fit <- saved$fit
  metadata <- saved$metadata
  if (!identical(as.numeric(saved$age_breaks), as.numeric(config$age_breaks))) {
    stop("Curve age_breaks must match the saved model.")
  }
  standardisation_cohort <- saved$cohort
  time_context <- curve_time_context(metadata = metadata,
    cohort = standardisation_cohort)
  curve_times <- standardised_curve_times(standardisation_cohort, config)
  survival_estimates <- standardised_mortality_lexis_estimates(
    fit, standardisation_cohort, curve_times$prediction_days, config$age_breaks
  )
  c(time_context, list(
    method = "adjusted_cox", outcome = "death",
    comparison = sub("_vs_A$", "", metadata$comparison),
    adjustment = metadata$adjustment,
    adjustment_label = adjustment_label(metadata$adjustment),
    formula = paste(deparse(stats::formula(fit)), collapse = " "),
    estimand = mortality_curve_estimand(time_context$landmark_days),
    sample = paste(
      "complete-case cohort used for the Cox model:",
      adjustment_label(metadata$adjustment)
    ),
    standardisation = paste(
      "Average complete deterministic attained-age survival paths once per",
      "patient with exposure set to each group over the combined model cohort."
    ),
    n_standardised = nrow(standardisation_cohort),
    confidence_intervals = FALSE,
    age_definition = "Attained-age bands from year of birth imputed to January 1",
    age_breaks = config$age_breaks,
    estimates = survival_estimates,
    timepoints = survival_estimates[
      survival_estimates$time_days %in% curve_times$report_days, ,
      drop = FALSE
    ],
    risk_table = curve_risk_table(standardisation_cohort, curve_times$axis_years),
    maximum_years = curve_times$maximum_days / 365.25,
    metadata = metadata,
    plot_settings = config$plot_settings["curve_colours"]
  ))
}
