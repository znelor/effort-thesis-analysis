## Analysis cohort, data quality, and the core choice data set (replaces analysis/00_prepare.R and 01_extract_raw.py,
## whose logic now lives in effortlib: load_cohort(), raw_trial_features(), prepare_trials(), core_trials()).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
sink(file.path(out, "cohort_and_core.txt"), split = TRUE)
co <- load_cohort()
cat("Uploaded runs:", nrow(co), "| analysis cohort:", sum(co$include_in_main_trial_analysis & !co$pilot),
    "| pilot runs excluded:", paste(co[pilot == TRUE, upload_id], collapse = ", "), "\n")
cat("Inclusion criterion:", attr(co, "criterion"), "\n\nExcluded runs by reason:\n")
print(co[include_in_main_trial_analysis == FALSE | pilot, .N, by = .(exclusion_reason, pilot)])
fwrite(co[, .(upload_id, include_in_main_trial_analysis, pilot, cohort, verified_trial_status, exclusion_reason)], file.path(out, "cohort_flags.csv"))

tr <- prepare_trials(); d <- core_trials(tr)
cat("\nTrials:", nrow(tr), "| participants:", uniqueN(tr$id), "| core choices:", nrow(d), "\n")
print(tr[, .N, by = .(modality, trial_kind)][order(modality, trial_kind)])
print(d[, .(hard = sum(y), n = .N, p_hard = round(mean(y), 3)), by = modality])

rs <- load_run_summary(); b <- load_baseline()
cat("\nTask order:\n"); print(rs[, .N, by = task_order])
cat("Session duration (min): mean", round(mean(rs$duration_min), 1), "SD", round(sd(rs$duration_min), 1), "\n")
age <- as.numeric(b$age)
cat("Age: mean", round(mean(age, na.rm = TRUE), 2), "SD", round(sd(age, na.rm = TRUE), 2), "range", paste(range(age, na.rm = TRUE), collapse = "-"), "\n")
for (v in intersect(c("sex", "handedness"), names(b))) { cat(v, ":\n"); print(table(b[[v]], useNA = "ifany")) }
sink()
