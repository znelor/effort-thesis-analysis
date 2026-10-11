## Refactored from analysis/02b_m3_variants.R
# Attempt to match the draft's structure-adjusted model (exact covariate coding unknown)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table)})
d <- core_trials()
d[, prog_all := (overall_ordinal - 111.5) / 222]
d[, choice_pos := ifelse(period == 1, trial_index + 76, trial_index)]
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
re3 <- "(1 | id) + (0 + G | id) + (0 + R | id) + (0 + E | id)"
re4 <- "(1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"
covs <- list(
  A_withinblock = "E0 + R0 + hard_right + reward_top + prog + period + order_gf",
  B_overallord  = "E0 + R0 + hard_right + reward_top + prog_all + period + order_gf",
  C_both_prog   = "E0 + R0 + hard_right + reward_top + prog + prog_all + period + order_gf",
  D_no_period   = "E0 + R0 + hard_right + reward_top + prog_all + order_gf",
  E_mirror      = "E0 + R0 + hard_right + reward_top + mirror + prog + period + order_gf",
  F_offer_only  = "E0 + R0")
out <- list()
for (cn in names(covs)) for (re in c("M3" = re3, "M4" = re4)) {
  f <- as.formula(paste("y ~ R + E + G + R:G + E:G +", covs[[cn]], "+", re))
  m <- glmer(f, d, binomial, control = ctrl)
  b <- fixef(m)["E:G"]; se <- sqrt(vcov(m)["E:G","E:G"])
  out[[length(out)+1]] <- data.table(covset = cn, re = ifelse(re == re3, "M3", "M4"), b = b, se = se, p = 2*pnorm(-abs(b/se)),
     E_tap = fixef(m)["E"], E_grip = fixef(m)["E"] + b, E0 = fixef(m)["E0"], AIC = AIC(m), sing = isSingular(m))
}
r <- rbindlist(out); print(r, digits = 3); fwrite(r, file.path(out, "m3_m4_covariate_variants.csv"))
