## Refactored from analysis/07_per_person.R
# Per-participant trade-offs: (a) conditional modes from random-slopes GLMM; (b) per-person Firth logistic fits
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(lme4); library(data.table); library(brglm2); library(ggplot2); library(patchwork)})
 sink(file.path(out, "07_per_person.txt"), split = TRUE)
d <- core_trials(); d[, grip := G]
cols <- c(tap = "#0072B2", grip = "#D55E00")
th <- theme_classic(base_size = 11) + theme(plot.title = element_text(face = "bold", size = 11))
## (a) GLMM with modality-specific random reward and effort slopes (RV5 structure)
m <- glmer(y ~ 0 + tap + grip + R_t + R_g + E_t + E_g + (1 | id) + (0 + G | id) + (0 + R_t | id) + (0 + R_g | id) + (0 + E_t | id) + (0 + E_g | id),
           d, binomial, control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 3e5)))
cat("(a) GLMM (modality-specific independent random slopes), singular:", isSingular(m), "\n"); print(VarCorr(m))
cf <- as.data.table(coef(m)$id, keep.rownames = "id")
pp <- cf[, .(id, bE_tap = E_t, bE_grip = E_g, bR_tap = R_t, bR_grip = R_g)]
pp[, `:=`(k_tap = -bE_tap / bR_tap, k_grip = -bE_grip / bR_grip)]
cat("Persons with non-positive conditional reward slope (ratio undefined): tap", sum(pp$bR_tap <= 0), "grip", sum(pp$bR_grip <= 0), "\n")
cat(sprintf("Effort slope steeper (more negative) in grip: %d / %d\n", sum(pp$bE_grip < pp$bE_tap), nrow(pp)))
cat(sprintf("Reward slope smaller in grip: %d / %d\n", sum(pp$bR_grip < pp$bR_tap), nrow(pp)))
cat(sprintf("Relative valuation k higher in grip (more coins per +10 pp): %d / %d\n", sum(pp$k_grip > pp$k_tap), nrow(pp)))
cat("Median k tap", round(median(pp$k_tap), 3), "grip", round(median(pp$k_grip), 3), "\n")
cat("NOTE: conditional modes are shrunken, model-dependent predictions; counts are descriptive, not independent tests.\n")
fwrite(pp, file.path(out, "per_person_glmm_conditional.csv"))
## (b) per-person per-modality logistic fits: ML (to flag separation) and Firth-type bias-reduced (brglm2, AS_mean)
res <- rbindlist(lapply(split(d, by = c("id", "modality")), function(x) {
  ml <- suppressWarnings(glm(y ~ R + E, binomial, data = x))
  br <- glm(y ~ R + E, binomial, data = x, method = "brglmFit", type = "AS_mean")
  allsame <- length(unique(x$y)) == 1
  sep <- allsame || !ml$converged || any(abs(coef(ml)) > 10) || any(fitted(ml) > 1 - 1e-6 | fitted(ml) < 1e-6)
  data.table(id = x$id[1], modality = x$modality[1], p_hard = mean(x$y), all_same = allsame, separation_ML = sep,
             bR = coef(br)["R"], bE = coef(br)["E"], seR = sqrt(vcov(br)["R","R"]), seE = sqrt(vcov(br)["E","E"]))
}))
res[, k := ifelse(bR > 0, -bE / bR, NA_real_)]
cat("\n(b) Per-person Firth fits (60 trials each): separation/quasi-separation in ML fit:", sum(res$separation_ML), "of", nrow(res),
    "(all choices identical:", sum(res$all_same), ")\n")
