## Refactored from analysis/18_capacity_anthro.R
## v5 item 5: absolute capacity (raw units), tap rate, anthropometrics/demographics; relations to choices, ratings, exchange rate
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); 
sink(file.path(out, "18_capacity_anthro.txt"), split = TRUE)
cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
q <- load_table("questionnaire"); qb <- dcast(q[section == "baseline"], upload_id ~ item, value.var = "value")
qp <- dcast(q[section == "post" & item != "comments"], upload_id ~ item, value.var = "value")
rs <- load_table("run_summary")
pp <- merge(cal, qb[, .(upload_id, age = as.numeric(age), sex, handedness, hand_use = as.numeric(hand_use_level), tap_exp = as.numeric(tapping_experience_level))], by = "upload_id")
## TODO(hand size): hand length/width were not measured in the study. If collected later, put them in
## <data>/anthropometrics.csv (upload_id, e.g. hand_length_mm, hand_width_mm); they are then merged here and
## added to the person-level correlations below (note: this enlarges the Holm family).
an <- load_anthropometrics()
if (is.null(an)) cat("TODO: no anthropometrics.csv (hand size) found - hand-size analyses skipped.\n") else
  cat("Anthropometrics merged:", paste(setdiff(names(an), "upload_id"), collapse = ", "), "\n")
pp <- merge(pp, rs[, .(upload_id, task_order)], by = "upload_id")
cat("N =", nrow(pp), "\nAge: mean", round(mean(pp$age), 1), "SD", round(sd(pp$age), 1), "median", median(pp$age), "range", paste(range(pp$age), collapse = "-"), "\n")
print(table(pp$sex)); print(table(pp$handedness)); print(table(pp$hand_use)); print(table(pp$tap_exp))
cat("\nCapacity (raw device units; not converted to newtons):\n")
pp[, tap_rate := tap_response_vigor_taps / 10]
print(pp[, .(MVC_mean = mean(mvc_force_units), MVC_sd = sd(mvc_force_units), MVC_min = min(mvc_force_units), MVC_max = max(mvc_force_units),
             sust_mean = mean(sustained_grip_force_units), sust_sd = sd(sustained_grip_force_units), pct_mean = mean(sustained_grip_pct_mvc), pct_sd = sd(sustained_grip_pct_mvc),
             pct_min = min(sustained_grip_pct_mvc), pct_max = max(sustained_grip_pct_mvc), taps_mean = mean(tap_response_vigor_taps), taps_sd = sd(tap_response_vigor_taps),
             taps_min = min(tap_response_vigor_taps), taps_max = max(tap_response_vigor_taps))], digits = 4)
