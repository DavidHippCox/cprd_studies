# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2, v3 and v3.1
# Survival and diagnostic figures; numerical estimates are supplied by callers.
# Loaded by ../load_models.R. Do not source other implementation files here.

# Plot and save curves using the common RDS/CSV schema ---------------------
# Descriptive fits store days; compact standardised tables supply years directly.
plot_saved_curve <- function(curve) {
  if (!curve$method %in% c("km", "adjusted_cox", "adjusted_aft")) {
    stop("Supply a mortality KM, Cox or AFT survival curve.")
  }
  time_context <- curve_time_context(metadata = curve$metadata, outcome = curve)
  is_standardised <- curve$method %in% c("adjusted_cox", "adjusted_aft")
  is_net_survival <- is_standardised && curve$outcome != "death"
  curve_colours <- curve$plot_settings$curve_colours
  axis_years <- unique(curve$risk_table$time_years)
  axis_days <- axis_years * 365.25
  maximum_plot_days <- max(curve$maximum_years * 365.25, 1)
  confidence_level <- if (is.null(curve$confidence_level)) 0.95 else curve$confidence_level
  title_prefix <- if (is_standardised) {
    adjustment_description <- if (is.null(curve$adjustment_label)) {
      adjustment_label(curve$adjustment)
    } else {
      curve$adjustment_label
    }
    model_label <- if (curve$method == "adjusted_aft") {
      paste0("AFT ", curve$distribution_label)
    } else {
      "Cox"
    }
    paste0(model_label, " (", tolower(adjustment_description), "):")
  } else {
    "Kaplan-Meier (unadjusted):"
  }
  title <- paste(strwrap(paste(title_prefix, gsub("_", " ", curve$outcome)), 60),
    collapse = "\n"
  )
  subtitle <- paste(curve$comparison, "vs A;", if (is_standardised) {
    "standardised to this model's cohort"
  } else {
    "all eligible patients"
  })
  if (time_context$landmark_days > 0) {
    subtitle <- paste0(subtitle, ";\nalive and followed beyond day ",
      time_context$landmark_days, " (landmark sensitivity)")
  }
  legend_title <- if (curve$confidence_intervals) {
    paste0(format(100 * confidence_level), "% pointwise CIs")
  } else {
    "Exposure"
  }
  ylab <- if (is_net_survival) {
    "Net event-free survival probability"
  } else if (time_context$landmark_days > 0) {
    "Conditional survival probability"
  } else {
    "Survival probability"
  }
  xlab <- time_context$time_axis_label

  if (is_standardised) {
    # Plot the already averaged survival probabilities and pointwise limits.
    survival_estimates <- curve$estimates
    exposure_groups <- unique(as.character(survival_estimates$group))
    x_scale <- ggplot2::scale_x_continuous(
      breaks = axis_years, limits = c(0, maximum_plot_days / 365.25),
      expand = ggplot2::expansion(mult = c(0.05, 0.03))
    )
    plot_data <- data.frame(
      time = survival_estimates$time_years, surv = survival_estimates$estimate,
      strata = factor(survival_estimates$group, levels = exposure_groups),
      lower = survival_estimates$conf_low,
      upper = survival_estimates$conf_high, n.censor = 0
    )

    curve_plot <- survminer::ggsurvplot_df(
      plot_data,
      color = "strata", palette = curve_colours,
      conf.int = curve$confidence_intervals, conf.int.style = "ribbon",
      conf.int.alpha = 0.16, censor = FALSE, xscale = 1,
      xlim = c(0, maximum_plot_days / 365.25), ylim = c(0, 1),
      title = title, xlab = NULL, ylab = ylab,
      legend = "bottom", legend.title = legend_title, legend.labs = exposure_groups,
      ggtheme = ggplot2::theme_classic(base_size = 11)
    )

    curve_plot <- suppressMessages(curve_plot + x_scale) +
      ggplot2::labs(
        subtitle = subtitle,
        caption = if (is_net_survival) "Deaths censored; model cohort" else NULL
      )
    # Counts remain in the observed exposure groups; they are not predicted
    # numbers of survivors in the hypothetical standardised populations.
    risk_table_plot <- ggplot2::ggplot(
      curve$risk_table,
      ggplot2::aes(x = time_years, y = group, label = n_at_risk)
    ) +
      ggplot2::geom_text(size = 3.5) +
      x_scale +
      ggplot2::scale_y_discrete(limits = rev(exposure_groups)) +
      ggplot2::labs(x = xlab, y = NULL, title = "Observed number at risk (model cohort)") +
      ggplot2::theme_classic(base_size = 11) +
      ggplot2::theme(
        plot.title = ggplot2::element_text(size = 10),
        axis.line.y = ggplot2::element_blank(), axis.ticks.y = ggplot2::element_blank()
      )
    curve_plot <- cowplot::plot_grid(curve_plot, risk_table_plot,
      ncol = 1,
      rel_heights = c(4, 1.2), align = "v", axis = "lr"
    )
  } else {
    curve_plot <- ggsurvfit::ggsurvfit(curve$fit, linewidth = 0.9)
    if (curve$confidence_intervals) {
      curve_plot <- curve_plot + ggsurvfit::add_confidence_interval(alpha = 0.16)
    }
    curve_plot <- curve_plot +
      ggsurvfit::add_risktable(
        times = axis_days, risktable_stats = "n.risk",
        stats_label = list(n.risk = "Number at risk")
      ) +
      ggsurvfit::scale_ggsurvfit(
        x_scales = list(
          breaks = axis_days, labels = axis_years, limits = c(0, maximum_plot_days),
          expand = c(0.03, 0)
        ),
        y_scales = list(limits = c(0, 1), labels = ggplot2::waiver())
      ) +
      ggplot2::scale_colour_manual(values = curve_colours, name = legend_title) +
      ggplot2::scale_fill_manual(values = curve_colours, name = legend_title) +
      ggplot2::labs(title = title, subtitle = subtitle, x = xlab, y = ylab) +
      ggplot2::theme(legend.position = "bottom")
  }
  print(curve_plot)
  invisible(curve)
}

