# Run from the sql_scripts, analysis, or writeup directory.
working_directory <- getwd()
analysis_candidates <- c(
  file.path(working_directory, "oxcprd_001b_sql_scripts", "aurum", "analysis"),
  working_directory,
  dirname(working_directory)
)
run_path <- file.path("models", "model_results", "20261127_112834_v3_1_aft")
estimates_paths <- file.path(analysis_candidates, run_path, "estimates.csv")
source_index <- which(file.exists(estimates_paths))[1L]
if (is.na(source_index)) {
  stop("Cannot find estimates.csv. Run from sql_scripts, analysis, or writeup.")
}
output_directory <- file.path(analysis_candidates[source_index], "writeup")

comparison_labels <- c(B1_vs_A = "Broad ARD vs Non-ARD", B2_vs_A = "Narrow ARD vs Non-ARD")
exposure_terms <- c(B1_vs_A = "exposureB1", B2_vs_A = "exposureB2")
term_labels <- c(
  exposure = "Exposure group vs Non-ARD",
  age_c = "Age (per year)",
  sexFemale = "Female",
  ethnicityAsian = "Ethnicity: Asian",
  ethnicityBlack = "Ethnicity: Black",
  ethnicityMixed = "Ethnicity: Mixed",
  ethnicityOther = "Ethnicity: Other",
  ethnicityUnknown = "Ethnicity: Unknown",
  imd2 = "IMD quintile 2",
  imd3 = "IMD quintile 3",
  imd4 = "IMD quintile 4",
  imd5 = "IMD quintile 5",
  "smokingcurrent-smoker" = "Current smoker",
  "smokingex-smoker" = "Former smoker",
  tbi = "Traumatic brain injury",
  consult_days = "Consultation days",
  gp_months = "Months of GP registration",
  bmi = "BMI",
  type2_diabetes = "Type 2 diabetes",
  ihd = "Ischaemic heart disease",
  rec_sitehes = "HES-recorded dementia incidence"
)

estimates <- read.csv(estimates_paths[source_index], stringsAsFactors = FALSE)
estimates <- subset(
  estimates,
  distribution == "weibull" & comparison %in% names(comparison_labels)
)
plotted_estimates <- subset(estimates, !grepl("index_year", term, fixed = TRUE))
intervals <- plotted_estimates[c("conf_low", "estimate", "conf_high")]

# Align the comparison-specific exposure estimates on the same row.
models <- split(
  plotted_estimates,
  factor(plotted_estimates$comparison, levels = names(comparison_labels))
)
models <- lapply(names(models), function(comparison) {
  model <- models[[comparison]]
  is_exposure <- model$term == exposure_terms[[comparison]]
  model$term[is_exposure] <- "exposure"
  model
})
terms <- c("exposure", setdiff(models[[1L]]$term, "exposure"))
labels <- unname(term_labels[terms])
labels[is.na(labels)] <- terms[is.na(labels)]
models <- lapply(models, function(model) model[match(terms, model$term), ])

# Use identical log-scale limits and tick marks for both comparisons.
axis_limits <- range(c(0.38, 2, intervals$conf_low, intervals$conf_high))
axis_breaks <- sort(unique(c(0.4, 0.5, 0.75, 1, 1.5, 2, axisTicks(log10(axis_limits), log = TRUE))))
axis_breaks <- axis_breaks[axis_breaks >= axis_limits[1L] & axis_breaks <= axis_limits[2L]]

draw_forest_plot <- function() {
  positions <- rev(seq_along(terms))
  output_path <- file.path(output_directory, "forest_plot_weibull.png")

  png(output_path, width = 9.5, height = 8, units = "in", res = 300)
  on.exit(dev.off())
  layout(matrix(1:2, nrow = 1), widths = c(1.37, 1))
  par(oma = c(2.5, 0, 4.9, 0), mgp = c(2, 0.55, 0), tcl = -0.2)

  for (panel in seq_along(models)) {
    model <- models[[panel]]
    colour <- ifelse(terms == "exposure", "#176778", "#283B50")

    par(mar = c(2, if (panel == 1L) 12 else 0.8, 2, 1.2))
    plot.new()
    plot.window(
      xlim = axis_limits, ylim = c(0.5, length(terms) + 0.5),
      log = "x", yaxs = "i"
    )
    rect(axis_limits[1L] / 2, positions - 0.5, axis_limits[2L] * 2, positions + 0.5,
      col = rep(c("#F1F5F7", "white"), length.out = length(terms)), border = NA
    )
    abline(v = 1, col = "#667482", lty = 2)
    segments(model$conf_low, positions, model$conf_high, positions, col = colour, lwd = 1.5)
    points(model$estimate, positions, pch = 16, col = colour, cex = 0.84)
    axis(1, at = axis_breaks, labels = as.character(axis_breaks), cex.axis = 0.86)
    if (panel == 1L) {
      axis(2, at = positions, labels = labels, las = 1, tick = FALSE, cex.axis = 0.88)
    }
    title(main = comparison_labels[[panel]], cex.main = 1, line = 0.55)
  }

  mtext("Weibull accelerated failure time models",
    side = 3, outer = TRUE, line = 2.7,
    at = 0.04, adj = 0, font = 2, cex = 1.5
  )
  mtext("Fully adjusted models for death",
    side = 3, outer = TRUE, line = 1.25, at = 0.04, adj = 0
  )
  mtext("Time ratio (95% CI, log scale)", side = 1, outer = TRUE, line = 1)
  invisible(output_path)
}

draw_forest_plot()

# Export all Weibull terms, including index years.
export_labels <- unname(term_labels[estimates$term])
export_labels[estimates$term %in% exposure_terms] <- term_labels[["exposure"]]
index_year <- grepl("^index_year[0-9]{4}$", estimates$term)
export_labels[index_year] <- sub("^index_year", "Index year ", estimates$term[index_year])
export_labels[is.na(export_labels)] <- estimates$term[is.na(export_labels)]

csv_estimates <- data.frame(
  comparison = unname(comparison_labels[estimates$comparison]),
  term = estimates$term,
  label = export_labels,
  estimate = estimates$estimate,
  conf_low = estimates$conf_low,
  conf_high = estimates$conf_high,
  std_error = estimates$std_error,
  p_value = estimates$p_value
)
write.csv(
  csv_estimates,
  file.path(output_directory, "forest_plot_weibull.csv"),
  row.names = FALSE
)