cat("Max/min ratio: sustained grip", round(max(pp$sustained_grip_force_units) / min(pp$sustained_grip_force_units), 2), "; taps", round(max(pp$tap_response_vigor_taps) / min(pp$tap_response_vigor_taps), 2), "\n")
cat("\nBy sex (Welch t on log capacity):\n")
print(pp[, .(n = .N, sust = mean(sustained_grip_force_units), mvc = mean(mvc_force_units), taps = mean(tap_response_vigor_taps), age = mean(age)), by = sex])
for (v in c("sustained_grip_force_units", "tap_response_vigor_taps", "sustained_grip_pct_mvc")) { tt <- t.test(log(get(v)) ~ sex, pp); cat(v, ": ratio male/female", round(exp(diff(tt$estimate)), 2), " p =", signif(tt$p.value, 3), "\n") }
ct <- cor.test(log(pp$sustained_grip_force_units), log(pp$tap_response_vigor_taps)); cat("r(log grip cap, log tap cap) =", round(ct$estimate, 2), "p =", signif(ct$p.value, 3), "\n")
## absolute demand implied by targets
cat("\nAbsolute grip target range at 10-80% (raw units): ", paste(round(range(c(pp$sustained_grip_force_units * .1, pp$sustained_grip_force_units * .8))), collapse = " - "), "\n")
cat("Absolute tap targets at 10% / 80% (taps): ", paste(range(round(pp$tap_response_vigor_taps * .1)), collapse = "-"), "/", paste(range(round(pp$tap_response_vigor_taps * .8)), collapse = "-"), "\n")
## person-level outcomes
cp <- fread(analysis_output("09_choice_behaviour", "choice_pp.csv"))
fa <- fread(analysis_output("07_familiarisation", "fam_trials_v5.csv"))
rt <- fa[, .(rating = mean(rating)), by = .(upload_id, mod)]
ppk <- fread(analysis_output("05_per_person", "per_person_glmm_conditional.csv"))
o <- merge(dcast(cp, id ~ mod, value.var = "p_hard"), ppk[, .(id, k_tap, k_grip, bR_tap, bR_grip)], by = "id")
setnames(o, c("tap", "grip"), c("phard_tap", "phard_grip")); o <- merge(o, dcast(rt, upload_id ~ mod, value.var = "rating")[, .(id = upload_id, rating_tap = tap, rating_grip = grip)], by = "id")
o[, valid_k := bR_tap > 0 & bR_grip > 0]; o[, log_ratio := ifelse(valid_k, log(k_grip / k_tap), NA)]
o[, `:=`(logk_tap = ifelse(valid_k, log(k_tap), NA), logk_grip = ifelse(valid_k, log(k_grip), NA))]
cat("\nParticipants with positive conditional reward slopes in both tasks:", sum(o$valid_k), "\n")
o <- merge(o, pp[, .(id = upload_id, log_gcap = log(sustained_grip_force_units), log_tcap = log(tap_response_vigor_taps), pct_mvc = sustained_grip_pct_mvc, age, male = as.numeric(sex == "male"), hand_use, tap_exp)], by = "id")
preds <- c(log_gcap = "Grip capacity (log)", log_tcap = "Tapping capacity (log)", pct_mvc = "Sustained / peak grip (%)", age = "Age", male = "Male sex", hand_use = "Forceful hand activities", tap_exp = "Finger-dexterity activities")
if (!is.null(an)) { o <- merge(o, setnames(copy(an), "upload_id", "id"), by = "id", all.x = TRUE); an_v <- setdiff(names(an), "upload_id"); preds <- c(preds, setNames(an_v, an_v)) }
outs <- c(phard_tap = "P(higher-demand), tapping", phard_grip = "P(higher-demand), grip", rating_tap = "Mean rating, tapping", rating_grip = "Mean rating, grip",
          logk_tap = "log k, tapping", logk_grip = "log k, grip", log_ratio = "log(k grip / k tap)")
cr <- rbindlist(lapply(names(preds), function(a) rbindlist(lapply(names(outs), function(b) { ok <- !is.na(o[[a]]) & !is.na(o[[b]])
  t <- suppressWarnings(cor.test(o[[a]][ok], o[[b]][ok], method = "spearman", exact = FALSE)); data.table(pred = preds[a], outcome = outs[b], n = sum(ok), rho = t$estimate, p = t$p.value) }))))
cr[, p_holm := p.adjust(p, "holm")]
cat("\nSpearman correlations, person level (Holm over", nrow(cr), "tests):\n"); print(cr[order(p)], digits = 3)
fwrite(cr, file.path(out, "capacity_correlations.csv")); fwrite(o, file.path(out, "person_level_v5.csv"))
## modality-difference outcomes vs capacity balance: does relative grip strength explain grip-tap differences?
o[, d_phard := phard_grip - phard_tap][, d_rating := rating_grip - rating_tap]
m <- lm(d_phard ~ scale(log_gcap) + scale(log_tcap) + scale(age) + male, o); cat("\nlm: P(hard) grip - tap ~ capacities + age + sex:\n"); print(round(summary(m)$coefficients, 3)); cat("R2 =", round(summary(m)$r.squared, 3), "\n")
m2 <- lm(log_ratio ~ scale(log_gcap) + scale(log_tcap) + scale(age) + male, o); cat("\nlm: log k ratio ~ capacities + age + sex:\n"); print(round(summary(m2)$coefficients, 3)); cat("R2 =", round(summary(m2)$r.squared, 3), " n =", nobs(m2), "\n")
## post questionnaire
cat("\nPost questionnaire (n = 30):\n"); for (v in c("more_effortful_modality", "more_difficult_modality", "more_fatiguing_modality", "more_engaging_modality")) print(table(qp[[v]]))
cat("Overall fatigue:", round(mean(as.numeric(qp$overall_fatigue)), 1), "SD", round(sd(as.numeric(qp$overall_fatigue)), 1), "; motivation:", round(mean(as.numeric(qp$overall_motivation)), 1), "SD", round(sd(as.numeric(qp$overall_motivation)), 1), "\n")
sink()
