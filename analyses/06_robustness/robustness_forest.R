## Refactored from analysis/09_robustness_forest.R
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(data.table); library(ggplot2)})

r <- fread(file.path(out, "robustness_ratio.csv"))
lab <- c(base = "Base model", order_mod = "Order: tap-first group", fatigue_cov = "+ current fatigue (within/between)",
         fatigue_mod = "Fatigue (within) x slopes, at person mean", fatigue_raw_mod = "Raw fatigue x slopes, at sample mean",
         position_cov = "+ trial position & block", position_mod = "Position x slopes, at block midpoint",
         present_cov = "+ reward-first & harder-right", rewardtop_mod = "Display: effort shown first", hardright_mod = "Side: harder option left",
         mvc_mod = "Grip MVC x slopes, at mean", taps_mod = "Tap capacity x slopes, at mean", prevfail_cov = "+ previous-trial failure",
         hand_use_mod = "Grip-heavy activity x slopes, at mean", tap_exp_mod = "Finger-dexterity activity x slopes, at mean",
         sex_mod = "Sex: female", age_mod = "Age x slopes, at mean")
lab1 <- c(order_mod = "Order: grip-first group", rewardtop_mod = "Display: reward shown first", hardright_mod = "Side: harder option right", sex_mod = "Sex: male")
a <- r[, .(base, check, group, label = lab[check], ratio, lo, hi)]
b <- r[check %in% names(lab1), .(base, check, group, label = lab1[check], ratio = ratio_at1, lo = lo_at1, hi = hi_at1)]
p <- rbind(a, b); lv <- unique(c(rbind(lab[names(lab)], ifelse(names(lab) %in% names(lab1), lab1[names(lab)], NA)))); lv <- lv[!is.na(lv)]
p[, label := factor(label, rev(lv))]
p[, base := factor(base, c("RV2", "RV3", "RV4"), c("RV2: hist. RE + modality RE", "RV3: + structure covariates", "RV4: + modality-specific slopes"))]
g <- ggplot(p, aes(ratio, label)) + geom_vline(xintercept = 1, linetype = 2, colour = "grey50") +
  geom_vline(data = p[check == "base"], aes(xintercept = ratio), colour = "grey80") +
  geom_pointrange(aes(xmin = lo, xmax = hi, colour = group), size = .25) + facet_wrap(~base) +
  scale_x_log10(breaks = c(.5, .75, 1, 1.5, 2, 3)) + coord_cartesian(xlim = c(.5, 4)) +
  scale_colour_manual(values = c("Base" = "black", "1 Task order" = "#D55E00", "2 Fatigue" = "#0072B2", "3 Position/block" = "#009E73",
    "4 Presentation" = "#CC79A7", "5 Capacity" = "#E69F00", "6 Previous failure" = "#56B4E9", "7 Questionnaire" = "grey40"), name = NULL) +
  labs(x = "Grip/tap relative valuation ratio  k_grip / k_tap  (log scale, 95% Wald CI, delta method)", y = NULL,
       title = "Robustness of the grip/tap effort-cost ratio (exploratory; no multiplicity correction)") +
  theme_bw(base_size = 10) + theme(legend.position = "bottom", panel.grid.minor = element_blank())
ggsave(file.path(out, "fig8_robustness_forest.png"), g, width = 12, height = 6.5, dpi = 300)
tab <- r[, .(base, check, ratio = round(ratio, 2), CI = sprintf("[%.2f, %.2f]", lo, hi), p = signif(p_ratio, 2),
             ratio_level1_or_plus1SD = round(ratio_at1, 2), CI1 = ifelse(is.na(lo_at1), "", sprintf("[%.2f, %.2f]", lo_at1, hi_at1)),
             mod_log_ratio = round(mod_logratio, 3), p_mod_ratio = signif(p_mod_ratio, 2), mod_EG = round(mod_EG, 3), p_mod_EG = signif(p_mod_EG, 2),
             cov_effects, singular, AIC = round(AIC, 1))]
fwrite(tab, file.path(out, "robustness_table.csv"))
print(tab[check %in% c("order_mod","sex_mod","rewardtop_mod","hardright_mod"), .(base, check, ratio, CI, ratio_level1_or_plus1SD, CI1, p_mod_ratio, mod_EG, p_mod_EG)])
