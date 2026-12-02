# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan version: v3.1; recognition site in every fully adjusted model
# Patient covariates, endpoints, eligibility and complete-case selection.
# Loaded by ../load_models.R. Do not source other implementation files here.

require_columns <- function(data, columns) {
  absent <- setdiff(columns, names(data))
  if (length(absent)) stop("Missing columns: ", paste(absent, collapse = ", "))
}

coded_factor <- function(x, levels, labels = levels, name) {
  if (any(!is.na(x) & !as.character(x) %in% as.character(levels))) {
    stop("Unexpected category in ", name)
  }
  value <- factor(x, levels = levels, labels = labels, ordered = FALSE)
  # Explicit treatment contrasts avoid session-wide polynomial contrasts.
  contrasts(value) <- stats::contr.treatment(base::levels(value))
  value
}

# One input specification keeps database selection and validation aligned.
# Declare the SQL columns and types required by the selected configuration.
# Return a specification only; no database connection is made here.
model_input_spec <- function(config) {
  prefixes <- unique(unlist(config$prefixes, use.names = FALSE))
  date_flags <- config$baseline_dates
  dates <- c(
    "dementia_index_date", "earliest_4", "merged_death",
    unname(date_flags),
    if (length(prefixes)) {
      c(
        paste0(prefixes, "_pre_dem_eventdate"),
        paste0(prefixes, "_post_dem_eventdate")
      )
    }
  )
  numbers <- c("b2_flag", "age_at_dementia_index", unname(config$numeric_fields))
  columns <- c(
    "patid", "group_ab", "gender", "ethnic_6", "rec_site",
    "imd_2019_quintile", "smoking_status", dates, numbers, config$extra_columns
  )
  list(
    columns = unique(columns), dates = unique(dates), numbers = unique(numbers),
    prefixes = prefixes, date_flags = date_flags
  )
}

# Shared connector
# Read raw patient columns through the shared analysis database connector.
# This is the explicit database-read boundary; downstream stages accept data.
read_model_database <- function(config = model_config(), settings = database_settings()) {
  read_analysis_database(model_input_spec(config)$columns, settings)
}

# Input: one raw row per patient with SQL dates, categories and numeric fields.
# Output: the same patient rows with coded covariates and follow-up in days.
# Retain the existing age-centre attribute and validate dates before selection.
prepare_data <- function(data, config) {
  spec <- model_input_spec(config)
  require_columns(data, spec$columns)
  outcome_prefixes <- spec$prefixes
  baseline_date_columns <- spec$date_flags
  date_columns <- spec$dates
  numeric_columns <- spec$numbers
  if (anyDuplicated(data$patid)) stop("Expected one row per patid.")
  if (anyNA(data$group_ab) ||
    any(!data$group_ab %in% c("A", "B1"))) {
    stop("Expected group_ab A or B1; B2 is identified by b2_flag.")
  }
  data[date_columns] <- lapply(data[date_columns], as.Date)
  data[numeric_columns] <- lapply(data[numeric_columns], as.numeric)
  if (anyNA(data$b2_flag) || any(!data$b2_flag %in% 0:1)) {
    stop("b2_flag must be a complete 0/1 flag.")
  }
  if (any(data$b2_flag == 1 & data$group_ab != "B1")) {
    stop("B2 must be a subset of B1.")
  }
  index_date <- data$dementia_index_date
  followup_end_date <- data$earliest_4
  death_date <- data$merged_death
  if (anyNA(index_date) || anyNA(followup_end_date) || any(followup_end_date < index_date) ||
    any(death_date < index_date, na.rm = TRUE) ||
    any(followup_end_date > death_date, na.rm = TRUE)) {
    stop("Invalid index, death or follow-up dates; check earliest_4.")
  }
  age_centre <- if (is.null(config$age_centre)) {
    mean(data$age_at_dementia_index, na.rm = TRUE)
  } else {
    config$age_centre
  }
  if (!is.finite(age_centre)) stop("No observed ages.")
  data$age_c <- data$age_at_dementia_index - age_centre
  data$sex <- coded_factor(
    data$gender, c(1, 2),
    c("Male", "Female"), "gender"
  )
  data$ethnicity <- coded_factor(
    data$ethnic_6, c(4, 1, 2, 3, 5, 6),
    c("White", "Asian", "Black", "Mixed", "Other", "Unknown"), "ethnic_6"
  )
  data$imd <- coded_factor(data$imd_2019_quintile, 1:5,
    name = "imd_2019_quintile"
  )
  data$smoking <- coded_factor(
    data$smoking_status, c("non-smoker", "current-smoker", "ex-smoker"),
    name = "smoking_status"
  )
  data$rec_site <- coded_factor(
    data$rec_site, c("primary", "hes"),
    name = "rec_site"
  )
  years <- format(index_date, "%Y")
  data$index_year <- factor(years, levels = sort(unique(years)))
  if (nlevels(data$index_year) > 1L) {
    contrasts(data$index_year) <- stats::contr.treatment(levels(data$index_year))
  }
  for (name in names(config$numeric_fields)) {
    data[[name]] <- data[[config$numeric_fields[[name]]]]
  }
  for (name in names(baseline_date_columns)) {
    data[[name]] <- as.integer(!is.na(data[[baseline_date_columns[[name]]]]))
  }
  data$followup <- as.numeric(followup_end_date - index_date)
  data$death_event <- as.integer(!is.na(death_date) & death_date == followup_end_date)
  attr(data, "age_centre") <- age_centre
  data
}

