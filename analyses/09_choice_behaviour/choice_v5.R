## Refactored from analysis/16_choice_v5.R
## v5 item 3: choice summaries (P(hard), chosen levels, chosen-unchosen), choice time vs difficulty, change of mind
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); sink(file.path(out, "16_choice_v5.txt"), split = TRUE)
d <- core_trials(); mods <- readRDS(analysis_output("03_exchange_rate", "relval_models.rds"))
d[, mod := factor(modality, c("tap", "grip"))]
d[, ch_eff := ifelse(y == 1, hard_effort_pct, easy_effort_pct)][, ch_rew := ifelse(y == 1, hard_reward_coins, easy_reward_coins)]
d[, d_eff := ifelse(y == 1, 1, -1) * extra_effort_pct][, d_rew := ifelse(y == 1, 1, -1) * extra_reward]
stopifnot(all(d$ch_eff == d$selected_effort_pct), all(d$ch_rew == d$selected_reward_coins))
d[, earned := reward_earned_coins]
## offered means for reference
cat("Offered option means (core): hard effort", round(mean(d$hard_effort_pct), 1), "easy effort", round(mean(d$easy_effort_pct), 1),
    "; hard reward", round(mean(d$hard_reward_coins), 2), "easy reward", round(mean(d$easy_reward_coins), 2), "\n")
pp <- d[, .(p_hard = 100 * mean(y), ch_eff = mean(ch_eff), ch_rew = mean(ch_rew), d_eff = mean(d_eff), d_rew = mean(d_rew), earned = sum(earned),
            rt = median(decision_rt_s[decision_rt_s > .2 & decision_rt_s < 30]), com = 100 * mean(first_choice_changed)), by = .(id, mod)]
vars <- c(p_hard = "P(higher-demand option), %", ch_eff = "Chosen effort level, %", ch_rew = "Chosen reward, coins", d_eff = "Chosen minus unchosen effort, pp",
          d_rew = "Chosen minus unchosen reward, coins", earned = "Coins earned (60 core trials)", rt = "Median choice time, s", com = "Changes of mind, %")
res <- rbindlist(lapply(names(vars), function(v) { w <- dcast(pp, id ~ mod, value.var = v); tt <- t.test(w$grip, w$tap, paired = TRUE)
  wx <- wilcox.test(w$grip, w$tap, paired = TRUE, exact = FALSE)
  data.table(measure = vars[v], tap = mean(w$tap), tap_sd = sd(w$tap), grip = mean(w$grip), grip_sd = sd(w$grip), diff = tt$estimate, lo = tt$conf.int[1], hi = tt$conf.int[2],
             p = tt$p.value, p_wilcox = wx$p.value, n_grip_lower = sum(w$grip < w$tap), n_equal = sum(w$grip == w$tap)) }))
res[, p_holm := p.adjust(p, "holm")]
cat("\nParticipant-level choice summaries, grip vs tapping (paired t; Holm over 8 measures):\n"); print(res, digits = 3)
fwrite(res, file.path(out, "choice_summaries.csv")); fwrite(pp, file.path(out, "choice_pp.csv"))
## chosen effort conditional on offer: mean chosen effort per offered pair type is design-dependent; also by extra effort
cat("\nMean chosen effort by modality and effort difference (participant means):\n")
print(dcast(d[, .(v = mean(ch_eff)), by = .(id, mod, extra_effort_pct)][, .(v = round(mean(v), 1)), by = .(mod, extra_effort_pct)], extra_effort_pct ~ mod, value.var = "v"))
## difficulty: |p_hat - .5| from RV1 conditional predictions
m1 <- mods[["RV1_hist_RE"]]; d[, phat := fitted(m1)]
stopifnot(nrow(d) == length(fitted(m1)))
d[, diffic := abs(phat - .5)]   # 0 = hardest decision
d[, conflict := 1 - 2 * diffic] # 1 = maximal conflict
ct <- d[decision_rt_s > .2 & decision_rt_s < 30]
ct[, conf_c := conflict - mean(conflict)]
rt2 <- lmer(log(decision_rt_s) ~ G * conf_c + G * y + prog + period + (1 + G + conf_c | id), ct, control = lmerControl(optimizer = "bobyqa"))
cat("\nLMM log choice time ~ G*conflict + G*chose_hard + progression + block; singular:", isSingular(rt2), "\n"); print(round(summary(rt2)$coefficients, 4))
cat(sprintf("Choice time ratio, maximal vs minimal conflict (tapping): %.2f\n", exp(fixef(rt2)["conf_c"])))
cat("Mean conflict by modality:", round(ct[, mean(conflict), by = mod]$V1, 3), "\n")
## the earlier model (v4 4.8) refit with conflict to see whether the grip slowing persists
rt3 <- lmer(log(decision_rt_s) ~ G * (R + E) + conf_c + prog + period + (1 + G | id), ct)
cat("\nv4 choice-time model + conflict: G and conflict:\n"); print(round(summary(rt3)$coefficients[c("G", "conf_c"), ], 4))
## change of mind
cat("\nChange of mind: trials", sum(d$first_choice_changed), "of", nrow(d), "; participants with >= 1:", d[, any(first_choice_changed), by = id][, sum(V1)], "\n")
cm <- d[first_choice_changed == TRUE]
cm[, first_hard := first_selected_side == hard_side]
cat("Direction (first selection -> final):\n"); print(cm[, .(n = .N, to_easy = sum(first_hard & y == 0), to_hard = sum(!first_hard & y == 1), other = sum((first_hard & y == 1) | (!first_hard & y == 0))), by = mod])
print(binom.test(sum(cm$first_hard & cm$y == 0), sum(cm$first_hard != (cm$y == 1))))
print(summary(d$reselection_count))
cm2 <- glmer(first_choice_changed ~ G * conf_c + prog + (1 | id), d[, conf_c := conflict - mean(conflict)], binomial, control = glmerControl(optimizer = "bobyqa"))
cat("\nGLMM change of mind ~ G*conflict + progression:\n"); print(round(summary(cm2)$coefficients, 4))
cat("Per-person change-of-mind %: \n"); print(pp[, .(mean = round(mean(com), 2), median = round(median(com), 2), max = round(max(com), 1), n_zero = sum(com == 0)), by = mod])
fwrite(d[, .(id, mod, y, phat, conflict, decision_rt_s, first_choice_changed, ch_eff, ch_rew, d_eff, d_rew, extra_effort_pct, extra_reward)], file.path(out, "choice_trials_v5.csv"))
sink()
