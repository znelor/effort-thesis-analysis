## Refactored from analysis/14_familiarisation_modality.R
## v5 item 1: familiarisation, subjective vs objective, modality differences controlling for calibrated capacity
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); suppressPackageStartupMessages({library(emmeans)})
emm_options(lmer.df = "satterthwaite", lmerTest.limit = 5000, pbkrtest.limit = 5000)

sink(file.path(out, "14_familiarisation_modality.txt"), split = TRUE)
tr <- prepare_trials()
cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
tt <- tap_trial_timing()
fa <- tr[trial_kind == "familiarization"][, target := raw_effort]
fa <- merge(fa, tt[trial_kind == "familiarization", .(upload_id, trial_index, modality = "tap", n_ev, t_first, t_last)],
            by = c("upload_id", "trial_index", "modality"), all.x = TRUE)
fa <- merge(fa, cal, by = "upload_id")
stopifnot(nrow(fa) == 2170, fa[modality == "tap", all(!is.na(n_ev))])
## objective measures
fa[, time := ifelse(modality == "grip", exec_ms / 1000, t_last)]                       # time to criterion (s); successful trials only used
fa[, tap_rate := ifelse(modality == "tap" & n_ev >= 2, (n_ev - 1) / (t_last - t_first), NA_real_)]   # taps/s between first and last tap
fa[, cal_rate := tap_response_vigor_taps / 10]                                          # calibrated max taps/s (best 10-s count)
## realised intensity (% of calibrated capacity): grip = held force / capacity; tap = executed tap rate / calibrated rate
fa[, realised := ifelse(modality == "grip", 100 * hold_mean_ratio * target / 100 * 100 / 100, 100 * tap_rate / cal_rate)]
fa[modality == "grip", realised := hold_mean_ratio * target]
fa[, rating := subjective_effort_rating]
fa[, `:=`(sub_disp = rating - target, sub_real = rating - realised)]
fa[, z_gcap := as.numeric(scale(log(sustained_grip_force_units)))][, z_tcap := as.numeric(scale(log(tap_response_vigor_taps)))]
fa <- as.data.table(as.data.frame(fa)); fa[, mod := factor(modality, c("tap", "grip"))][, tf := factor(target)][, rep_c := ceiling(trial_index / 7) - 3]
## the capacity of the task actually performed (z log), and the other task's capacity
fa[, z_own := ifelse(modality == "grip", z_gcap, z_tcap)]
fa <- fa[, .(upload_id, id = factor(upload_id), modality, mod, tf, target, trial_index, success, rating, time, tap_rate, realised, sub_disp, sub_real, hold_mean_ratio, z_gcap, z_tcap, z_own, rep_c, period, exec_ms)]
cat("Familiarisation trials:", nrow(fa), "\n")
cat("\nTap rate (taps/s, successful trials) and realised intensity by target (participant means):\n")
pm <- fa[success == TRUE, .(rate = mean(tap_rate, na.rm = TRUE), real = mean(realised, na.rm = TRUE), time = mean(time, na.rm = TRUE)), by = .(id, mod, target)]
print(dcast(pm[, .(v = sprintf("%.1f", mean(real))), by = .(mod, target)], target ~ mod, value.var = "v"))
print(pm[mod == "tap", .(rate = round(mean(rate), 2), sd = round(sd(rate), 2)), keyby = target])
cat("Calibrated tap rate (taps/s): mean", round(mean(cal$tap_response_vigor_taps / 10), 2), "SD", round(sd(cal$tap_response_vigor_taps / 10), 2), "\n")
cat("Realised intensity overall (participant means): \n"); print(pm[, .(m = mean(real)), by = .(id, mod)][, .(mean = round(mean(m), 1), sd = round(sd(m), 1)), by = mod])
fwrite(fa[, .(upload_id, mod, target, trial_index, success, rating, time, tap_rate, realised, sub_disp, sub_real, hold_mean_ratio)], file.path(out, "fam_trials_v5.csv"))

ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
holm_by_level <- function(m, name, d) {
  em <- emmeans(m, ~ mod | tf, data = as.data.frame(d)); ct <- contrast(em, list(grip_minus_tap = c(-1, 1)), by = "tf")
  ct <- as.data.table(data.frame(unclass(summary(ct, infer = TRUE, adjust = "none")))); ct[, p_holm := p.adjust(p.value, "holm")]
  ct[, outcome := name]; ct }
