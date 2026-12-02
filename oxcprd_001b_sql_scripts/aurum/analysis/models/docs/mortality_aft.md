# Mortality AFT analysis (`v3.1_aft`)

This is a v3.1 mortality analysis, alongside standard Cox and
[Lexis Cox](mortality_lexis.md). It uses `survival::survreg()` to fit days
from dementia diagnosis to death with Weibull, lognormal and log-logistic
distributions. The numerical fit uses patient rows, without Lexis expansion.

## Model and cohort

Follow the [shared mortality cohort rules](statistical_specification.md#shared-mortality-cohort-rules)
and complete-case settings. Exclude index-day deaths and retain zero-time
censoring without death. A zero-time censored patient contributes
`log S(0) = 0`: retain that patient in cohort counts and standardisation,
but omit the patient from numerical likelihood fitting. No time offset or
imputed event date is introduced.

The v3.1 fully adjusted set includes recognition site. The default separate
day-365 sensitivity models remaining survival after day 365 among patients
with follow-up strictly beyond that day. Its time ratios and parametric
distribution apply to residual lifetime; simply fitting diagnosis-origin
times after filtering would ignore truncation. See the
[landmark rules](statistical_specification.md#one-year-landmark-sensitivity).

Age at diagnosis is a required input field. In age-adjusted models it is
continuous in years, centred at the observed input-cohort mean or
`config$age_centre`, and enters linearly on log survival time. It stays
fixed throughout follow-up. Missingness exclusions follow the selected
adjustment sets; the unadjusted model has no age term. `yob_date` is not
required for this analysis.

Each model has a common distributional scale. Report `exp(beta)` as a
time ratio with a 95% Wald confidence interval. For example, 1.20 denotes
20% longer conditional survival quantiles relative to A, holding covariates
fixed. Compare distribution AIC only within the same patient sample,
comparison and adjustment; do not compare it directly with Cox
partial-likelihood AIC.

Review fitted survival shapes and distributional assumptions. Weibull AFT
also implies proportional hazards for fixed covariates; lognormal and
log-logistic generally do not. Schoenfeld tests do not diagnose the AFT
assumption and are not run here.

## Run and reuse

Follow the [running guide](running.md) for setup and data-source choices.
From the repository root:

```r
source("oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R")
aft_settings <- mortality_aft_config()
aft_results <- mortality_aft_main(config = aft_settings)
```

Loading defines functions only. Set `aft_settings$output_dir` before the
main call to choose a new results directory. The default is
`models/model_results/<timestamp>_v3_1_aft`.

Supply `data = raw_data` to `mortality_aft_main()` to avoid a database
read. To run from prepared patients, use `run_mortality_aft()` after
`prepare_data()`. Reuse prepared data only when derivation, selection and
age-centering settings match the intended analysis.

```r
export_mortality_aft_curves(aft_run_directory)
```

The exporter uses the saved configuration by default and regenerates
curves from saved fits. Changes to cohort selection or age specification
require fitting the models again.

## Calculation ownership

- [analysis_config.R](../R/analysis_config.R) defines `mortality_aft_config()`.
- [prepare_analysis_data.R](../R/prepare_analysis_data.R) derives covariates, mortality endpoints and selected patient samples.
- [fit_models.R](../R/fit_models.R) owns `fit_mortality_aft()` and its coefficient calculations.
- [survival_curves.R](../R/survival_curves.R) owns `standardised_mortality_aft_estimates()` and `mortality_aft_survival_curve()`.
- [aft_analysis.R](../R/aft_analysis.R) contains the complete AFT workflow; [model_files.R](../R/model_files.R) owns saved-fit curve exports.

Survival predictions are calculated on the standardised log-time scale
for each patient and each exposure, then averaged once per patient over
the same pooled comparison cohort. The common prediction-time helper
sets the horizon and reporting times. No adjusted-curve confidence
intervals or AFT-specific Kaplan–Meier exports are produced.


Reference: [survreg](https://stat.ethz.ch/R-manual/R-devel/library/survival/html/survreg.html).