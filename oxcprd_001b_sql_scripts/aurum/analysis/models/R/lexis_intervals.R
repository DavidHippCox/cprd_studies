# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan version: v3.1 mortality
# Attained-age calculations and patient-to-interval transformations.
# Loaded by ../load_models.R. Do not source other implementation files here.

# Define age-based survival intervals
# Birth dates in this project are imputed 1 January of the birth year.
# Calendar-year fractions make integer-age cuts exact.
mortality_calendar_age <- function(days, birth_year) {
  calendar_year <- as.integer(format(as.Date(floor(days), origin = "1970-01-01"), "%Y"))
  year_start_day <- as.numeric(as.Date(sprintf("%04d-01-01", calendar_year)))
  following_year_start_day <- as.numeric(as.Date(sprintf("%04d-01-01", calendar_year + 1L)))
  calendar_year - birth_year + (days - year_start_day) / (following_year_start_day - year_start_day)
}

# Convert age boundaries back to dates
mortality_age_days <- function(age, birth_year) {
  integer_age <- floor(age)
  calendar_year <- birth_year + integer_age
  year_start_day <- as.numeric(as.Date(sprintf("%04d-01-01", calendar_year)))
  following_year_start_day <- as.numeric(as.Date(sprintf("%04d-01-01", calendar_year + 1L)))
  year_start_day + (age - integer_age) * (following_year_start_day - year_start_day)
}

# Prepare patient covariates and index age before constructing model intervals.
# Input and output each contain one row per patient; time remains in days.
prepare_mortality_lexis <- function(data, config) {
  data <- prepare_data(data, config)
  require_columns(data, "yob_date")
  data$yob_date <- as.Date(data$yob_date)
  if (anyNA(data$yob_date)) stop("Lexis analysis requires a birth year for every patient.")
  index_calendar_age <- as.integer(format(data$dementia_index_date, "%Y")) -
    as.integer(format(data$yob_date, "%Y"))
  data$attained_age_band <- cut(index_calendar_age, config$age_breaks, right = FALSE)
  data
}

# Transform patient follow-up into contiguous attained-age model intervals.
# Events belong only to the terminal interval; boundary events use (start,stop].
# Diagnosis-origin runs keep -0.5-day entry; landmark entry starts at zero.
expand_mortality_lexis <- function(data, age_breaks) {
  data$lexis_patient <- seq_len(nrow(data))
  data$birth_year <- as.integer(format(data$yob_date, "%Y"))
  origin_date <- if ("analysis_origin_date" %in% names(data)) {
    data$analysis_origin_date
  } else data$dementia_index_date
  data$index_day <- as.numeric(origin_date)
  data$age_start <- mortality_calendar_age(data$index_day, data$birth_year)
  data$age_stop <- mortality_calendar_age(data$index_day + data$time, data$birth_year)
  positive_followup_patients <- data[data$time > 0, , drop = FALSE]
  if (nrow(positive_followup_patients)) {
    positive_followup_patients <- survival::survSplit(
      Surv(age_start, age_stop, event) ~ ., # ~. other variables from config/adjustment set
      data = positive_followup_patients,
      cut = age_breaks[is.finite(age_breaks)], na.action = stats::na.pass
    )
  }
  # Keep zero-time censoring as a positive counting-process interval.
  interval_model_rows <- rbind(positive_followup_patients, data[data$time == 0, , drop = FALSE])
  interval_model_rows$tstart <- round(mortality_age_days(
    interval_model_rows$age_start,
    interval_model_rows$birth_year
  ) - interval_model_rows$index_day)
  interval_model_rows$tstop <- round(mortality_age_days(
    interval_model_rows$age_stop,
    interval_model_rows$birth_year
  ) - interval_model_rows$index_day)
  # Only diagnosis-origin runs retain zero-time censoring. Landmark runs
  # require positive residual follow-up and enter at the landmark itself.
  is_first_interval <- !duplicated(interval_model_rows$lexis_patient)
  landmark_days <- if ("landmark_days" %in% names(interval_model_rows)) {
    interval_model_rows$landmark_days
  } else rep(0, nrow(interval_model_rows))
  interval_model_rows$tstart[is_first_interval] <- ifelse(
    landmark_days[is_first_interval] > 0, 0, -0.5
  )
  interval_model_rows$attained_age_band <- cut(interval_model_rows$age_start, age_breaks, right = FALSE)
  interval_model_rows <- interval_model_rows[order(interval_model_rows$lexis_patient, interval_model_rows$tstart), , drop = FALSE]
  rownames(interval_model_rows) <- NULL
  interval_model_rows
}

# Continue every patient's attained-age path through the plotting horizon,
# including the period after their observed follow-up ended.
mortality_lexis_prediction_paths <- function(cohort, maximum, age_breaks) {
  cohort$.lexis_curve_id <- seq_len(nrow(cohort))
  cohort$time <- maximum
  cohort$event <- 0L
  expand_mortality_lexis(cohort, age_breaks)
}
