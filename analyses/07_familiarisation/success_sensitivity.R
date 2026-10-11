## Refactored from analysis/14c_success_sensitivity.R
## Sensitivity: familiarisation success GLMM without capacity covariates; failures per participant
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); sink(file.path(out, "14c_success_sensitivity.txt"), split = TRUE)
fa <- fread(file.path(out, "fam_trials_v5.csv")); fa[, mod := factor(mod, c("tap", "grip"))][, tgt10 := (target - 50) / 10][, id := factor(upload_id)]
m0 <- glmer(success ~ mod * tgt10 + (1 | id), fa, binomial, control = glmerControl(optimizer = "bobyqa"))
print(round(summary(m0)$coefficients, 4)); cat("singular:", isSingular(m0), "\n")
cat("Failures per participant (only participants with failures):\n"); print(fa[success == FALSE, .N, by = .(upload_id, mod)][order(mod, -N)])

cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
fl <- fa[mod == "tap", .(fails = sum(!success)), by = upload_id]; fl <- merge(fl, cal[, .(upload_id, taps = tap_response_vigor_taps)], by = "upload_id")
cat("Tap capacity of participants with tap failures vs without:\n"); print(fl[, .(n = .N, taps = mean(taps)), by = .(any_fail = fails > 0)])
print(wilcox.test(taps ~ (fails > 0), fl, exact = FALSE))
sink()
