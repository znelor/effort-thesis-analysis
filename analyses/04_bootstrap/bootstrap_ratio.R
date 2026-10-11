## Refactored from analysis/05_bootstrap_ratio.R
# Participant-level (cluster) nonparametric bootstrap of k_tap, k_grip and their ratio
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table); library(parallel)})
d <- core_trials(); d[, grip := G]
args <- commandArgs(TRUE); spec <- args[1]; B <- as.integer(args[2])
cov <- "+ E0 + R0 + hard_right + reward_top + prog + period + order_gf"
f <- switch(spec,
  RV2 = "y ~ 0 + tap + grip + R_t + R_g + E_t + E_g + (1 + R + E | id) + (0 + G | id)",
  RV4 = paste("y ~ 0 + tap + grip + R_t + R_g + E_t + E_g", cov, "+ (1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id)"))
ctrl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5), calc.derivs = FALSE)
ids <- unique(as.character(d$id)); split_d <- split(d, by = "id")
one <- function(b) {
  set.seed(1000 + b); s <- sample(ids, replace = TRUE)
  bd <- rbindlist(lapply(seq_along(s), function(i) { x <- copy(split_d[[s[i]]]); x[, id := factor(i)]; x }))
  m <- tryCatch(glmer(as.formula(f), bd, binomial, control = ctrl), error = function(e) NULL)
  if (is.null(m)) return(NULL)
  b_ <- fixef(m); data.table(b = b, k_tap = -b_["E_t"]/b_["R_t"], k_grip = -b_["E_g"]/b_["R_g"],
                             EG = b_["E_g"] - b_["E_t"], RG = b_["R_g"] - b_["R_t"], sing = isSingular(m))
}
res <- rbindlist(mclapply(seq_len(B), one, mc.cores = 6))
res[, ratio := k_grip / k_tap]
fwrite(res, file.path(out, sprintf("bootstrap_%s.csv", spec)))
q <- function(x) quantile(x, c(.025, .5, .975), na.rm = TRUE)
cat(spec, "B ok =", nrow(res), "\n"); print(rbind(k_tap = q(res$k_tap), k_grip = q(res$k_grip), ratio = q(res$ratio), EG = q(res$EG), RG = q(res$RG)), digits = 3)
cat("Bootstrap proportion ratio <= 1:", mean(res$ratio <= 1), "; EG >= 0:", mean(res$EG >= 0), "\n")
