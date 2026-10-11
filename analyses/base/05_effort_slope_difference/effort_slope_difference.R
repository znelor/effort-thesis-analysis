## Effort-slope difference between tasks (grip - tapping) and the task-specific reward and effort slopes in RV1-RV7,
## computed as linear contrasts of the fitted choice models in base/03_choice_models (no refits). In RV1/RV2 this is
## the effort x task interaction of the interaction parameterisation (M1/M2): identical likelihoods.
## Also gives Table A1 (RV1 in the interaction parameterisation, tapping as reference).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
sink(file.path(out, "effort_slope_difference.txt"), split = TRUE)
fits <- readRDS(analysis_output("base/03_choice_models", "relval_models.rds"))
lc <- function(m, w) {               # linear contrast of fixed effects: estimate, SE, 95% Wald CI, p
  b <- lme4::fixef(m); V <- as.matrix(vcov(m)); L <- setNames(numeric(length(b)), names(b)); L[names(w)] <- w
  e <- sum(L * b); se <- sqrt(drop(t(L) %*% V %*% L))
  data.table(est = e, se = se, lo = e - qnorm(.975) * se, hi = e + qnorm(.975) * se, p = 2 * pnorm(-abs(e / se)))
}
tab <- rbindlist(lapply(names(fits), function(n) {
  m <- fits[[n]]; b <- lme4::fixef(m); eg <- lc(m, c(E_g = 1, E_t = -1)); rg <- lc(m, c(R_g = 1, R_t = -1))
  data.table(model = sub("_.*", "", n), spec = n, bR_tap = b[["R_t"]], bR_grip = b[["R_g"]], bE_tap = b[["E_t"]], bE_grip = b[["E_g"]],
             EG = eg$est, EG_se = eg$se, EG_lo = eg$lo, EG_hi = eg$hi, EG_p = eg$p, RG = rg$est, RG_lo = rg$lo, RG_hi = rg$hi, RG_p = rg$p, AIC = AIC(m))
}))
fwrite(tab, file.path(out, "effort_slope_difference.csv"))
cat("Reward and effort slopes, effort x task (E_g - E_t) and reward x task (R_g - R_t) per specification (Table 4.5, Table A2):\n")
print(tab[, .(model, bR_tap, bR_grip, bE_tap, bE_grip, EG, EG_se, EG_lo, EG_hi, EG_p, RG, RG_p, AIC)], digits = 3)

## Table A1: RV1 in the interaction parameterisation (intercept and slopes for tapping; differences for grip)
m1 <- fits[[grep("^RV1", names(fits))]]
a1 <- rbindlist(list(
  cbind(term = "Intercept", lc(m1, c(tap = 1))),
  cbind(term = "Reward difference (tapping)", lc(m1, c(R_t = 1))),
  cbind(term = "Effort difference (tapping)", lc(m1, c(E_t = 1))),
  cbind(term = "Grip task at zero differences", lc(m1, c(grip = 1, tap = -1))),
  cbind(term = "Reward x grip", lc(m1, c(R_g = 1, R_t = -1))),
  cbind(term = "Effort x grip", lc(m1, c(E_g = 1, E_t = -1)))))
a1[, OR := exp(est)]
fwrite(a1, file.path(out, "rv1_interaction_parameterisation.csv"))
cat("\nTable A1 - RV1, interaction parameterisation:\n"); print(a1, digits = 4)
sink()
