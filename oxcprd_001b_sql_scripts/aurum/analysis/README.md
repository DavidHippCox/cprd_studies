# OXCPRD_001B Aurum analyses [Work in process]

V3 mortality includes AFT and Lexis Cox models. Other outcome models and
preprocessing remain v2. See the [v3 plan](models/docs/statistical_specification.md#analyses) and
[model guide](models/README.md) for methods and configuration.

## Setup

Install the packages in [the model running guide](models/docs/running.md#requirements) or
[descriptives/README.md](descriptives/README.md). Database reads need `DBI`,
`RMariaDB` and `keyring`; model fitting needs `survival`.

Set connection values in a Git-ignored `.Renviron` or protected user environment:

```text
OXCPRD_DB_HOST=127.0.0.1
OXCPRD_DB_PORT=3306
OXCPRD_DB_NAME=aurum_oxcprd_001b
OXCPRD_DB_VIEW=analysis_model
OXCPRD_DB_USER=your_readonly_username
```

Store the password in the [file keyring](models/docs/running.md#database-connection).

## Run

For models, source the single loader, create the chosen configuration and call
its main function. See [the running guide](models/docs/running.md) for examples.
Descriptives retain their separate entry script:

| Workflow | Load script | Configuration / main function | Default output |
|---|---|---|---|
| V3 AFT mortality | `models/load_models.R` | `mortality_aft_config()` / `mortality_aft_main()` | `models/model_results/<timestamp>_v3_aft` |
| V3 Lexis mortality | `models/load_models.R` | `mortality_lexis_config()` / `mortality_lexis_main()` | `models/model_results/<timestamp>_v3_lexis` |
| V2 outcomes | `models/load_models.R` | `model_config()` / `model_main()` | `models/model_results/<timestamp>` |
| Descriptives | `descriptives/distributions.R` | `distribution_config()` / `distribution_main()` | `descriptives/distribution_results/<timestamp>` |

```r
source("oxcprd_001b_sql_scripts/aurum/analysis/models/load_models.R")
config <- mortality_aft_config()
results <- mortality_aft_main(config = config)
```

Set `config$output_dir` before the main function call to override model output defaults.
The descriptives entry script also supports `Rscript` and an optional
output-directory argument. Results are Git-ignored. New runs
reject nonempty directories; `allow_existing = TRUE` permits deliberate reuse
and can retain stale files.

## Reuse data and saved fits

Main functions accept `data = raw_data` to skip database access. For v2,
`prepare_data()` and `run_models()` expose the stages; Lexis uses
`prepare_mortality_lexis()` and `run_mortality_lexis()`. AFT uses
`prepare_data()` and `run_mortality_aft()`. Reuse prepared data only when its
transformations match the workflow.

Load saved settings with `read_run_config(run_dir)`; this resets the output
path to the supplied directory. Choose a fresh output directory before refitting.

| Saved fits | Curve exporter |
|---|---|
| V3 AFT | `export_mortality_aft_curves(run_dir)` |
| V3 Lexis | `export_mortality_lexis_curves(run_dir)` |
| V2 Cox | `export_adjusted_curves(run_dir)` |

Use `export_ph_plots(run_dir)` for Cox PH plots. Exporters can overwrite plots;
they do not update fitted samples. Runs save settings, source metadata when
available, `run_info.csv`, `sessionInfo.txt` and a model-job manifest. New V3
settings, run information, estimates and diagnostics identify `analysis_variant`
as `v3_aft` or `v3_lexis`, with `analysis_plan = "v3"` for both.
