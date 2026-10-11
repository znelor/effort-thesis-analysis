## Refactored from analysis/04_fatigue_execution.R
# Fatigue by task order, execution (grip force vs target, tapping), choice times, change of mind, familiarisation
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(lmerTest); library(data.table); library(emmeans)})


sink(file.path(out, "04_results.txt"), split = TRUE)
tr <- prepare_trials(); core <- core_trials()
rs <- load_table("run_summary"); q <- load_table("questionnaire")
cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
base_fat <- q[section == "baseline" & item == "state_fatigue", .(upload_id, base_fatigue = as.numeric(value))]

## ---------------- Fatigue ----------------
f <- load_table("fatigue")
f <- merge(f, rs[, .(upload_id, task_order)], by = "upload_id"); f <- merge(f, base_fat, by = "upload_id")
setorder(f, upload_id, minutes_from_run_start)
f[, prompt_all := seq_len(.N), by = upload_id]                  # 1..22
f[, prompt_block := seq_len(.N), by = .(upload_id, modality)]   # 1..11
f[, G := as.numeric(modality == "grip")]
f[, period := factor(ifelse((modality == "grip") == (task_order == "grip_first"), "first", "second"), c("first","second"))]
f[, phase := ifelse(grepl("Familiarization", top_level_phase), "familiarisation", "choice")]
f[, id := factor(upload_id)]; f[, task_order := factor(task_order, c("tap_first","grip_first"))]
f[, modality := factor(modality, c("tap","grip"))]
fwrite(f, file.path(out, "fatigue_prepared.csv"))
cat("\n=== FATIGUE ===\nBaseline questionnaire fatigue by order:\n")
print(f[prompt_all == 1, .(n = .N, base_mean = mean(base_fatigue), base_sd = sd(base_fatigue)), by = task_order])
print(t.test(base_fatigue ~ task_order, data = f[prompt_all == 1]))
pm <- f[, .(fatigue = mean(fatigue)), by = .(id, task_order, modality)]
pw <- dcast(pm, id + task_order ~ modality, value.var = "fatigue"); pw[, diff := grip - tap]
cat("\nParticipant mean fatigue per task, grip - tap, by order (paired t within group):\n")
print(pw[, .(n = .N, grip = mean(grip), tap = mean(tap), diff = mean(diff), lo = t.test(diff)$conf.int[1], hi = t.test(diff)$conf.int[2], p = t.test(diff)$p.value), by = task_order])
cat("\nWelch t-test of grip-tap difference between orders (equivalent to period/carryover contrast):\n")
print(t.test(diff ~ task_order, data = pw))
# LMM: modality x order, adjusting within-block prompt position
fm1 <- lmer(fatigue ~ modality * task_order + scale(prompt_block, scale = FALSE) + (1 + G | id), f)
cat("\nLMM fatigue ~ modality*order + prompt_in_block + (1+G|id):\n"); print(summary(fm1)$coefficients, digits = 3)
print(emmeans(fm1, pairwise ~ modality | task_order, lmer.df = "satterthwaite")$contrasts)
fm2 <- lmer(fatigue ~ modality * task_order + scale(prompt_block, scale = FALSE) + scale(base_fatigue, scale = FALSE) + (1 + G | id), f)
cat("\n+ baseline questionnaire fatigue:\n"); print(summary(fm2)$coefficients, digits = 3)
print(emmeans(fm2, pairwise ~ modality | task_order, lmer.df = "satterthwaite")$contrasts)
fm2b <- lmer(fatigue ~ modality * task_order + scale(prompt_block, scale = FALSE) + modality * scale(base_fatigue, scale = FALSE) + (1 + G | id), f)
cat("\n+ baseline fatigue x modality (proper adjustment of the within-person contrast):\n"); print(summary(fm2b)$coefficients, digits = 3)
# trajectory within block, split familiarisation vs choice phase
fm3 <- lmer(fatigue ~ modality * period * scale(prompt_block, scale = FALSE) + (1 + G + prompt_block | id), f,
            control = lmerControl(optimizer = "bobyqa"))
