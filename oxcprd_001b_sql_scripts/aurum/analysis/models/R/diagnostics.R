# Authored by David Hippisley-Cox
# project: aurum_oxcprd_001b
# analysis plan versions: v2 and v3
# Statistical diagnostic calculations; rendering belongs to plot_results.R.
# Loaded by ../load_models.R. Do not source other implementation files here.

# Input: a fitted Cox model. Return the unchanged survival::cox.zph object
# or its error condition; the calling workflow records the original message.
# No plotting or file writing occurs here.
calculate_cox_ph <- function(fit) {
  tryCatch(survival::cox.zph(fit, terms = TRUE), error = identity)
}

# Combine one model metadata row with the package test table. Preserve
# column order, term labels and row-name removal used by existing CSVs.
cox_ph_table <- function(test, metadata) {
  cbind(metadata,
    term = rownames(test$table),
    as.data.frame(test$table), row.names = NULL
  )
}
