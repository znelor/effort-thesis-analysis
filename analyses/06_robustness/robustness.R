## Refactored from analysis/08_robustness.R
# Robustness of grip/tap relative valuation ratio  rho = k_grip / k_tap, k_m = -bE_m / bR_m
# Base models RV2 (no covariates), RV3 (structure covariates, independent RE), RV4 (+ modality-specific random slopes).
# Generic moderator approach: moderator z interacts with per-modality intercepts and R/E slopes.
#   k_m(z) = -(bE_m + z*bEz_m) / (bR_m + z*bRz_m); ratio reported at z = 0 (binary: reference level; continuous: z-scored mean)
#   moderation of log ratio: binary -> log rho(1) - log rho(0); continuous -> log rho(+1 SD) - log rho(0)
# All CIs: delta method with numerical gradient on fixed-effect covariance. EXPLORATORY; no multiplicity correction.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table); library(parallel); library(ggplot2)})
 
d <- core_trials(); d[, grip := G]
tr <- prepare_trials()
## previous-trial failure (previous motor trial in the session, any kind)
setorder(tr, upload_id, overall_ordinal); tr[, prev_fail := shift(as.numeric(!as.logical(success)), 1, fill = 0), by = upload_id]
d <- merge(d, tr[, .(upload_id, overall_ordinal, prev_fail)], by = c("upload_id", "overall_ordinal"))
## most recent preceding fatigue report
f <- prepare_fatigue(as_factors = FALSE)
ff <- f[, .(upload_id, t_f = as.POSIXct(recorded_at, format = "%Y-%m-%dT%H:%M:%OS"), fatigue)]
d[, t_f := as.POSIXct(started_at, format = "%Y-%m-%dT%H:%M:%OS")]
setkey(ff, upload_id, t_f); d <- ff[d, on = .(upload_id, t_f), roll = TRUE]
d[, fat_pm := mean(fatigue), by = .(upload_id, modality)]
d[, fat_wc := (fatigue - fat_pm) / 10]                 # within person x modality, per 10 points
d[, fat_z := (fatigue - mean(fatigue)) / sd(fatigue)]  # raw current fatigue, z-scored
## person-level moderators
q <- load_table("questionnaire")[section == "baseline"]
qw <- dcast(q, upload_id ~ item, value.var = "value")
cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
pl <- merge(qw[, .(upload_id, hand_use = as.numeric(hand_use_level), tap_exp = as.numeric(tapping_experience_level),
                   age = as.numeric(age), male = as.numeric(sex == "male"))],
            cal[, .(upload_id, mvc = mvc_force_units, taps = tap_response_vigor_taps)], by = "upload_id")
zs <- function(x) (x - mean(x)) / sd(x)
pl[, `:=`(z_mvc = zs(mvc), z_taps = zs(taps), z_hand_use = zs(hand_use), z_tap_exp = zs(tap_exp), z_age = zs(age))]
d <- merge(d, pl, by = "upload_id")
d[, block2 := period]; d[, z_prog := (prog - mean(prog)) / sd(prog)]
d[, prev_fail_core := prev_fail]
cat("prev-trial failures preceding core choices:", sum(d$prev_fail), "of", nrow(d), "\n")
cat("Person-level correlations:\n"); print(round(cor(pl[, .(mvc, taps, hand_use, tap_exp, age, male)]), 2))
saveRDS(d, file.path(out, "core_robustness.rds"))

cov3 <- "E0 + R0 + hard_right + reward_top + prog + period + order_gf"
bases <- list(
  RV2 = list(cov = character(0), re = "(1 + R + E | id) + (0 + G | id)"),
  RV3 = list(cov = cov3, re = "(1 | id) + (0 + G | id) + (0 + R | id) + (0 + E | id)"),
  RV4 = list(cov = cov3, re = "(1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"))
# checks: add = extra covariates; mod = moderator(s) interacting with per-modality intercept and slopes; type of moderator
checks <- list(
  base            = list(add = NULL, mod = NULL, grp = "Base"),
  order_mod       = list(add = NULL, mod = "order_gf", bin = TRUE, grp = "1 Task order"),
  fatigue_cov     = list(add = c("fat_wc", "fat_pm"), mod = NULL, grp = "2 Fatigue"),
  fatigue_mod     = list(add = c("fat_pm"), mod = "fat_wc", grp = "2 Fatigue"),
  fatigue_raw_mod = list(add = NULL, mod = "fat_z", grp = "2 Fatigue"),
  position_cov    = list(add = c("prog", "period"), mod = NULL, grp = "3 Position/block"),
  position_mod    = list(add = c("period"), mod = "z_prog", grp = "3 Position/block"),
  present_cov     = list(add = c("reward_top", "hard_right"), mod = NULL, grp = "4 Presentation"),
  rewardtop_mod   = list(add = c("hard_right"), mod = "reward_top", bin = TRUE, grp = "4 Presentation"),
  hardright_mod   = list(add = c("reward_top"), mod = "hard_right", bin = TRUE, grp = "4 Presentation"),
  mvc_mod         = list(add = NULL, mod = "z_mvc", grp = "5 Capacity"),
  taps_mod        = list(add = NULL, mod = "z_taps", grp = "5 Capacity"),
  prevfail_cov    = list(add = c("prev_fail"), mod = NULL, grp = "6 Previous failure"),
  hand_use_mod    = list(add = NULL, mod = "z_hand_use", grp = "7 Questionnaire"),
  tap_exp_mod     = list(add = NULL, mod = "z_tap_exp", grp = "7 Questionnaire"),
  sex_mod         = list(add = NULL, mod = "male", bin = TRUE, grp = "7 Questionnaire"),
  age_mod         = list(add = NULL, mod = "z_age", grp = "7 Questionnaire"))
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 3e5))
dgrad <- function(fun, b, V) { g <- sapply(seq_along(b), function(i) { h <- 1e-6 * max(1, abs(b[i])); bp <- b; bm <- b; bp[i] <- b[i] + h; bm[i] <- b[i] - h; (fun(bp) - fun(bm)) / (2*h) })
  est <- fun(b); se <- sqrt(as.numeric(t(g) %*% V %*% g)); c(est = est, se = se) }
