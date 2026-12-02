# Mortality Cox analysis with attained-age Lexis intervals (`v3.1_lexis`)

This is a v3.1 all-cause mortality analysis, alongside standard Cox and
[AFT with continuous baseline age](mortality_aft.md). The primary SQL cohort
and exposures remain those of v2; fully adjusted mortality additionally
includes recognition site. Compare B1 with A and
B2 with A separately; A is the reference and B2 is a subset of B1.

## Age, time scale and fitting

Replace `age_c` in age-adjusted covariate sets with time-varying
`attained_age_band`: 40–44, 45–49, ..., 95–99 and 100+. Other covariates
stay at baseline. Drop unused age-band levels after expansion; the lowest
observed band in the fitted sample is the reference.

Use `survival::survSplit()` on attained age and then restore elapsed days
since dementia diagnosis. Fit an Efron-ties Cox model with
`Surv(tstart, tstop, event)` and model-based standard errors. Time since
diagnosis remains the model clock. Intervals are contiguous and
non-overlapping; only a patient's terminal observed interval can contain
a death. Splitting does not add independent patients.

`yob_date` represents 1 January of the recorded birth year. Calendar-year
fractions put integer-age cuts on 1 January, including leap years. A death
exactly at a cut belongs to the preceding `(start, stop]` interval. The
first interval starts at -0.5 days to represent zero-time censoring;
reported person-years retain original follow-up days and do not count
that initial half-day. These conventions are unchanged by reorganisation.

Use the [shared mortality cohort rules](statistical_specification.md#shared-mortality-cohort-rules):
exclude index-day deaths and retain zero-time censoring without death.
Complete-case selection occurs at patient level before interval expansion.

The separate day-365 sensitivity includes only patients followed beyond day
365. Intervals and prediction paths start at the attained age on that day,
with initial `tstart = 0`, and use time since the landmark. Baseline
covariates and exposure remain fixed at diagnosis. See the
[landmark specification](statistical_specification.md#one-year-landmark-sensitivity).

## Run and reuse

Follow the [running guide](running.md) for setup and data-source choices.
From the repository root:

```r
source("oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R")
lexis_settings <- mortality_lexis_config()
lexis_results <- mortality_lexis_main(config = lexis_settings)
```

Loading defines functions only. Set `lexis_settings$output_dir` before the
main call to choose a new results directory. The default is
`models/model_results/<timestamp>_v3_1_lexis`.

The main function reads `analysis_model`, including `yob_date`. Supply
`data = raw_data` to avoid the database read. Use
`run_mortality_lexis()` for patients already prepared with
`prepare_mortality_lexis()`, with compatible preparation settings.

## Prediction and diagnostics

Adjusted curves average once per selected patient, with exposure set to
A and then B1/B2 over the same patient cohort. Integrate the fitted
baseline hazard along each patient's complete deterministic attained-age
path through the prediction horizon, even after observed follow-up ends.
Baseline calculations and prediction paths are shared across exposures.
Patients with more interval rows receive no extra weight.

Adjusted Lexis curves contain point estimates without confidence
intervals. Hazard-ratio intervals remain available. Descriptive mortality
Kaplan–Meier curves retain their confidence intervals. Risk tables count
patients in their actual exposure groups.

```r
export_mortality_lexis_curves(lexis_run_directory)
export_ph_plots(lexis_run_directory)
```

Use the matching saved-model exporter: `export_adjusted_curves()` is for
fixed-covariate standard Cox models (v2 or v3.1). Lexis archives retain patient covariates
and IDs, interval IDs, age boundaries and counting-process fits. Review
patient/death/interval counts, original person-years, missingness, sparse
age bands, convergence, PH tests and export failures.

For long runs, `model_jobs.csv` records progress; interrupted jobs can
remain `running`. The Lexis workflow preserves a reusable model fit
before diagnostics and curves, so that archive may be incomplete after
an interruption. The existing checkpoint order is preserved.

Set `config$adjusted_curve_outcomes <- character()` to defer adjusted
curves. To export later, pass compatible saved settings with
`adjusted_curve_outcomes` restored to `"death"`. Reduce
`adjusted_curve_points` to reduce prediction work. Reload definitions
before rerunning changed code.

## Calculation ownership

- [analysis_config.R](../R/analysis_config.R) defines `mortality_lexis_config()`.
- [lexis_intervals.R](../R/lexis_intervals.R) owns calendar-age calculations, `prepare_mortality_lexis()`, interval expansion and full prediction paths.
- [fit_models.R](../R/fit_models.R) owns `fit_mortality_lexis()`.
- [survival_curves.R](../R/survival_curves.R) owns the shared Cox baseline and `standardised_mortality_lexis_estimates()`.
- [lexis_analysis.R](../R/lexis_analysis.R) contains the complete Lexis workflow; [model_files.R](../R/model_files.R) owns saved-fit curve exports.

## Comparison with AFT and baseline-age Cox

Choose which mortality variant is primary and how AFT distributions will
be selected. Lexis and AFT differ in both model family and age adjustment;
Standard Cox with continuous baseline age is a closer age-adjustment comparison
for the AFT models. Check patient IDs and death counts before comparing
methods. Compare AFT AIC only within the same patient sample, comparison
and adjustment, and not directly with Cox partial-likelihood AIC.

The current AFT/Lexis curves omit adjusted-curve uncertainty. Any addition of
uncertainty calculations or nonlinear baseline-age sensitivity models is
a scientific change separate from the directory reorganisation.

References: [survSplit](https://stat.ethz.ch/R-manual/R-devel/library/survival/html/survSplit.html),
[coxph](https://stat.ethz.ch/R-manual/R-devel/library/survival/html/coxph.html),
[cox.zph](https://stat.ethz.ch/R-manual/R-devel/library/survival/html/cox.zph.html).