cat("\nLMM fatigue ~ modality*period*prompt_in_block:\n"); print(summary(fm3)$coefficients, digits = 3)
# recovery at modality switch: last prompt of block 1 vs first prompt of block 2
sw <- f[prompt_all %in% c(11, 12), .(id, task_order, prompt_all, fatigue)]
sw <- dcast(sw, id + task_order ~ prompt_all, value.var = "fatigue"); setnames(sw, c("11","12"), c("last_b1","first_b2"))
sw[, change := first_b2 - last_b1]
cat("\nChange at modality switch (first prompt block 2 - last prompt block 1), by order:\n")
print(sw[, .(n = .N, mean = mean(change), lo = t.test(change)$conf.int[1], hi = t.test(change)$conf.int[2], p = t.test(change)$p.value), by = task_order])
# first-to-last within block change
fl <- f[, .(change = fatigue[prompt_block == 11] - fatigue[prompt_block == 1]), by = .(id, task_order, modality, period)]
cat("\nWithin-block rise (prompt 11 - prompt 1):\n"); print(fl[, .(n = .N, mean = mean(change), sd = sd(change)), by = .(task_order, modality)])

## lagged fatigue -> choice (exploratory, replicating draft logic)
core2 <- copy(core); setorder(core2, upload_id, overall_ordinal)
ff <- f[, .(upload_id, t_f = as.POSIXct(recorded_at, format = "%Y-%m-%dT%H:%M:%OS"), fatigue)]
core2[, t_c := as.POSIXct(started_at, format = "%Y-%m-%dT%H:%M:%OS")]
setkey(ff, upload_id, t_f); core2[, t_f := t_c]
core2 <- ff[core2, on = .(upload_id, t_f), roll = TRUE]
core2[, fat_wc := (fatigue - mean(fatigue, na.rm = TRUE)) / 10, by = .(upload_id, modality)]
core2[, fat_pm := mean(fatigue, na.rm = TRUE) / 10, by = .(upload_id, modality)]
mfat <- glmer(y ~ R + E + G + R:G + E:G + fat_wc + prog + (1 + R + E | id) + (0 + G | id) + (0 + fat_wc | id), core2, binomial,
              control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5)))
b <- fixef(mfat)["fat_wc"]; se <- sqrt(vcov(mfat)["fat_wc","fat_wc"])
cat(sprintf("\nChoice ~ within-person fatigue (per 10 pts, most recent prior report): OR %.3f [%.3f, %.3f], p = %.4g (n missing fatigue = %d)\n",
            exp(b), exp(b - 1.96*se), exp(b + 1.96*se), 2*pnorm(-abs(b/se)), sum(is.na(core2$fatigue))))

## ---------------- Execution ----------------
cat("\n=== EXECUTION ===\n")
g <- tr[modality == "grip" & !is.na(hold_mean_ratio)]
g[, target := effort_pct_sel <- raw_effort]
cat("Grip: mean force during holding / target, by target level (participant means, then averaged):\n")
gm <- g[, .(ratio = mean(hold_mean_ratio), above_frac = mean(frac_samples_above), exec_s = mean(exec_ms)/1000, succ = mean(success)), by = .(id, target)]
print(gm[, .(n = .N, ratio = mean(ratio), ratio_sd = sd(ratio), lo = mean(ratio) - qt(.975, .N-1)*sd(ratio)/sqrt(.N), hi = mean(ratio) + qt(.975, .N-1)*sd(ratio)/sqrt(.N), exec_s = mean(exec_s), succ = mean(succ)), keyby = target], digits = 3)
g[, tgt10 := (target - 50) / 10]
gx <- lmer(log(hold_mean_ratio) ~ tgt10 + trial_kind + (1 + tgt10 | id), g)
cat("\nLMM log(force/target) ~ target(per 10 pp, centred 50%) + trial kind + (1+target|id):\n"); print(summary(gx)$coefficients, digits = 3)
cat(sprintf("Implied overshoot at 10%%: %.1f%%, at 50%%: %.1f%%, at 80%%: %.1f%%\n",
            100*(exp(fixef(gx)[1] - 4*fixef(gx)[2]) - 1), 100*(exp(fixef(gx)[1]) - 1), 100*(exp(fixef(gx)[1] + 3*fixef(gx)[2]) - 1)))