fit_one <- function(bn, cn) {
  B <- bases[[bn]]; C <- checks[[cn]]
  covs <- unique(c(B$cov, C$add)); m <- C$mod
  fx <- "y ~ 0 + tap + grip + R_t + R_g + E_t + E_g"
  if (!is.null(m)) fx <- paste0(fx, sprintf(" + %1$s:tap + %1$s:grip + %1$s:R_t + %1$s:R_g + %1$s:E_t + %1$s:E_g", m))
  covs <- setdiff(covs, m); if (!is.null(m) && m == "order_gf") covs <- setdiff(covs, "period") # period = G x order: aliased
  if (length(covs)) fx <- paste(fx, "+", paste(covs, collapse = " + "))
  t0 <- Sys.time()
  fit <- tryCatch(glmer(as.formula(paste(fx, "+", B$re)), d, binomial, control = ctrl), error = function(e) e)
  if (inherits(fit, "error")) return(data.table(base = bn, check = cn, error = conditionMessage(fit)))
  b <- fixef(fit); V <- as.matrix(vcov(fit)); nb <- names(b)
  gt <- function(b, nm) { if (nm %in% names(b)) b[[nm]] else { alt <- paste(rev(strsplit(nm, ":")[[1]]), collapse = ":"); b[[alt]] } }
  lr <- function(z) function(bb) { names(bb) <- nb
    if (is.null(m)) zz <- 0 else zz <- z
    e <- function(s) gt(bb, s) + (if (is.null(m)) 0 else zz * gt(bb, paste0(m, ":", s)))
    log((-e("E_g") / e("R_g")) / (-e("E_t") / e("R_t"))) }
  r0 <- dgrad(lr(0), b, V)
  res <- data.table(base = bn, check = cn, group = C$grp, moderator = if (is.null(m)) NA_character_ else m,
                    log_ratio = r0["est"], se = r0["se"], ratio = exp(r0["est"]), lo = exp(r0["est"] - 1.96*r0["se"]), hi = exp(r0["est"] + 1.96*r0["se"]),
                    p_ratio = 2*pnorm(-abs(r0["est"]/r0["se"])), AIC = AIC(fit), singular = isSingular(fit),
                    conv = paste(unlist(fit@optinfo$conv$lme4$messages), collapse = "; "), secs = round(as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  if (!is.null(m)) {
    r1 <- dgrad(lr(1), b, V)
    dm <- dgrad(function(bb) lr(1)(bb) - lr(0)(bb), b, V)
    eg <- dgrad(function(bb) { names(bb) <- nb; gt(bb, paste0(m, ":E_g")) - gt(bb, paste0(m, ":E_t")) }, b, V)
    res[, `:=`(ratio_at1 = exp(r1["est"]), lo_at1 = exp(r1["est"] - 1.96*r1["se"]), hi_at1 = exp(r1["est"] + 1.96*r1["se"]),
               mod_logratio = dm["est"], mod_se = dm["se"], p_mod_ratio = 2*pnorm(-abs(dm["est"]/dm["se"])),
               mod_EG = eg["est"], p_mod_EG = 2*pnorm(-abs(eg["est"]/eg["se"])),
               mod_E_tap = gt(b, paste0(m, ":E_t")), mod_E_grip = gt(b, paste0(m, ":E_g")))]
  }
  # covariate effects (for the 'is the moderator itself meaningful' question)
  if (!is.null(C$add)) { cs <- intersect(C$add, nb); res[, cov_effects := paste(sprintf("%s=%.3f(p=%.3g)", cs, b[cs], 2*pnorm(-abs(b[cs]/sqrt(diag(V)[cs])))), collapse = "; ")] }
  res
}
grid <- CJ(base = names(bases), check = names(checks), sorted = FALSE)
grid <- grid[order(base == "RV4")]  # RV4 last (slowest)
res <- rbindlist(mclapply(seq_len(nrow(grid)), function(i) fit_one(grid$base[i], grid$check[i]), mc.cores = 8, mc.preschedule = FALSE), fill = TRUE)
fwrite(res, file.path(out, "robustness_ratio.csv"))
print(res[, .(base, check, ratio = round(ratio, 2), lo = round(lo, 2), hi = round(hi, 2), p = signif(p_ratio, 2),
              at1 = round(ratio_at1, 2), mod_lr = round(mod_logratio, 3), p_mod = signif(p_mod_ratio, 2), mod_EG = round(mod_EG, 3), p_EG = signif(p_mod_EG, 2), sing = singular, secs)])
print(res[!is.na(cov_effects), .(base, check, cov_effects)])