ph_p_label <- function(p) {
  if (is.finite(p)) trimws(format.pval(p, digits = 2, eps = 0.001)) else "NA"
}

ph_plot_context <- function(metadata) {
  if (is.null(metadata)) {
    return("Cox proportional-hazards diagnostics")
  }
  label <- if (is.null(metadata$adjustment_label)) {
    adjustment_label(metadata$adjustment)
  } else {
    metadata$adjustment_label
  }
  context <- paste(gsub("_", " ", metadata$outcome),
    gsub("_", " ", metadata$comparison), label, sep = " | ")
  time_context <- curve_time_context(metadata = metadata)
  if (time_context$landmark_days > 0) {
    context <- paste0(context, " | day-", time_context$landmark_days,
      " landmark sensitivity")
  }
  context
}

# Retain transformed spacing; map day labels using the saved event times.
ph_time_scale <- function(one) {
  if (one$transform == "log") {
    return(ggplot2::scale_x_log10())
  }
  if (one$transform == "identity") {
    return(ggplot2::scale_x_continuous())
  }
  ticks <- pretty(range(one$time), n = 5)
  positions <- stats::approx(one$time, one$x, xout = ticks, ties = mean)$y
  keep <- is.finite(positions)
  ggplot2::scale_x_continuous(breaks = positions[keep], labels = ticks[keep])
}

# Both views use the same full-range axes. All finite residuals are retained.
ph_plot_panel <- function(one, fit, term, label, residuals, settings,
                          time_origin = "Days since dementia index") {
  coefficient <- fit$assign[[term]]
  multiple <- length(coefficient) > 1L
  reference <- if (multiple) 1 else unname(stats::coef(fit)[coefficient])
  smooth <- graphics::plot(one, plot = FALSE)
  if (is.null(smooth)) stop("Cannot draw PH smooth for term: ", term)
  lines <- data.frame(
    time = smooth$x, estimate = smooth$y[, 1L],
    upper = smooth$y[, 2L], lower = smooth$y[, 3L]
  )
  points <- data.frame(
    time = if (one$transform == "log") exp(one$x) else one$x,
    residual = one$y[, 1L]
  )
  points <- points[is.finite(points$time) & is.finite(points$residual), , drop = FALSE]
  p <- one$table[1L, "p"]
  flagged <- is.finite(p) && p < settings$ph_alpha
  colour <- settings$ph_colours[[if (flagged) "flagged" else "ok"]]
  status <- if (!is.finite(p)) {
    "PH test unavailable"
  } else if (flagged) {
    "Evidence of non-PH"
  } else {
    "No evidence of non-PH"
  }
  figure <- ggplot2::ggplot() +
    ph_time_scale(one) +
    ggplot2::coord_cartesian(
      xlim = range(points$time, lines$time, finite = TRUE),
      ylim = range(reference, points$residual, smooth$y, finite = TRUE)
    ) +
    ggplot2::labs(
      title = paste(strwrap(label, width = 40), collapse = "\n"),
      subtitle = paste0(status, " | PH p: ", ph_p_label(p)),
      x = switch(one$transform,
        km = paste0(time_origin, "\n(KM-transformed spacing)"),
        identity = time_origin,
        log = paste0(time_origin, " (log scale)"),
        paste0(time_origin, "\n(", one$transform, "-transformed spacing)")
      ),
      y = if (multiple) {
        "Multiplier of fitted term effect"
      } else {
        "Time-varying coefficient (log hazard ratio)"
      }
    ) +
    ggplot2::theme_classic(base_size = 10) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(size = 11, face = "bold"),
      plot.subtitle = ggplot2::element_text(size = 9, colour = colour),
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    )
  if (residuals) {
    figure + ggrastr::rasterise(
      ggplot2::geom_point(
        data = points, ggplot2::aes(x = time, y = residual),
        colour = "#73818C", alpha = 0.6, size = 0.6, stroke = 0
      ),
      dpi = settings$ph_residual_dpi, dev = "ragg"
    )
  } else {
    figure +
      ggplot2::geom_line(
        data = lines, ggplot2::aes(x = time, y = estimate),
        colour = colour, linewidth = 0.8
      ) +
      ggplot2::geom_line(
        data = lines, ggplot2::aes(x = time, y = upper),
        colour = "#90A4AE", linetype = "dotted"
      ) +
      ggplot2::geom_line(
        data = lines, ggplot2::aes(x = time, y = lower),
        colour = "#90A4AE", linetype = "dotted"
      ) +
      ggplot2::geom_hline(yintercept = reference, colour = "gray40", linetype = "dashed")
  }
}