gx2 <- lmer(log(hold_mean_ratio) ~ tgt10 + I(tgt10^2) + trial_kind + (1 + tgt10 | id), g)
cat("Quadratic term:\n"); print(summary(gx2)$coefficients["I(tgt10^2)", ], digits = 3)
fwrite(gm, file.path(out, "grip_force_by_target.csv"))
# Tapping
tp <- tr[modality == "tap"]
tp <- merge(tp, cal[, .(upload_id, tap_ref = tap_response_vigor_taps)], by = "upload_id")
tp[, target := raw_effort]
tp[, rate_rel := (tap_count / duration_s) / (tap_ref / 10)]   # trial tap rate relative to calibrated max rate
cat("\nTapping: success, duration, tap rate relative to calibration rate, by target (participant means):\n")
tm <- tp[, .(succ = mean(success), dur = mean(duration_s), rate_rel = mean(rate_rel, na.rm = TRUE), surplus = mean(tap_event_count - tap_required_count, na.rm = TRUE)), by = .(id, target)]
print(tm[, lapply(.SD, mean), keyby = target, .SDcols = c("succ","dur","rate_rel","surplus")], digits = 3)
fwrite(tm, file.path(out, "tap_execution_by_target.csv"))

gd <- tr[modality == "grip", .(dur = mean(duration_s)), by = .(id, target = raw_effort)]
cat("\nGrip trial duration by target (participant means):\n"); print(gd[, .(dur = mean(dur)), keyby = target], digits = 3)
cat("\nSuccess by modality and trial kind (pooled):\n"); print(tr[, .(succ = mean(success), n = .N), by = .(modality, trial_kind)], digits = 4)

## ---------------- Choice times & change of mind ----------------
cat("\n=== CHOICE TIME (core trials) ===\n")
ct <- copy(core)
cat("decision_rt_s summary:\n"); print(summary(ct$decision_rt_s))
ct[, trim := decision_rt_s > 0.2 & decision_rt_s < 30]; cat("trimmed (<0.2 s or >30 s):", sum(!ct$trim), "\n")
ct[, pm := mean(y), by = .(id, modality)]
rtm <- lmer(log(decision_rt_s) ~ G * (R + E) + prog + period + (1 + G | id), ct[trim == TRUE])
cat("LMM log RT ~ G*(R+E) + prog + period:\n"); print(summary(rtm)$coefficients, digits = 3)
cat(sprintf("Grip vs tap RT ratio at mean offer: see G (+ interactions); median RT grip %.2f s, tap %.2f s\n",
            median(ct[G == 1, decision_rt_s]), median(ct[G == 0, decision_rt_s])))
cm <- glmer(first_choice_changed ~ G + prog + (1 | id), ct, binomial)
cat("\nChange of mind (first selection revised): rate grip", round(mean(ct[G==1, first_choice_changed]), 4),
    "tap", round(mean(ct[G==0, first_choice_changed]), 4), "\n"); print(summary(cm)$coefficients, digits = 3)

## ---------------- Familiarisation ratings ----------------
cat("\n=== FAMILIARISATION RATINGS ===\n")
fa <- tr[trial_kind == "familiarization"]
fa[, target := raw_effort]; fa[, tgt10 := (target - 50)/10]
fa[, rep := ceiling(trial_index / 7)]   # repetition cycle 1..5
fa[, rep_c := rep - 3]
fam1 <- lmer(subjective_effort_rating ~ G * tgt10 + G * rep_c + period + (1 + G * tgt10 | id), fa,
             control = lmerControl(optimizer = "bobyqa"))
print(summary(fam1)$coefficients, digits = 3)
fa[, sub_minus_obj := subjective_effort_rating - target]
cat("\nRating minus target % (participant means by modality):\n")
print(fa[, .(d = mean(sub_minus_obj)), by = .(id, modality)][, .(mean = mean(d), sd = sd(d)), by = modality])
sink()
