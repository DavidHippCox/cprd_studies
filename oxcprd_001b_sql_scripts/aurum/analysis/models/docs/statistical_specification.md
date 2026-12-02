# Statistical specification

This document describes which patients are analysed, how the models are fitted,
and how to interpret the effect estimates and survival curves.

## Analyses

| Workflow | Model and age definition | Reported effect |
|---|---|---|
| v3.1 standard Cox mortality | Cox with continuous age at diagnosis | Conditional hazard ratio |
| v3.1 nonfatal outcomes | Cause-specific Cox; continuous baseline age where selected | Conditional hazard ratio |
| v3.1 care-home records | Logistic regression during observed follow-up | Conditional odds ratio |
| v3.1 optional nonfatal sensitivity | Fine–Gray subdistribution hazards | Subdistribution hazard ratio |
| v3.1 AFT mortality | Weibull, lognormal and log-logistic; continuous age at diagnosis | Conditional time ratio |
| v3.1 Lexis mortality | Cox with time-varying attained-age bands | Conditional hazard ratio |

The [AFT specification](mortality_aft.md) and [Lexis specification](mortality_lexis.md)
give method-specific fitting and prediction details.

## Input patients and comparisons

Input comes from the MariaDB view `aurum_oxcprd_001b.analysis_model`, or
an equivalent supplied raw data frame. Raw input contains one row per
`patid`. Model preparation checks patient uniqueness, exposure codes,
required columns and index/follow-up date consistency.

A is the reference. B1 and B2 are compared with A in separate analyses.
B2 is a subset of B1, identified by `b2_flag == 1` among B1 patients;
it is not a third mutually exclusive exposure in one model. Each comparison
retains A and the relevant B group.

The analysis clock is elapsed days since `dementia_index_date`. The input
`earliest_4` gives the observed follow-up limit. Internal calculations use
days; displayed years and person-years use 365.25 days per year.

## Covariates and complete cases

Covariate definitions and adjustment sets are owned by
[analysis_config.R](../R/analysis_config.R) and
[prepare_analysis_data.R](../R/prepare_analysis_data.R).

- `age_c` is age at the dementia index minus `config$age_centre`, or minus
  the mean observed age in the supplied input when that setting is `NULL`.
  It is not re-centred separately for each model or comparison.
- Sex, ethnicity, deprivation quintile, smoking status and index calendar
  year use the configured factor levels and treatment contrasts.
- Every fully adjusted model includes `rec_site`, for mortality,
  neuropsychiatric outcomes, medication outcomes and care-home placement.
  It expands each family's existing full set; other covariates in that set
  are unchanged. Site has levels `primary` (reference) and `hes`.
  Unadjusted and other adjustment tiers do not add site.
- `rec_site` is always read and coded as a shared baseline input, like sex
  and smoking. Reading the field does not itself add it to a model formula.
- Site is the SQL index-record source: ICD-10 present gives `hes`; otherwise
  a medcode or dementia drug product code gives `primary`. Prescription-only
  indices retain their `prodcodeid` through cohort preparation. Mixed indices
  retain the selected event's source codes, while subtype and term describe the
  combined classification. Recognition source therefore survives a Mixed or
  mixed-with-alcohol classification. Unknown site stays missing and unexpected
  values are rejected. Source adjustment describes an association conditional
  on the recording source, which is not necessarily a pure confounder.
- Baseline condition flags are derived from the supplied baseline-date
  fields. Other continuous covariates retain their configured numeric scale.
- The unadjusted models include exposure only. Other adjustment levels use
  the covariates defined for the relevant outcome family.

With `complete_cases = "common"`, each outcome/comparison uses patients
complete on the union of covariates in the selected adjustment levels.
With `"per_model"`, completeness uses the current model's covariates.
Consequently, missing site also excludes a patient from earlier adjustment
tiers for that outcome when the full tier is selected with common complete cases.
Missingness is reported before these exclusions.
These rules do not force the same patient population across
different outcomes or between the B1 and B2 comparisons.

Lexis replaces `age_c` in age-adjusted covariate sets with attained-age
bands derived from the birth-year input. Those interval covariates are
constructed after selecting the patient cohort.

## Shared mortality cohort rules

Mortality follow-up is elapsed time from dementia index to `earliest_4`.
Death is recorded when `merged_death` is observed and equals that limit.

- Exclude deaths occurring on the index date.
- Retain patients censored without death at zero elapsed time.
- Retain each included patient in cohort counts and the standardisation
  population, subject to the configured complete-case selection.
- In AFT fitting, zero-time censored patients contribute `log S(0) = 0`.
  They are omitted from numerical likelihood fitting but remain in the
  cohort and survival-prediction average.
- In Lexis fitting, the initial interval starts at -0.5 days to represent
  zero-time censoring. Reported person-time uses original observed elapsed
  days and does not add this initial half-day.

### One-year landmark sensitivity

This sensitivity is run separately from the primary diagnosis-origin analysis
for standard Cox, AFT and Lexis Cox. The default landmark is 365 elapsed days
after diagnosis (`mortality_landmark_sensitivity_days`); `NULL` disables it.
Its denominator contains patients alive and with observed follow-up
**strictly beyond** the landmark. Deaths and censoring on or before the
landmark remain in flow counts, but are excluded before complete-case
selection, fitting, KM curves, risk tables and standardisation.