# Input: prepared patient rows and one outcome definition.
# Output: patient rows with eligibility, prior history, time, event and cause.
# Nonfatal death censoring and history exclusions are defined here.
make_endpoint <- function(data, outcome) {
  data$prior <- FALSE
  data$eligible <- TRUE

  if (outcome$family == "death") {
    landmark_days <- if (is.null(outcome$landmark_days)) 0 else outcome$landmark_days
    data$landmark_days <- rep(landmark_days, nrow(data))
    data$analysis_origin_date <- data$dementia_index_date + landmark_days
    data$time <- data$followup - landmark_days
    data$event <- data$death_event
    # Deaths and censoring on the landmark have no subsequent follow-up.
    # Keep their rows for the flow counts, and exclude them before modelling.
    if (landmark_days > 0) data$eligible <- data$followup > landmark_days
  } else {
    # Composites use any prior history and the earliest post-index event.
    pre_index_event_dates <- data[paste0(outcome$prefixes, "_pre_dem_eventdate")]
    first_post_index_event_date <- do.call(pmin, c(
      data[paste0(outcome$prefixes, "_post_dem_eventdate")],
      na.rm = TRUE
    ))

    data$prior <- rowSums(!is.na(pre_index_event_dates)) > 0L
    data$eligible <- !outcome$exclude_prior | !data$prior

    data$event <- as.integer(!is.na(first_post_index_event_date))
    data$time <- ifelse(
      data$event == 1,
      as.numeric(first_post_index_event_date - data$dementia_index_date),
      data$followup
    )
  }

  # An outcome recorded on the death date takes precedence over death.
  data$status <- factor(
    ifelse(data$event == 1, "outcome",
      ifelse(data$death_event == 1, "death", "censor")
    ),
    levels = c("censor", "outcome", "death")
  )

  data
}

# Shared sample selection for models and descriptive survival curves.
# Select A and the requested B1/B2 comparison before complete-case exclusions.
# Keep full comparison rows for audit counts and eligible candidates separately.
# Mortality index-day deaths are excluded; nonfatal day-zero exits are retained.
comparison_data <- function(endpoint, outcome, comparison) {
  is_comparison_patient <- endpoint$group_ab == "A" |
    (endpoint$group_ab == "B1" &
      (comparison == "B1" | endpoint$b2_flag == 1))
  comparison_patients <- endpoint[is_comparison_patient, , drop = FALSE]
  comparison_patients$exposure <- factor(
    ifelse(comparison_patients$group_ab == "A", "A", comparison),
    levels = c("A", comparison)
  )
  contrasts(comparison_patients$exposure) <- stats::contr.treatment(c("A", comparison))
  is_eligible_for_analysis <- comparison_patients$eligible
  if (outcome$family == "death") {
    # Exclude index-day deaths; retain zero-time censoring in the cohort.
    is_eligible_for_analysis <- is_eligible_for_analysis & !(comparison_patients$time == 0 & comparison_patients$event == 1)
  }
  # Nonfatal analyses retain day-zero exits, including index-day death.
  list(
    data = comparison_patients, include = is_eligible_for_analysis,
    candidates = comparison_patients[is_eligible_for_analysis, , drop = FALSE]
  )
}

