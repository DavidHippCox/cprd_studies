# Running the model analyses

All analyses use one loader and direct function calls. The examples below use
paths relative to the repository root. Use an absolute path to `load_models.R`
when working elsewhere.

## Requirements

```r
install.packages(c(
  "DBI", "RMariaDB", "keyring", "survival",
  "ggsurvfit", "survminer", "ggplot2", "ggrastr", "cowplot"
))
```

The numerical tests require base R and `survival`. Database reads additionally
use `DBI`, `RMariaDB` and `keyring`; figure exports use the plotting packages.
The input view is `aurum_oxcprd_001b.analysis_model`, produced by the
[Aurum cohort preparation scripts](../../../README.md).

## Database connection

Set the connection values in a Git-ignored `.Renviron` or protected user
environment, as described in the [shared setup guide](../../README.md#setup):

```text
OXCPRD_DB_HOST=127.0.0.1
OXCPRD_DB_PORT=3306
OXCPRD_DB_NAME=aurum_oxcprd_001b
OXCPRD_DB_VIEW=analysis_model
OXCPRD_DB_USER=your_readonly_username
```

The account needs `SELECT` access to the view. The connector retrieves the
password from the encrypted file keyring. Create the entry once:

```r
kb <- keyring::backend_file$new()
kb$keyring_create("oxcprd_secrets")
kb$set(service = "OXCPRD_DB_PASSWORD", keyring = "oxcprd_secrets")
```

These calls prompt for the keyring master password and database password.
The [database connector](../../database.R) owns retrieval and connection handling.

## Load the functions

```r
source("oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R")
```

Load once per R session, or reload after changing implementation code. Loading
does not connect to MariaDB, fit a model or write results. Select the analysis
through its configuration and actual main function:

| Analysis | Configuration | Main function | Prepared-data runner |
|---|---|---|---|
| v3.1 outcomes | `model_config()` | `model_main()` | `run_models()` |
| v3.1 standard Cox mortality | `mortality_cox_config()` | `mortality_cox_main()` | `run_models()` |
| v3.1 AFT mortality | `mortality_aft_config()` | `mortality_aft_main()` | `run_mortality_aft()` |
| v3.1 Lexis mortality | `mortality_lexis_config()` | `mortality_lexis_main()` | `run_mortality_lexis()` |

The main functions read raw database rows when `data` is `NULL`, prepare those
patients and call the corresponding prepared-data runner.

## Run from the database

Run the relevant example after loading the functions:

```r
# Standard Cox mortality, including the day-365 landmark sensitivity.
cox_settings <- mortality_cox_config()
cox_results <- mortality_cox_main(config = cox_settings)
```

```r
# Outcomes: every fully adjusted model includes recognition site.
outcome_settings <- model_config()
outcome_results <- model_main(config = outcome_settings)
```

```r
# v3.1 AFT mortality: Weibull, lognormal and log-logistic distributions.
aft_settings <- mortality_aft_config()
aft_results <- mortality_aft_main(config = aft_settings)
```

```r
# v3.1 mortality Cox with changing attained-age bands.
lexis_settings <- mortality_lexis_config()
lexis_results <- mortality_lexis_main(config = lexis_settings)
```

Change settings before the call. For example:

```r
aft_settings <- mortality_aft_config()
aft_settings$comparisons <- "B1"
aft_settings$adjustments <- c("age_adjusted", "fully")
aft_settings$output_dir <- "K:/path/to/a/new/aft_results"
aft_results <- mortality_aft_main(config = aft_settings)
```

Default results are under `models/model_results/`: `<timestamp>_v3_1`
for the outcome workflow, and `<timestamp>_v3_1_cox`,
`<timestamp>_v3_1_aft`, or `<timestamp>_v3_1_lexis` for mortality-only runs.
Each call
requires a new output directory unless `allow_existing = TRUE` is deliberately
supplied. Reusing a directory can retain files from a previous run.

For a non-interactive run without a launcher file:

```text
Rscript -e "source('oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R'); mortality_aft_main()"
```

## Landmark sensitivity

All three mortality methods run the primary analysis and a
separate sensitivity in `landmark_365d/` with results found in tables as `results$landmark`.


Deaths/censoring on or before day 365 are excluded from landmark entrants,
risk tables and standardisation. Follow-up is measured after day 365; AFT
time ratios refer to remaining survival. Covariates and exposure stay at
diagnosis, while Lexis attained age advances to the new entry date.

```r
cox_settings <- mortality_cox_config()
cox_settings$mortality_landmark_sensitivity_days <- NULL # Primary only.
# Or choose another prespecified sensitivity day:
cox_settings$mortality_landmark_sensitivity_days <- 365
```

To run only the sensitivity in a fresh directory, set
`config$mortality_landmark_days <- 365` and
`config$mortality_landmark_sensitivity_days <- NULL`.
A positive current landmark never spawns another sensitivity.
The default is 365 elapsed days, not a calendar anniversary. Years in curves
and person-time still use 365.25 days per year.

## Use supplied data

All workflows expect `rec_site` as a shared baseline field, with values
`primary` or `hes` (missing values remain missing). It is required in the
input even when only unadjusted models are selected. Only fully adjusted
formulas include it.

Pass raw rows with the required database-view columns to bypass the database
read. Derivation and selection still occur inside the main function:

```r
aft_settings <- mortality_aft_config()
aft_results <- mortality_aft_main(config = aft_settings, data = raw_data)
```

To reuse a saved prepared patient dataset, call the prepared-data runner:

```r
aft_settings <- mortality_aft_config()
prepared_patients <- readRDS("K:/path/to/completed_run/analysis_data.rds")
aft_results <- run_mortality_aft(prepared_patients, config = aft_settings)
```

Prepared patients must match the chosen analysis settings. Standard Cox and AFT use
`prepare_data()`; Lexis uses `prepare_mortality_lexis()` before its runner.
Sample selection and Lexis interval expansion remain part of the runner.

## Saved results

Each results directory contains the files needed to inspect the analysis and
reuse its fitted models:

| File | Purpose |
|---|---|
| `config_used.R` | Settings used for the run |
| `sessionInfo.txt` | R and package versions |
| `analysis_data.rds` | Prepared patient data, when input saving is enabled |
| `model_jobs.csv` | Models requested, their status and saved-model paths |
| `estimates.csv` | Effect estimates, standard errors, confidence intervals and p-values |
| `diagnostics.csv` | Patient/event counts, fit information and reported problems |
| `missingness.csv` | Missing covariate counts before complete-case selection |
| `OUTCOME/*.rds` | Fitted models, coefficient tables and model-specific patient information |
| `OUTCOME/adjusted_curves/` | Standardised survival estimates and figures |

Cox runs also produce PH-test results and diagnostic figures where enabled.
Descriptive mortality Kaplan–Meier results are stored in `death/curves/` where
enabled. Check the patient counts and reported problems before interpreting
coefficients or curves.

## Regenerate curves and diagnostics

Load definitions, then use the exporter corresponding to the saved models:

```r
export_adjusted_curves(cox_run_directory)
export_mortality_aft_curves(aft_run_directory)
export_mortality_lexis_curves(lexis_run_directory)
export_ph_plots(cox_run_directory)
```

The run must contain its current `model_jobs.csv`, saved models and settings.
Exporters use the saved configuration by default. Pass the run directory
(e.g. `file.path(cox_run_directory, "landmark_365d")`) to regenerate landmark
curves. Archived origins and selected patients determine the curve context.
They can overwrite generated
figures and tables; they do not refit models or change the selected patients.
For one saved curve:

```r
plot_saved_curve(readRDS(curve_file))
```

Use [the statistical specification](statistical_specification.md) for patient
selection, model definitions and interpretation, and the [AFT](mortality_aft.md) or
[Lexis](mortality_lexis.md) document for model-specific details.