res <- list()
## (1) ratings
m_r <- lmer(rating ~ mod * tf + mod * (z_gcap + z_tcap) + rep_c + period + (1 + mod | id), fa, control = ctrl)
cat("\n=== Rating LMM: mod*target(factor) + mod*(zlog grip cap + zlog tap cap) + rep + block + (1+mod|id); singular:", isSingular(m_r), "\n")
print(anova(m_r))
s <- summary(m_r)$coefficients; print(round(s[grepl("cap", rownames(s)), ], 4))
res$rating <- holm_by_level(m_r, "rating", fa)
## (2) rating - displayed target: per cell vs 0 (Holm over 14), contrasts same as rating
m_d <- lmer(sub_disp ~ mod * tf + mod * (z_gcap + z_tcap) + rep_c + period + (1 + mod | id), fa, control = ctrl)
ed <- as.data.table(data.frame(unclass(summary(emmeans(m_d, ~ mod | tf, data = as.data.frame(fa)), infer = TRUE)))); ed[, p_holm := p.adjust(p.value, "holm")]
cat("\nRating - displayed target, emmeans per task and level (test vs 0, Holm over 14):\n"); print(ed[, .(mod, tf, est = round(emmean, 1), lo = round(lower.CL, 1), hi = round(upper.CL, 1), p_holm = signif(p_holm, 3))])
## (3) time to criterion (successful trials), log scale
m_t <- lmer(log(time) ~ mod * tf + mod * (z_gcap + z_tcap) + rep_c + period + (1 + mod | id), fa[success == TRUE & !is.na(time)], control = ctrl)
cat("\n=== log time LMM; singular:", isSingular(m_t), "\n"); s <- summary(m_t)$coefficients; print(round(s[grepl("cap", rownames(s)), ], 4))
res$time <- holm_by_level(m_t, "log time", fa[success == TRUE & !is.na(time)])
## (4) realised intensity
m_i <- lmer(realised ~ mod * tf + mod * (z_gcap + z_tcap) + rep_c + period + (1 + mod | id), fa[success == TRUE & !is.na(realised)], control = ctrl)
cat("\n=== realised intensity LMM; singular:", isSingular(m_i), "\n"); s <- summary(m_i)$coefficients; print(round(s[grepl("cap", rownames(s)), ], 4))
res$real <- holm_by_level(m_i, "realised intensity", fa[success == TRUE & !is.na(realised)])
## (5) rating - realised intensity
m_s <- lmer(sub_real ~ mod * tf + mod * (z_gcap + z_tcap) + rep_c + period + (1 + mod | id), fa[success == TRUE & !is.na(sub_real)], control = ctrl)
cat("\n=== rating - realised LMM; singular:", isSingular(m_s), "\n"); s <- summary(m_s)$coefficients; print(round(s[grepl("cap", rownames(s)), ], 4))
es <- as.data.table(data.frame(unclass(summary(emmeans(m_s, ~ mod | tf, data = as.data.frame(fa[success == TRUE & !is.na(sub_real)])), infer = TRUE)))); es[, p_holm := p.adjust(p.value, "holm")]
cat("Rating - realised intensity, emmeans per cell (vs 0, Holm over 14):\n"); print(es[, .(mod, tf, est = round(emmean, 1), lo = round(lower.CL, 1), hi = round(upper.CL, 1), p_holm = signif(p_holm, 3))])
res$subreal <- holm_by_level(m_s, "rating - realised", fa[success == TRUE & !is.na(sub_real)])
## (6) success: binomial GLMM, target continuous (cells at 100% preclude a factor model)
fa[, tgt10 := (target - 50) / 10]
m_su <- glmer(success ~ mod * tgt10 + mod * (z_gcap + z_tcap) + (1 | id), fa, binomial, control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5)))
cat("\n=== success GLMM (target continuous); singular:", isSingular(m_su), "\n"); print(round(summary(m_su)$coefficients, 4))
ctsu <- as.data.table(data.frame(unclass(summary(contrast(emmeans(m_su, ~ mod | tgt10, data = as.data.frame(fa), at = list(tgt10 = (seq(20, 80, 10) - 50) / 10)), list(grip_minus_tap = c(-1, 1)), by = "tgt10"), infer = TRUE, adjust = "none"))))
setnames(ctsu, c("asymp.LCL", "asymp.UCL", "z.ratio"), c("lower.CL", "upper.CL", "t.ratio")); ctsu[, df := Inf]; ctsu[, p_holm := p.adjust(p.value, "holm")]; ctsu[, tf := factor(tgt10 * 10 + 50)]; ctsu[, outcome := "success (log-odds)"]
res$success <- ctsu[, names(res$rating), with = FALSE]
allc <- rbindlist(res, use.names = TRUE)
cat("\n=== Grip - tap contrasts per target level (Holm within outcome, 7 levels) ===\n")
print(allc[, .(outcome, target = tf, est = round(estimate, 3), lo = round(lower.CL, 3), hi = round(upper.CL, 3), p = signif(p.value, 3), p_holm = signif(p_holm, 3))])
fwrite(allc, file.path(out, "fam_contrasts_holm.csv"))
## participant-level summaries for text
pp <- fa[, .(rating = mean(rating), sd_ = mean(sub_disp)), by = .(id, mod)]
sr <- fa[success == TRUE, .(sub_real = mean(sub_real, na.rm = TRUE), real = mean(realised, na.rm = TRUE)), by = .(id, mod)]
cat("\nParticipant means of rating - realised intensity:\n"); print(sr[, .(mean = round(mean(sub_real), 1), sd = round(sd(sub_real), 1)), by = mod])
srw <- dcast(sr, id ~ mod, value.var = "sub_real"); t1 <- t.test(srw$grip, srw$tap, paired = TRUE)
cat(sprintf("Paired grip - tap (rating - realised): %.1f [%.1f, %.1f], p = %.3g\n", t1$estimate, t1$conf.int[1], t1$conf.int[2], t1$p.value))
## correlation of realised intensity and rating within person (does rating track execution beyond target?)
m_x <- lmer(rating ~ mod * tf + mod:scale(realised) + (1 + mod | id), fa[success == TRUE & !is.na(realised)], control = ctrl)
cat("\nWithin-level association rating ~ realised intensity (z, by task), controlling target:\n"); s <- summary(m_x)$coefficients; print(round(s[grepl("realised", rownames(s)), ], 4))
saveRDS(list(m_r = m_r, m_t = m_t, m_i = m_i, m_s = m_s, m_su = m_su, ed = ed, es = es, allc = allc), file.path(out, "fam_models.rds"))
sink()