print(res[, .(n_sep = sum(separation_ML), n_allsame = sum(all_same), n_bR_le0 = sum(bR <= 0)), by = modality])
w <- dcast(res, id ~ modality, value.var = c("bR", "bE", "k", "separation_ML", "seR", "seE"))
w[, ok := !separation_ML_grip & !separation_ML_tap & !is.na(k_grip) & !is.na(k_tap)]
w[, ok_wide := !is.na(k_grip) & !is.na(k_tap)]
fwrite(w, file.path(out, "per_person_firth.csv"))
wt <- function(x, lab) { x <- x[is.finite(x)]; t <- wilcox.test(x, mu = 0, exact = FALSE, conf.int = TRUE)
  cat(sprintf("%-55s n=%2d median=%.3f HL est=%.3f [%.3f, %.3f] V=%.0f p=%.4f; positive %d/%d\n", lab, length(x), median(x), t$estimate, t$conf.int[1], t$conf.int[2], t$statistic, t$p.value, sum(x > 0), length(x))) }
cat("\nPaired Wilcoxon signed-rank tests (grip minus tap):\n")
wt(w[ok == TRUE, log(k_grip / k_tap)], "log(k_grip/k_tap), clean fits only")
wt(w[ok_wide == TRUE, log(k_grip / k_tap)], "log(k_grip/k_tap), all with bR>0 (incl. separation)")
wt(w[, bE_grip - bE_tap], "bE grip - tap, all 31 (Firth)")
wt(w[, bR_grip - bR_tap], "bR grip - tap, all 31 (Firth)")
wt(w[ok == TRUE, bE_grip - bE_tap], "bE grip - tap, clean fits only")
cat("NOTE: per-person ratios from 60 trials are noisy; ratios are unstable when bR is near 0.\n")
sink()
## Figures
pv <- pp[bR_tap > 0 & bR_grip > 0]
lim <- range(c(pv$k_tap, pv$k_grip))
pa <- ggplot(pv, aes(k_tap, k_grip)) + geom_abline(linetype = 2, colour = "grey50") + geom_point(size = 2) +
  scale_x_log10(limits = lim) + scale_y_log10(limits = lim) +
  labs(x = "Tap: coins per +10 pp (−βE/βR, log)", y = "Grip: coins per +10 pp (log)",
       title = sprintf("A  Relative valuation (n = %d; %d higher in grip)", nrow(pv), sum(pv$k_grip > pv$k_tap))) + th
pl <- melt(pv[, .(id, tap = k_tap, grip = k_grip)], id.vars = "id", variable.name = "modality", value.name = "k")
pb <- ggplot(pl, aes(modality, k, group = id)) + geom_line(colour = "grey60") + geom_point(aes(colour = modality), size = 2) +
  scale_y_log10() + scale_colour_manual(values = cols, guide = "none") + labs(x = NULL, y = "Coins per +10 pp (log)", title = "B  Paired per person") + th
le <- range(c(pp$bE_tap, pp$bE_grip))
pc <- ggplot(pp, aes(bE_tap, bE_grip)) + geom_abline(linetype = 2, colour = "grey50") + geom_point(size = 2) +
  scale_x_continuous(limits = le) + scale_y_continuous(limits = le) +
  labs(x = "Tap βE (log-odds per 10 pp)", y = "Grip βE", title = sprintf("C  Effort slopes (%d/31 steeper in grip)", sum(pp$bE_grip < pp$bE_tap))) + th
ggsave(file.path(out, "fig6_per_person_glmm.png"), pa + pb + pc + plot_layout(widths = c(1, .6, 1)), width = 13, height = 4.3, dpi = 300)
wf <- w[ok_wide == TRUE & k_tap > 0 & k_grip > 0]
lim2 <- quantile(c(wf$k_tap, wf$k_grip), c(0, 1))
pd <- ggplot(wf, aes(k_tap, k_grip, shape = ok)) + geom_abline(linetype = 2, colour = "grey50") + geom_point(size = 2) +
  scale_shape_manual(values = c(`TRUE` = 16, `FALSE` = 1), labels = c(`TRUE` = "clean fits", `FALSE` = "separation in ≥1 task"), name = NULL) +
  scale_x_log10() + scale_y_log10() + labs(x = "Tap: coins per +10 pp (log)", y = "Grip: coins per +10 pp (log)", title = "Per-person Firth logistic fits (60 trials per task)") +
  th + theme(legend.position = "top")
ggsave(file.path(out, "fig7_per_person_firth.png"), pd, width = 5.5, height = 5, dpi = 300)
