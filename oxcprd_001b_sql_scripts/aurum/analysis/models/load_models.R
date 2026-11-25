# Load model definitions without reading data, fitting models or writing results.
# Source this file to load into the calling environment, or call load_models()
# with an explicit destination environment. Module source order is centralised.
load_models <- local({
  source_paths <- Filter(Negate(is.null), lapply(sys.frames(), function(frame) frame$ofile))
  if (!length(source_paths)) stop("Source load_models.R to locate the models directory.")
  default_models_directory <- dirname(normalizePath(tail(source_paths, 1L)[[1L]]))
  function(models_directory = default_models_directory, envir = parent.frame()) {
    models_directory <- normalizePath(models_directory, mustWork = TRUE)
    shared_analysis_directory <- dirname(models_directory)
    # Preserve survival formula evaluation used by the existing Lexis code.
    library(survival)
    # output.R captures its own source location for the unchanged results path.
    for (shared_file in c("database.R", "output.R")) {
      source(file.path(shared_analysis_directory, shared_file), local = envir)
    }
    module_files <- c(
      "analysis_config.R", "prepare_analysis_data.R", "lexis_intervals.R",
      "fit_models.R", "diagnostics.R", "survival_curves.R",
      "plot_results.R", "model_files.R", "workflow_common.R", "outcome_analysis.R",
      "aft_analysis.R", "lexis_analysis.R"
    )
    for (module_file in module_files) {
      source(file.path(models_directory, "R", module_file), local = envir)
    }
    invisible(envir)
  }
})
load_models(envir = environment())
