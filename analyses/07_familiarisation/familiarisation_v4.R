## Refactored from analysis/12_familiarisation.R
## Familiarisation (35 trials per task): success, execution, effort ratings, per-person slopes
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(data.table); library(lme4); library(lmerTest)})

sink(file.path(out, "12_familiarisation.txt"), split = TRUE)
tr <- prepare_trials()
fa <- tr[trial_kind == "familiarization"]; fa[, target := raw_effort]
cat("Trials:", nrow(fa), "per task:\n"); print(fa[, .N, by = modality])
cat("\nTargets present:\n"); print(fa[, .N, by = .(modality, target)][order(modality, target)])
cat("\nSuccess overall by task:\n"); print(fa[, .(succ = mean(success), n_fail = sum(!success)), by = modality])
cat("\nSuccess by target (pooled trials):\n"); print(dcast(fa[, .(s = round(100 * mean(success), 1)), by = .(modality, target)], target ~ modality, value.var = "s"))
cat("\nParticipants with >=1 failure:\n"); print(fa[, .(f = any(!success)), by = .(id, modality)][, .(n_with_fail = sum(f)), by = modality])
## execution
fa[, exec_s := exec_ms / 1000]
cat("\nGrip hold_mean_ratio by target (participant means):\n")
gp <- fa[modality == "grip" & success == TRUE, .(r = mean(hold_mean_ratio, na.rm = TRUE)), by = .(id, target)]
print(gp[, .(mean = round(mean(r), 3), sd = round(sd(r), 3)), by = target][order(target)])
cat("\nTime to criterion (s) by task & target, successful trials, participant means:\n")
ep <- fa[success == TRUE, .(s = mean(exec_s, na.rm = TRUE)), by = .(id, modality, target)]
print(dcast(ep[, .(m = round(mean(s), 2)), by = .(modality, target)], target ~ modality, value.var = "m"))
## ratings
r <- fa[!is.na(subjective_effort_rating)]
cat("\nRatings n:", nrow(r), "\n")
cat("Trial-level mean by task:\n"); print(r[, .(mean = round(mean(subjective_effort_rating), 2), sd = round(sd(subjective_effort_rating), 2)), by = modality])
pm <- r[, .(m = mean(subjective_effort_rating)), by = .(id, modality)]
cat("Participant-mean ratings by task:\n"); print(pm[, .(mean = round(mean(m), 2), sd = round(sd(m), 2)), by = modality])
pw <- dcast(pm, id ~ modality, value.var = "m")
tt <- t.test(pw$grip, pw$tap, paired = TRUE)
cat(sprintf("Paired grip - tap: %.2f [%.2f, %.2f], t(%d) = %.2f, p = %.4f; grip higher in %d/31\n", tt$estimate, tt$conf.int[1], tt$conf.int[2], tt$parameter, tt$statistic, tt$p.value, sum(pw$grip > pw$tap)))
cat("\nMean rating by target & task (participant means):\n")
rt <- r[, .(m = mean(subjective_effort_rating)), by = .(id, modality, target)]
print(dcast(rt[, .(m = round(mean(m), 1)), by = .(modality, target)], target ~ modality, value.var = "m"))
r[, dev := subjective_effort_rating - target]
cat("\nRating minus target (participant means):\n")
dv <- r[, .(d = mean(dev), ad = mean(abs(dev))), by = .(id, modality)]
print(dv[, .(mean_dev = round(mean(d), 2), sd_dev = round(sd(d), 2), mean_absdev = round(mean(ad), 2)), by = modality])
for (m in c("grip", "tap")) { t1 <- t.test(dv[modality == m, d]); cat(sprintf("%s: rating-target %.2f [%.2f, %.2f] p = %.4f\n", m, t1$estimate, t1$conf.int[1], t1$conf.int[2], t1$p.value)) }
dvw <- dcast(dv, id ~ modality, value.var = "d"); t2 <- t.test(dvw$grip, dvw$tap, paired = TRUE)
cat(sprintf("Paired (grip - tap) deviation: %.2f [%.2f, %.2f] p = %.4f\n", t2$estimate, t2$conf.int[1], t2$conf.int[2], t2$p.value))
## per-person slopes (OLS of participant mean rating per target on target, per task) -- same as figW1 B
sl <- rt[, .(slope = coef(lm(m ~ target))[2], icpt = coef(lm(m ~ target))[1], r2 = summary(lm(m ~ target))$r.squared), by = .(id, modality)]
sw <- dcast(sl, id ~ modality, value.var = "slope")
cat("\nPer-person slopes (rating points per pp of target):\n"); print(sl[, .(mean = round(mean(slope), 3), sd = round(sd(slope), 3), median = round(median(slope), 3), min = round(min(slope), 3), max = round(max(slope), 3), n_le0 = sum(slope <= 0), median_r2 = round(median(r2), 3)), by = modality])
w <- wilcox.test(sw$grip, sw$tap, paired = TRUE, exact = FALSE); t3 <- t.test(sw$grip, sw$tap, paired = TRUE)
cat(sprintf("grip > tap slope: %d/31; paired t mean diff %.3f [%.3f, %.3f] p = %.3f; Wilcoxon p = %.3f\n", sum(sw$grip > sw$tap), t3$estimate, t3$conf.int[1], t3$conf.int[2], t3$p.value, w$p.value))
ct <- cor.test(sw$grip, sw$tap, method = "spearman", exact = FALSE); ctp <- cor.test(sw$grip, sw$tap)
cat(sprintf("Across-person correlation of slopes grip vs tap: Spearman rho = %.2f p = %.4f; Pearson r = %.2f [%.2f, %.2f]\n", ct$estimate, ct$p.value, ctp$estimate, ctp$conf.int[1], ctp$conf.int[2]))
## LMM (as in 04_fatigue_execution.R)
r[, tgt10 := (target - 50) / 10][, rep_c := ceiling(trial_index / 7) - 3]
fam1 <- lmer(subjective_effort_rating ~ G * tgt10 + G * rep_c + period + (1 + G * tgt10 | id), r, control = lmerControl(optimizer = "bobyqa"))
cat("\nLMM fam1:\n"); s <- summary(fam1)$coefficients; print(round(s, 4))
ci <- cbind(s[, 1] - qt(.975, s[, 3]) * s[, 2], s[, 1] + qt(.975, s[, 3]) * s[, 2]); print(round(ci, 3))
cat("isSingular:", isSingular(fam1), "\n")
sink()
