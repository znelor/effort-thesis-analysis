## Refactored from analysis/08b_order_slopes.R
# Per-order-group modality-specific slopes (RV2 structure) for interpretation of the order moderation
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table)})
d <- readRDS(file.path(out, "core_robustness.rds"))
m <- glmer(y ~ 0 + tap + grip + R_t + R_g + E_t + E_g + order_gf:tap + order_gf:grip + order_gf:R_t + order_gf:R_g + order_gf:E_t + order_gf:E_g +
           (1 + R + E | id) + (0 + G | id), d, binomial, control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 3e5)))
b <- fixef(m); V <- as.matrix(vcov(m)); n <- names(b)
lc <- function(w) { L <- setNames(rep(0, length(b)), n); L[names(w)] <- w; e <- sum(L*b); s <- sqrt(drop(t(L) %*% V %*% L)); sprintf("%.3f [%.3f, %.3f] p=%.3g", e, e-1.96*s, e+1.96*s, 2*pnorm(-abs(e/s))) }
nm <- function(x) { if (x %in% n) x else paste(rev(strsplit(x, ":")[[1]]), collapse = ":") }
for (g in 0:1) { w <- function(s) { v <- c(1); names(v) <- s; if (g == 1) { v <- c(v, 1); names(v)[2] <- nm(paste0("order_gf:", s)) }; v }
  cat(ifelse(g == 0, "TAP-FIRST (n=18)", "GRIP-FIRST (n=13)"), "\n")
  for (s in c("E_t","E_g","R_t","R_g")) cat("  ", s, lc(w(s)), "\n")
  cat("   E grip - tap:", lc(c(w("E_g"), -w("E_t"))), "\n   R grip - tap:", lc(c(w("R_g"), -w("R_t"))), "\n") }
