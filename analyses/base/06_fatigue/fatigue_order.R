## Reported fatigue by task and task order: baseline fatigue, LMMs of fatigue ~ task x order, within-block rise (thesis Section 3.7)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(lmerTest); library(data.table); library(emmeans)})
sink(file.path(out, "fatigue_order.txt"), split = TRUE)
rs <- load_table("run_summary"); q <- load_table("questionnaire")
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
sink()
