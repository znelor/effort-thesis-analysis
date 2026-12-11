## Figure of an earlier draft (cf. Fig. A.13): grip/tap exchange-rate ratio across the robustness variants (RV2-RV4).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
theme_set(theme_v3())
set.seed(20261009)
## ---------- robustness forest ---------------------------------------------------
r <- fread(analysis_output("exploratory/01_robustness", "robustness_ratio.csv"))
labr <- c(base = "Base model", order_mod = "Order: tap-first group", fatigue_cov = "+ current fatigue (within/between)",
  fatigue_mod = "Fatigue (within) × slopes, at person mean", fatigue_raw_mod = "Raw fatigue × slopes, at sample mean",
  position_cov = "+ trial position & block", position_mod = "Position × slopes, at block midpoint",
  present_cov = "+ reward-first & harder-right", rewardtop_mod = "Display: effort shown first", hardright_mod = "Side: harder option left",
  mvc_mod = "Grip capacity × slopes, at mean", taps_mod = "Tap capacity × slopes, at mean", prevfail_cov = "+ previous-trial failure",
  hand_use_mod = "Grip-heavy activity × slopes, at mean", tap_exp_mod = "Finger-dexterity activity × slopes, at mean",
  sex_mod = "Sex: female", age_mod = "Age × slopes, at mean")
lab1 <- c(order_mod = "Order: grip-first group", rewardtop_mod = "Display: reward shown first", hardright_mod = "Side: harder option right", sex_mod = "Sex: male")
a <- r[, .(base, check, group, label = labr[check], ratio, lo, hi)]
b1 <- r[check %in% names(lab1), .(base, check, group, label = lab1[check], ratio = ratio_at1, lo = lo_at1, hi = hi_at1)]
fp <- rbind(a, b1); lv <- unique(c(rbind(labr[names(labr)], ifelse(names(labr) %in% names(lab1), lab1[names(labr)], NA)))); lv <- lv[!is.na(lv)]
fp[, label := factor(label, rev(lv))]
fp[, excl := lo > 1]
fp[, base := factor(base, c("RV2", "RV3", "RV4"), c("RV2: original RE + task RE", "RV3: + design covariates", "RV4: + task-specific slopes"))]
grpcol <- c("Base" = "black", "1 Task order" = "#D55E00", "2 Fatigue" = "#0072B2", "3 Position/block" = "#009E73",
  "4 Presentation" = "#CC79A7", "5 Capacity" = "#E69F00", "6 Previous failure" = "#56B4E9", "7 Questionnaire" = "grey45")
p44 <- ggplot(fp, aes(ratio, label)) +
  geom_vline(xintercept = 1, linetype = 2, colour = "grey45", linewidth = .35) +
  geom_vline(data = fp[check == "base"], aes(xintercept = ratio), colour = "grey80", linewidth = .5) +
  geom_linerange(aes(xmin = lo, xmax = hi, colour = group), linewidth = .55) +
  geom_point(data = fp[excl == FALSE], aes(colour = group), shape = 21, fill = "white", size = 1.4, stroke = .6) +
  geom_point(data = fp[excl == TRUE], aes(colour = group), shape = 16, size = 1.6, show.legend = FALSE) +
  facet_wrap(~base) + scale_x_log10(breaks = c(.5, 1, 2, 3)) + coord_cartesian(xlim = c(.5, 4)) +
  scale_colour_manual(values = grpcol, breaks = names(grpcol), name = NULL, labels = sub("^[0-9] ", "", names(grpcol))) +
  guides(colour = guide_legend(nrow = 2)) +
  labs(x = expression(italic(k)[grip]/italic(k)[tap]~"(log scale; 95% Wald CI)"), y = NULL) +
  theme(legend.position = "bottom", panel.spacing.x = unit(1, "lines"), axis.text.y = element_text(size = 7))
save2(p44, "robustness_forest", 7.2, 5.0)
