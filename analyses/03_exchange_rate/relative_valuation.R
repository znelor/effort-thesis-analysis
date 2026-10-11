## Refactored from analysis/03_relative_valuation.R
# Relative effort valuation k_m = -beta_E,m / beta_R,m (coins required to compensate +10 pp effort)
# per modality, across random-effects / covariate specifications. Delta-method CIs on log scale
# and profile likelihood-ratio test of H0: k_grip = k_tap.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table)})
d <- core_trials()
d[, grip := G]
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 3e5))
fx  <- "y ~ 0 + tap + grip + R_t + R_g + E_t + E_g"
cov <- "+ E0 + R0 + hard_right + reward_top + prog + period + order_gf"
specs <- list(
  RV1_hist_RE         = list(cov = "",  re = "(1 + R + E | id)"),
  RV2_hist_plus_modRE = list(cov = "",  re = "(1 + R + E | id) + (0 + G | id)"),
  RV3_struct_indepRE  = list(cov = cov, re = "(1 | id) + (0 + G | id) + (0 + R | id) + (0 + E | id)"),
  RV4_struct_sepSlope = list(cov = cov, re = "(1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"),
  RV5_sepSlope_nocov  = list(cov = "",  re = "(1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"),
  RV6_full_corr_modRE = list(cov = "",  re = "(0 + tap + grip + R_t + R_g + E_t + E_g | id)"),
  RV7_full_corr_cov   = list(cov = cov, re = "(0 + tap + grip + R_t + R_g + E_t + E_g | id)"))
rv <- function(m) {
  b <- fixef(m); V <- as.matrix(vcov(m)); nm <- c("E_t","R_t","E_g","R_g")
  kt <- -b["E_t"]/b["R_t"]; kg <- -b["E_g"]/b["R_g"]
  # gradients of log k wrt (E_t,R_t,E_g,R_g)
  gt <- c(1/b["E_t"], -1/b["R_t"], 0, 0); gg <- c(0, 0, 1/b["E_g"], -1/b["R_g"])
  Vs <- V[nm, nm]
  se_t <- sqrt(t(gt) %*% Vs %*% gt); se_g <- sqrt(t(gg) %*% Vs %*% gg)
  gd <- gg - gt; se_d <- sqrt(t(gd) %*% Vs %*% gd); dl <- log(kg) - log(kt)
  bEG <- b["E_g"] - b["E_t"]; seEG <- sqrt(V["E_g","E_g"] + V["E_t","E_t"] - 2*V["E_g","E_t"])
  bRG <- b["R_g"] - b["R_t"]; seRG <- sqrt(V["R_g","R_g"] + V["R_t","R_t"] - 2*V["R_g","R_t"])
  data.table(k_tap = kt, k_tap_lo = exp(log(kt) - 1.96*se_t), k_tap_hi = exp(log(kt) + 1.96*se_t),
             k_grip = kg, k_grip_lo = exp(log(kg) - 1.96*se_g), k_grip_hi = exp(log(kg) + 1.96*se_g),
             ratio_grip_tap = exp(dl), ratio_lo = exp(dl - 1.96*se_d), ratio_hi = exp(dl + 1.96*se_d),
             p_wald_logratio = 2*pnorm(-abs(dl/se_d)),
             bE_tap = b["E_t"], bE_grip = b["E_g"], bR_tap = b["R_t"], bR_grip = b["R_g"],
             EG = bEG, p_EG = 2*pnorm(-abs(bEG/seEG)), RG = bRG, p_RG = 2*pnorm(-abs(bRG/seRG)),
             bias_grip_minus_tap = b["grip"] - b["tap"],
             AIC = AIC(m), singular = isSingular(m),
             conv = paste(unlist(m@optinfo$conv$lme4$messages), collapse = "; "))
}
# Constrained fit: common exchange rate k, i.e. V = R - k*E, modality-specific scale on V
fit_constrained <- function(k, s) {
  dd <- copy(d); dd[, V := R - k * E]; dd[, `:=`(V_t = V * tap, V_g = V * G)]
  f <- as.formula(paste("y ~ 0 + tap + grip + V_t + V_g", s$cov, "+", s$re))
  glmer(f, dd, binomial, control = ctrl)
}
fits <- list(); res <- list()
for (n in names(specs)) {
  s <- specs[[n]]; t0 <- Sys.time()
  m <- glmer(as.formula(paste(fx, s$cov, "+", s$re)), d, binomial, control = ctrl)
  fits[[n]] <- m; r <- rv(m); r[, model := n]
  # profile LRT
  opt <- optimize(function(k) -2 * as.numeric(logLik(fit_constrained(k, s))), interval = c(0.2, 1.2), tol = 1e-3)
  r[, `:=`(k_common = opt$minimum, LRT_chisq = opt$objective + 2 * as.numeric(logLik(m)))]
  r[, p_LRT := pchisq(pmax(LRT_chisq, 0), 1, lower.tail = FALSE)]
  res[[n]] <- r
  cat(n, "done in", round(as.numeric(difftime(Sys.time(), t0, units = "secs"))), "s\n")
}
res <- rbindlist(res); setcolorder(res, "model")
saveRDS(fits, file.path(out, "relval_models.rds"))
fwrite(res, file.path(out, "relative_valuation_by_model.csv"))
print(res[, .(model, k_tap, k_tap_lo, k_tap_hi, k_grip, k_grip_lo, k_grip_hi, ratio_grip_tap, ratio_lo, ratio_hi, p_wald_logratio, p_LRT)], digits = 3)
print(res[, .(model, bE_tap, bE_grip, bR_tap, bR_grip, EG, p_EG, RG, p_RG, bias_grip_minus_tap, AIC, singular, conv)], digits = 3)