# Drop incomplete records once, then use ordinary treatment contrasts with A
# and the first configured covariate level as the reference categories.
# Input: eligible patient rows plus this selection's required covariates.
# Output: analysis_patients and n_excluded, preserving row order and contrasts.
# Common complete cases use the union of selected adjustment covariates.
select_analysis_sample <- function(candidates, variables) {
  has_complete_covariates <- stats::complete.cases(candidates[c("exposure", variables)])
  analysis_patients <- candidates[has_complete_covariates, , drop = FALSE]
  for (covariate_name in c("exposure", variables)) {
    if (is.factor(analysis_patients[[covariate_name]])) {
      analysis_patients[[covariate_name]] <- droplevels(analysis_patients[[covariate_name]])
      if (nlevels(analysis_patients[[covariate_name]]) > 1L) {
        contrasts(analysis_patients[[covariate_name]]) <- stats::contr.treatment(levels(analysis_patients[[covariate_name]]))
      }
    }
  }
  list(analysis_patients = analysis_patients, n_excluded = sum(!has_complete_covariates))
}


# How the analysis sample was formed and which model was fit.
# Assemble the existing one-row model/cohort audit schema before fitting.
# Counts describe patients, never Lexis intervals; exported names stay fixed.
model_report <- function(cohort, sample, n_missing, outcome, comparison,
                         adjustment, method, covariates) {
  censored <- if (method == "fine_gray") sample$status == "censor" else sample$event == 0
  response <- switch(method,
    logistic = "event",
    fine_gray = "Surv(time, status)",
    aft = "Surv(time, event)",
    cox = "Surv(time, event)"
  )
  data.frame(
    outcome = outcome$id, comparison = paste0(comparison, "_vs_A"),
    adjustment = adjustment, adjustment_label = adjustment_label(adjustment), method = method,
    n_comparison = nrow(cohort$data),
    analysis_plan = "v3.1",
    analysis_type = if (outcome$family == "death" &&
      !is.null(outcome$landmark_days) && outcome$landmark_days > 0) {
      "landmark_sensitivity"
    } else {
      "primary"
    },
    landmark_days = if (outcome$family == "death" &&
      !is.null(outcome$landmark_days)) {
      outcome$landmark_days
    } else {
      0
    },
    time_scale = mortality_time_scale(if (outcome$family == "death" &&
      !is.null(outcome$landmark_days)) {
      outcome$landmark_days
    } else {
      0
    }),
    n_excluded_history = if (outcome$family == "death") 0L else sum(!cohort$data$eligible),
    n_excluded_zero_time = sum(cohort$data$eligible & !cohort$include),
    n_excluded_landmark_deaths = if (outcome$family == "death") {
      sum(!cohort$data$eligible & cohort$data$event == 1)
    } else {
      0L
    },
    n_excluded_landmark_censored = if (outcome$family == "death") {
      sum(!cohort$data$eligible & cohort$data$event == 0)
    } else {
      0L
    },
    n_eligible_before_missing = nrow(cohort$candidates),
    n_zero_time_censored = sum(sample$time == 0 & censored),
    n_excluded_missing = n_missing,
    n = nrow(sample), n_A = sum(sample$exposure == "A"),
    n_exposed = sum(sample$exposure == comparison),
    person_years = sum(sample$time) / 365.25,
    events = sum(sample$event),
    events_A = sum(sample$event[sample$exposure == "A"]),
    events_exposed = sum(sample$event[sample$exposure == comparison]),
    competing_deaths = if (outcome$family == "death" || method == "logistic") {
      NA_integer_
    } else {
      sum(sample$status == "death")
    },
    n_with_prior = sum(sample$prior),
    variance_method = if (method == "fine_gray") {
      "Patient-level robust"
    } else {
      "Model-based (independent patients)"
    },
    formula = paste(deparse(model_formula(covariates, response)), collapse = " "),
    log_likelihood = NA_real_, model_df = NA_integer_, AIC = NA_real_,
    fit_file = "", adjusted_curve_file = "",
    status = "ok", notes = "", stringsAsFactors = FALSE
  )
}