The model clock is remaining follow-up after the landmark. Cox and AFT use
`Surv(followup - 365, event)`; AFT distributions and time ratios concern
remaining survival among landmark entrants, not the original diagnosis-origin
survival distribution. This is a residual-life model, not a truncated AFT
likelihood on original survival times. Lexis begins at the attained age on
the landmark date, with initial `tstart = 0`; its age paths remain aligned
with calendar time. Only the primary run retains the -0.5-day convention.

Exposure and baseline covariates, including age at diagnosis, source and
diagnosis year, are unchanged. Age centring is not recalculated for landmark
survivors. Lexis attained age continues to change during follow-up.

The sensitivity estimates associations conditional on surviving and remaining
observed to the landmark; it is not mortality in the original cohort.
Independent censoring assumptions still apply. Each run writes a separate
`landmark_365d/` directory, with `analysis_type`, `landmark_days`,
`time_scale`, pre-landmark death/censor counts, eligible counts and post-entry
person-years in diagnostics. Curves label time since the landmark.
Only the child run's entrants supply its prediction averages.

Changes to patient selection or endpoint definitions require refitting.
Regenerating figures uses the patients and endpoint in the saved fit.

## Nonfatal outcomes and competing deaths

The supplied post-index outcome fields represent events strictly after
index and no later than the observed follow-up limit. Composite outcomes
use the earliest component event. Records on or before the index date
are history. Primary analyses retain patients with that history; the
relevant `_no_prior` sensitivity excludes them.

For a nonfatal endpoint:

1. A recorded post-index outcome determines `event = 1` and its elapsed
   event time. An outcome on the death date takes precedence over death.
2. Otherwise, use the observed follow-up time and `event = 0`.
3. Retain zero-time exits, including index-day deaths, as censored records
   for the binary cause-specific Cox endpoint.
4. The separate competing-event `status` is `outcome` when `event = 1`,
   otherwise `death` when death equals the follow-up limit, otherwise
   `censor`. Death therefore takes precedence over a censoring tie.

Cause-specific Cox censors deaths. Optional Fine–Gray analysis uses the
three-level `status`, estimates censoring weights by exposure and uses
patient-level robust variance for the expanded rows. An index-day death
remains a competing death at time zero in that representation.

Care-home analyses use logistic regression for the recorded binary
outcome during follow-up; they do not produce a Cox survival curve.

## Model fitting and diagnostics

Fixed-covariate Cox uses `Surv(time, event)`; Lexis Cox uses
`Surv(tstart, tstop, event)`. Both use Efron ties for the configured
analysis runs. Coefficient intervals use model-based variance
except Fine–Gray, which uses patient-level robust variance.

AFT fits a common distributional scale within each model and reports
`exp(beta)` as a time ratio. Age at diagnosis remains fixed throughout
follow-up. See [the AFT document](mortality_aft.md) for distributions and
interpretation.

Cox proportional hazards are assessed with `survival::cox.zph()`. Paired
figures show Schoenfeld smooths and scaled residuals for the selected
adjustment levels. These tests do not assess the AFT distributional assumption.

## Survival predictions and uncertainty

Descriptive mortality curves are Kaplan–Meier estimates within actual
exposure groups, before covariate complete-case exclusions. They use
Greenwood variance and log–log pointwise confidence limits.

Adjusted Cox, AFT and Lexis curves are marginal standardised survival:

1. Use the fitted model's selected patient population.
2. Set everyone's exposure to A while retaining their other characteristics.
3. Calculate each patient's survival at each prediction time.
4. Average the survival probabilities with equal weight per patient.
5. Repeat for B1 or B2 over the same patient population.

For Lexis, integrate each patient's complete deterministic attained-age
path before averaging once per patient. A patient with more interval rows
receives no extra weight. Individual prediction paths continue through the
plotting horizon even after that patient's observed follow-up ended.

Standardised curves stop at the shorter of the two exposure groups'
maximum observed follow-up. The grid includes the configured number of
regularly spaced points and exact requested reporting times within that
horizon. This is separate from the observed-data KM follow-up ranges.

The standard Cox curves use pointwise delta-method intervals incorporating
baseline and coefficient uncertainty jointly, conditional on the fixed
observed standardisation covariates. Log–log transformation keeps limits
within 0–1. V3.1 AFT and Lexis adjusted curves currently contain point
estimates only. Hazard/time-ratio intervals and KM intervals remain
available where produced.

Observed risk tables count patients in their actual exposure groups,
including those exiting exactly at the displayed time in the count just
before that time. They are not predicted survivor counts for the
hypothetical standardised populations.

Nonfatal Cox curves show **net event-free survival with deaths censored**.
They are not cumulative incidence in the presence of competing mortality.
The conditional model effect and marginal survival curve are different
summaries of the same fitted model.

## Patients used for models and survival curves

Models and adjusted survival curves use the eligible patients with complete
data for the selected adjustment sets, as described above. Three details
matter when interpreting the results:

- **Kaplan–Meier curves** use eligible mortality patients before exclusions
  for missing adjustment covariates. They can therefore represent more patients
  than the adjusted models and curves.
- **AFT models** omit patients censored at day zero from numerical fitting,
  because their likelihood contribution is zero on the log scale. These
  patients remain in cohort counts and in the average predicted survival.
- **Lexis models** represent each patient using several age intervals. These
  intervals are periods of follow-up for the same person, not extra patients.
  Survival predictions are averaged once per patient.

Within each adjusted comparison, the A and B curves use the same combined
patient population, with exposure changed for prediction. Different outcomes
or the A–B1 and A–B2 comparisons can use different patient populations.

See the [running guide](running.md#saved-results) for saved files and
[the test guide](../tests/README.md) for checks of the calculations.
