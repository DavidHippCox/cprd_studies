# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2 and v3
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
  date_columns <- c(
    "dementia_index_date", "earliest_4", "merged_death",
    "yob_date", unname(config$baseline_dates)
  )
  data[date_columns] <- lapply(data[date_columns], as.Date)
  numeric_columns <- c("b2_flag", "age_at_dementia_index", unname(config$numeric_fields))
  data[numeric_columns] <- lapply(data[numeric_columns], as.numeric)
  data$sex <- factor(data$gender, c(1, 2), c("Male", "Female"))
  data$ethnicity <- factor(
    data$ethnic_6, c(4, 1, 2, 3, 5, 6),
    c("White", "Asian", "Black", "Mixed", "Other", "Unknown")
  )
  data$imd <- factor(data$imd_2019_quintile, 1:5)
  data$smoking <- factor(
    data$smoking_status,
    c("non-smoker", "current-smoker", "ex-smoker")
  )
  # select fields for different adjustment levels
  data$index_year <- factor(format(data$dementia_index_date, "%Y"))
  for (column_name in names(config$numeric_fields)) {
    data[[column_name]] <- data[[config$numeric_fields[[column_name]]]]
  }
  for (column_name in names(config$baseline_dates)) {
    data[[column_name]] <- as.integer(!is.na(data[[config$baseline_dates[[column_name]]]]))
  }
  # fields in all adjustment levels
  data$followup <- as.numeric(data$earliest_4 - data$dementia_index_date)
  data$death_event <- as.integer(!is.na(data$merged_death) &
    data$merged_death == data$earliest_4)
  index_calendar_age <- as.integer(format(data$dementia_index_date, "%Y")) -
    as.integer(format(data$yob_date, "%Y"))
  data$attained_age_band <- cut(index_calendar_age, config$age_breaks, right = FALSE)
  data
}

# Transform patient follow-up into contiguous attained-age model intervals.
# Events belong only to the terminal interval; boundary events use (start,stop].
# Preserve the existing -0.5-day first-start convention and row ordering.
expand_mortality_lexis <- function(data, age_breaks) {
  data$lexis_patient <- seq_len(nrow(data))
  data$birth_year <- as.integer(format(data$yob_date, "%Y"))
  data$index_day <- as.numeric(data$dementia_index_date)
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
  # The negative first start also represents patients censored on day zero.
  # This half-day entry convention changes no observed death/censor dates. # ASK MC
  is_first_interval <- !duplicated(interval_model_rows$lexis_patient)
  interval_model_rows$tstart[is_first_interval] <- -0.5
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
