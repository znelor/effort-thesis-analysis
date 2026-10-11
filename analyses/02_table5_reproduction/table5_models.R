## Refactored from analysis/02_table5_models.R
# Reproduce draft Table 3-5 GLMM sequence
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table)})
d <- core_trials()
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
fx <- y ~ R + E + G + R:G + E:G
m1 <- glmer(update(fx, . ~ . + (1 + R + E | id)), d, binomial, control = ctrl)
m2 <- glmer(update(fx, . ~ . + (1 + R + E | id) + (0 + G | id)), d, binomial, control = ctrl)
cov3 <- ~ . + E0 + R0 + hard_right + reward_top + prog + period + order_gf
m3 <- glmer(update(update(fx, cov3), . ~ . + (1 | id) + (0 + G | id) + (0 + R | id) + (0 + E | id)), d, binomial, control = ctrl)
m4 <- glmer(update(update(fx, cov3), . ~ . + (1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)), d, binomial, control = ctrl)
mods <- list(M1_historical = m1, M2_plus_modality_RE = m2, M3_structure_adjusted = m3, M4_separate_modality_slopes = m4)
saveRDS(mods, file.path(out, "table5_models.rds"))
res <- rbindlist(lapply(names(mods), function(n) {
  m <- mods[[n]]; b <- fixef(m)["E:G"]; se <- sqrt(vcov(m)["E:G", "E:G"])
  data.table(model = n, beta_EG = b, SE = se, lo = b - 1.96 * se, hi = b + 1.96 * se,
             z = b / se, p = 2 * pnorm(-abs(b / se)), AIC = AIC(m), singular = isSingular(m),
             conv_msgs = paste(unlist(m@optinfo$conv$lme4$messages), collapse = "; "))
}))
print(res, digits = 4)
fwrite(res, file.path(out, "table5_reproduction.csv"))
cat("\n== M1 fixed effects ==\n"); print(summary(m1)$coefficients, digits = 4)
L <- rbind(R_tap = c(0,1,0,0,0,0), R_grip = c(0,1,0,0,1,0), E_tap = c(0,0,1,0,0,0), E_grip = c(0,0,1,0,0,1))
colnames(L) <- names(fixef(m1)); L <- L[, names(fixef(m1))]
est <- L %*% fixef(m1); se <- sqrt(diag(L %*% as.matrix(vcov(m1)) %*% t(L)))
print(data.table(slope = rownames(L), b = est[,1], lo = est[,1] - 1.96*se, hi = est[,1] + 1.96*se, OR = exp(est[,1])), digits = 4)
cat("\n== M4 fixed effects ==\n"); print(summary(m4)$coefficients, digits = 4)
