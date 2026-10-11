## Model helpers ---------------------------------------------------------------------------

#' Exchange rates k = -b_E / b_R per task and their ratio (grip/tap) from a choice GLMM with terms
#' R_t, R_g, E_t, E_g (+ tap, grip intercepts). Delta-method CIs on the log scale; Wald p for log ratio.
exchange_rate <- function(m, level = .95) {
  z <- stats::qnorm(1 - (1 - level) / 2)
  b <- lme4::fixef(m); V <- as.matrix(stats::vcov(m)); nm <- c("E_t", "R_t", "E_g", "R_g")
  kt <- -b[["E_t"]] / b[["R_t"]]; kg <- -b[["E_g"]] / b[["R_g"]]
  gt <- c(1 / b[["E_t"]], -1 / b[["R_t"]], 0, 0); gg <- c(0, 0, 1 / b[["E_g"]], -1 / b[["R_g"]])
  Vs <- V[nm, nm]
  se_t <- sqrt(drop(t(gt) %*% Vs %*% gt)); se_g <- sqrt(drop(t(gg) %*% Vs %*% gg))
  gd <- gg - gt; se_d <- sqrt(drop(t(gd) %*% Vs %*% gd)); dl <- log(kg) - log(kt)
  bEG <- b[["E_g"]] - b[["E_t"]]; seEG <- sqrt(V["E_g", "E_g"] + V["E_t", "E_t"] - 2 * V["E_g", "E_t"])
  bRG <- b[["R_g"]] - b[["R_t"]]; seRG <- sqrt(V["R_g", "R_g"] + V["R_t", "R_t"] - 2 * V["R_g", "R_t"])
  data.table(k_tap = kt, k_tap_lo = exp(log(kt) - z * se_t), k_tap_hi = exp(log(kt) + z * se_t),
             k_grip = kg, k_grip_lo = exp(log(kg) - z * se_g), k_grip_hi = exp(log(kg) + z * se_g),
             ratio_grip_tap = exp(dl), ratio_lo = exp(dl - z * se_d), ratio_hi = exp(dl + z * se_d),
             p_wald_logratio = 2 * pnorm(-abs(dl / se_d)),
             bE_tap = b[["E_t"]], bE_grip = b[["E_g"]], bR_tap = b[["R_t"]], bR_grip = b[["R_g"]],
             EG = bEG, p_EG = 2 * pnorm(-abs(bEG / seEG)), RG = bRG, p_RG = 2 * pnorm(-abs(bRG / seRG)),
             bias_grip_minus_tap = b[["grip"]] - b[["tap"]],
             AIC = stats::AIC(m), singular = lme4::isSingular(m),
             conv = paste(unlist(m@optinfo$conv$lme4$messages), collapse = "; "))
}

#' Participant cluster bootstrap of a binomial GLMM: resample participants with replacement (new ids),
#' refit, and return stat(model) per replicate. Seeds seed_base + b, as in the thesis (seed_base = 1000).
cluster_bootstrap <- function(d, formula, B, stat = function(m) {
                                b <- lme4::fixef(m)
                                data.table(k_tap = -b[["E_t"]] / b[["R_t"]], k_grip = -b[["E_g"]] / b[["R_g"]],
                                           EG = b[["E_g"]] - b[["E_t"]], RG = b[["R_g"]] - b[["R_t"]], sing = lme4::isSingular(m))
                              }, id = "id", cores = 1, seed_base = 1000,
                              control = lme4::glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5), calc.derivs = FALSE)) {
  d <- as.data.table(d); ids <- unique(as.character(d[[id]])); sp <- split(d, by = id)
  one <- function(b) {
    set.seed(seed_base + b); s <- sample(ids, replace = TRUE)
    bd <- rbindlist(lapply(seq_along(s), function(i) { x <- copy(sp[[s[i]]]); x[, (id) := factor(i)]; x }))
    m <- tryCatch(lme4::glmer(stats::as.formula(formula), bd, stats::binomial, control = control), error = function(e) NULL)
    if (is.null(m)) return(NULL)
    cbind(data.table(b = b), stat(m))
  }
  res <- if (cores > 1) rbindlist(parallel::mclapply(seq_len(B), one, mc.cores = cores)) else rbindlist(lapply(seq_len(B), one))
  if (all(c("k_tap", "k_grip") %in% names(res))) res[, ratio := k_grip / k_tap]
  res[]
}

#' Holm-adjust a p-value column (optionally within groups)
holm_table <- function(x, p = "p", by = NULL) {
  x <- as.data.table(copy(x)); x[, p_holm := stats::p.adjust(get(p), "holm"), by = by]; x[]
}