# Labels, screening threshold and raster resolution remain in analysis_config.R.
save_ph_plot <- function(test, path, fit, metadata = NULL, residuals = FALSE,
                         config = model_config()) {
  labels <- config$covariate_labels
  time_context <- curve_time_context(metadata = metadata)
  groups <- levels(fit$model$exposure)
  labels["exposure"] <- paste("Exposure:", groups[2L], "versus", groups[1L])
  terms <- colnames(test$y)
  global <- if ("GLOBAL" %in% rownames(test$table)) {
    paste("Global PH p:", ph_p_label(test$table["GLOBAL", "p"]))
  } else {
    "Global PH test unavailable"
  }
  view <- if (residuals) "Scaled Schoenfeld residuals only" else "Schoenfeld smooth curves only"
  key <- if (residuals) {
    "Grey raster dots: all finite event residuals | no fitted or reference lines"
  } else {
    "Coloured line: smooth | dotted grey: +/-2 SE | dashed grey: constant-effect reference"
  }
  heading <- cowplot::ggdraw() + cowplot::draw_label(
    paste(ph_plot_context(metadata), paste(view, global, sep = " | "), sep = "\n"),
    size = 10, fontface = "bold"
  )
  footer <- cowplot::ggdraw() + cowplot::draw_label(paste(
    key, paste0(
      "Matched axes in both PDFs; full residual range. PH screening threshold: ",
      config$plot_settings$ph_alpha, "."
    ),
    sep = "\n"
  ), size = 8)
  grDevices::pdf(path,
    width = 11, height = 6.3, pointsize = 11,
    onefile = TRUE, compress = TRUE, useDingbats = FALSE
  )
  on.exit(grDevices::dev.off(), add = TRUE)
  for (start in seq.int(1L, length(terms), by = 2L)) {
    indices <- seq.int(start, min(start + 1L, length(terms)))
    panels <- lapply(indices, function(i) {
      term <- terms[i]
      label <- if (term %in% names(labels)) labels[[term]] else gsub("_", " ", term)
      ph_plot_panel(test[i], fit, term, label, residuals, config$plot_settings,
        time_origin = time_context$time_origin)
    })
    if (length(panels) == 1L) panels[[2L]] <- cowplot::ggdraw()
    page <- cowplot::plot_grid(
      heading, cowplot::plot_grid(plotlist = panels, ncol = 2), footer,
      ncol = 1, rel_heights = c(0.13, 1, 0.13)
    )
    print(page)
  }
  invisible(path)
}

# Export the matched pair from a newly fitted or archived model.
save_ph_plots <- function(test, path, fit, metadata = NULL, config = model_config()) {
  if (!grepl("\\.pdf$", path, ignore.case = TRUE)) stop("Supply a .pdf path.")
  paths <- c(
    curves = path,
    residuals = sub("\\.pdf$", "_residuals.pdf", path, ignore.case = TRUE)
  )
  for (view in names(paths)) {
    save_ph_plot(test, paths[[view]],
      fit = fit, metadata = metadata,
      residuals = view == "residuals", config = config
    )
  }
  invisible(paths)
}

