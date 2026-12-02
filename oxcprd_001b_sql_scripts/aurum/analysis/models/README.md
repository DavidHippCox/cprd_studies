# CPRD Aurum analysis models

Load the implementation once with [load_models.R](load_models.R), then call
the analysis function you need. All implementation files are in `R/`.
Sourcing the loader defines functions; it does not read data or run an analysis.

```r
source("oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R")
aft_settings <- mortality_aft_config()
aft_results <- mortality_aft_main(config = aft_settings)
```

## Run an analysis

The [running guide](docs/running.md) contains setup, database, supplied-data,
prepared-data and saved-model instructions.

| Analysis | Configuration | Run from raw input or database | Workflow implementation |
|---|---|---|---|
| v3.1 outcomes | `model_config()` | `model_main()` | [outcome_analysis.R](R/outcome_analysis.R) |
| v3.1 mortality standard Cox with continuous baseline age | `mortality_cox_config()` | `mortality_cox_main()` | [outcome_analysis.R](R/outcome_analysis.R) |
| v3.1 mortality AFT with continuous baseline age | `mortality_aft_config()` | `mortality_aft_main()` | [aft_analysis.R](R/aft_analysis.R) |
| v3.1 mortality Cox with attained-age bands | `mortality_lexis_config()` | `mortality_lexis_main()` | [lexis_analysis.R](R/lexis_analysis.R) |

V3.1 adds `rec_site` (primary care reference; HES comparison) to every fully
adjusted model, including non-mortality outcomes. Primary analyses start at diagnosis. Each runner
also writes a mortality-only landmark sensitivity to `landmark_365d/`,
including only patients followed beyond day 365 and using residual survival
after that day. See [cohort rules](docs/statistical_specification.md#one-year-landmark-sensitivity).
Set `config$mortality_landmark_sensitivity_days <- NULL` to skip it.

Each workflow file contains its input preparation entry function, prepared-data
runner and per-model fit/checkpoint sequence. This gives each analysis one
reading route without extra launcher scripts.

## Directory map

| File | Responsibility |
|---|---|
| [load_models.R](load_models.R) | One explicit source order for all definitions |
| [R/outcome_analysis.R](R/outcome_analysis.R) | Standard Cox mortality and other outcomes |
| [R/aft_analysis.R](R/aft_analysis.R) | AFT mortality workflow |
| [R/lexis_analysis.R](R/lexis_analysis.R) | Lexis mortality workflow |
| [R/workflow_common.R](R/workflow_common.R) | Landmark dispatch, progress and fit-warning capture |
| [R/analysis_config.R](R/analysis_config.R) | Outcomes, comparisons, adjustment sets, model jobs and validation |
| [R/prepare_analysis_data.R](R/prepare_analysis_data.R) | Patient covariates, endpoints, eligibility, complete cases and sample reports |
| [R/lexis_intervals.R](R/lexis_intervals.R) | Calendar-age calculations and patient-to-interval expansion |
| [R/fit_models.R](R/fit_models.R) | Model equations, numerical fitting and coefficient tables |
| [R/survival_curves.R](R/survival_curves.R) | Numerical KM, Cox, AFT and Lexis survival calculations |
| [R/diagnostics.R](R/diagnostics.R) | Cox PH calculations and diagnostic tables |
| [R/plot_results.R](R/plot_results.R) | Survival, observed risk-table and PH figures |
| [R/model_files.R](R/model_files.R) | Job manifests, curve files and saved-model exports |

Implementation files do not source one another. The loader also loads the
shared [database connector](../database.R) and [output conventions](../output.R).

```mermaid
flowchart LR
    settings[Configuration] --> workflow[Chosen workflow]
    input[Database or supplied patients] --> workflow
    workflow --> selection[Prepare and select patients]
    selection --> fitting[Fit model]
    fitting --> assessment[Diagnostics and survival predictions]
    assessment --> output[Plots, tables and saved models]
```

## Review a calculation

- **Patient selection:** [statistical specification](docs/statistical_specification.md), then `prepare_data()`, `make_endpoint()`, `comparison_data()` and `select_analysis_sample()`.
- **Model equations:** adjustment sets in `analysis_config.R`, then the corresponding fitter in `fit_models.R`.
- **Survival curves:** `standardised_curve_times()`, the method-specific estimator and its curve builder in `survival_curves.R`.
- **Uncertainty:** `cox_baseline_at_times()`, `standardised_cox_estimates()` and `curve_confidence_limits()`. V3.1 AFT/Lexis adjusted curves contain point estimates only.
- **Age handling:** [AFT specification](docs/mortality_aft.md) or [Lexis specification](docs/mortality_lexis.md), followed by their fitting/prediction functions.
- **Warnings and checkpoints:** the chosen workflow file and `capture_model_fit()` in `workflow_common.R`.
- **Saved results:** `model_jobs.csv`, `diagnostics.csv`, then the matching exporter in `model_files.R`.

The numerical functions use explicit patient, interval, relative-hazard,
cumulative-hazard and survival-probability names. Workflow comments identify
population changes, diagnostic stages and file-writing checkpoints.
