## Sensitivity of the key results to excluding participants flagged in the experimenter log
## (effortlib::quality_flag_sets(): a = 99023; b = calibration-related notes: 99002, 99006, 99013, 99023;
## c = every participant with a non-payment note in the experimenter log, 8 in total).
## Key results: H1/H2 (reward and effort slopes per task), exchange-rate ratio k_grip/k_tap in RV1-RV4, effort-slope
## difference grip - tap (E:G of M1/M2 = E_g - E_t of RV1/RV2, identical likelihoods), familiarisation ratings.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lmerTest); library(parallel)})
sink(file.path(out, "sensitivity_flags.txt"), split = TRUE)
sets <- c(list(full = integer()), quality_flag_sets())
lg <- load_experimenter_log(); for (s in names(sets)[-1]) cat(s, ": excluded", paste(lg[upload_id %in% sets[[s]], id], collapse = ", "), "\n")
d0 <- core_trials(); d0[, grip := G]
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 3e5))
fx <- "y ~ 0 + tap + grip + R_t + R_g + E_t + E_g"
cov <- "+ E0 + R0 + hard_right + reward_top + prog + period + order_gf"
specs <- list(RV1 = list(cov = "", re = "(1 + R + E | id)"),
              RV2 = list(cov = "", re = "(1 + R + E | id) + (0 + G | id)"),
              RV3 = list(cov = cov, re = "(1 | id) + (0 + G | id) + (0 + R | id) + (0 + E | id)"),
              RV4 = list(cov = cov, re = "(1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"))
jobs <- CJ(set = names(sets), spec = names(specs), sorted = FALSE)
fit1 <- function(i) {
  s <- jobs$set[i]; sp <- specs[[jobs$spec[i]]]; d <- droplevels(d0[!upload_id %in% sets[[s]]])
  m <- glmer(as.formula(paste(fx, sp$cov, "+", sp$re)), d, binomial, control = ctrl)
  b <- fixef(m); se <- sqrt(diag(as.matrix(vcov(m)))); z <- b / se
  cbind(data.table(set = s, spec = jobs$spec[i], n = uniqueN(d$id)), exchange_rate(m)[, .(k_tap, k_grip, ratio_grip_tap, ratio_lo, ratio_hi, p_wald_logratio, EG, p_EG, singular)],
        data.table(bR_tap = b[["R_t"]], p_R_tap = 2 * pnorm(-abs(z[["R_t"]])), bR_grip = b[["R_g"]], p_R_grip = 2 * pnorm(-abs(z[["R_g"]])),
                   bE_tap = b[["E_t"]], p_E_tap = 2 * pnorm(-abs(z[["E_t"]])), bE_grip = b[["E_g"]], p_E_grip = 2 * pnorm(-abs(z[["E_g"]]))))
}
cf_csv <- file.path(out, "sensitivity_choice_models.csv")
if (file.exists(cf_csv) && !"refit" %in% commandArgs(TRUE)) { res <- fread(cf_csv); cat("(choice models read from", cf_csv, "; pass 'refit' to refit)\n") } else {
  res <- rbindlist(mclapply(seq_len(nrow(jobs)), fit1, mc.cores = as.integer(Sys.getenv("EFFORT_CORES", "8")), mc.preschedule = FALSE))
  fwrite(res, cf_csv)
}
cat("\nH1/H2 slopes (Wald p) per task:\n"); print(res[, .(set, spec, n, bR_tap, p_R_tap, bR_grip, p_R_grip, bE_tap, p_E_tap, bE_grip, p_E_grip)], digits = 3)
cat("\nExchange-rate ratio and effort-slope difference (E_g - E_t = E:G of M1/M2 for RV1/RV2):\n")
print(res[, .(set, spec, n, k_tap, k_grip, ratio_grip_tap, ratio_lo, ratio_hi, p_ratio = p_wald_logratio, EG, p_EG, singular)], digits = 3)

## familiarisation ratings
tr <- prepare_trials(); r0 <- tr[trial_kind == "familiarization"][, `:=`(target = raw_effort, rating = subjective_effort_rating)]
r0[, tgt10 := (target - 50) / 10][, rep_c := ceiling(trial_index / 7) - 3]
fam <- rbindlist(lapply(names(sets), function(s) {
  r <- droplevels(r0[!upload_id %in% sets[[s]]])
  pm <- dcast(r[, .(m = mean(rating), dev = mean(rating - target)), by = .(id, modality)], id ~ modality, value.var = c("m", "dev"))
  t1 <- t.test(pm$m_grip, pm$m_tap, paired = TRUE); tg <- t.test(pm$dev_grip); tt <- t.test(pm$dev_tap)
  f <- lmer(rating ~ G * tgt10 + G * rep_c + period + (1 + G * tgt10 | id), r, control = lmerControl(optimizer = "bobyqa")); cf <- summary(f)$coefficients
  data.table(set = s, n = uniqueN(r$id), grip_minus_tap = t1$estimate, lo = t1$conf.int[1], hi = t1$conf.int[2], p = t1$p.value, n_grip_higher = sum(pm$m_grip > pm$m_tap),
             dev_grip = tg$estimate, p_dev_grip = tg$p.value, dev_tap = tt$estimate, p_dev_tap = tt$p.value,
             lmm_G = cf["G", 1], p_G = cf["G", 5], lmm_tgt10 = cf["tgt10", 1], lmm_Gxtgt10 = cf["G:tgt10", 1], p_Gxtgt10 = cf["G:tgt10", 5])
}))
fwrite(fam, file.path(out, "sensitivity_familiarisation.csv"))
cat("\nFamiliarisation ratings (participant means; paired grip - tap; deviation rating - target; LMM fam1):\n"); print(fam, digits = 3)
sink()
