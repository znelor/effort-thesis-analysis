## Figure of an earlier draft (cf. Fig. 3.2): participant-level choices by effort and reward level; RV1 fixed effects (interaction parameterisation).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
suppressPackageStartupMessages(library(lmerTest))
## ---------- W3: choices + GLMM whiskers (cf. Szul GLMM_accuracy layout) ----------
d <- core_trials(); d[, modality := factor(modality, c("tap", "grip"))]
pe <- d[, .(p = mean(y)), by = .(id, modality, E10 = extra_effort_pct)]
pe[, xp := E10 + ifelse(modality == "tap", 1.6, -1.6)]
bs3 <- pe[, bstats(p), by = .(modality, E10, xp)]; ol3 <- pe[, .(v = outl(p)), by = .(modality, E10, xp)]
pW3a <- ggplot() + geom_line(data = pe, aes(E10, p, group = interaction(id, modality), colour = modality), alpha = .12, linewidth = .3) +
  geom_whiskerbox(bs3, ol3, w = 2.6) +
  geom_line(data = bs3, aes(xp, mean, colour = modality), linewidth = .6) + geom_point(data = bs3, aes(xp, mean, colour = modality), size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_y_continuous(labels = percent, limits = c(0, 1)) + scale_x_continuous(breaks = seq(20, 60, 10)) +
  labs(x = "Additional effort of the higher-demand option (pp)", y = "Higher-demand choices\n(per participant, all reward levels)")
pr <- d[, .(p = mean(y)), by = .(id, modality, R = extra_reward)]
pr[, xp := R + ifelse(modality == "tap", .09, -.09)]
bs4 <- pr[, bstats(p), by = .(modality, R, xp)]; ol4 <- pr[, .(v = outl(p)), by = .(modality, R, xp)]
pW3b <- ggplot() + geom_line(data = pr, aes(R, p, group = interaction(id, modality), colour = modality), alpha = .12, linewidth = .3) +
  geom_whiskerbox(bs4, ol4, w = .14) +
  geom_line(data = bs4, aes(xp, mean, colour = modality), linewidth = .6) + geom_point(data = bs4, aes(xp, mean, colour = modality), size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_y_continuous(labels = percent, limits = c(0, 1)) + scale_x_continuous(breaks = 1:3) +
  labs(x = "Additional reward (coins)", y = NULL)
a1 <- fread(analysis_output("base/05_effort_slope_difference", "rv1_interaction_parameterisation.csv"))[-1]   # RV1, interaction parameterisation
e3 <- data.table(term = c("Reward (+1 coin)", "Effort (+10 pp)", "Grip vs tapping", "Reward × grip", "Effort × grip"),
                 est = a1$est, lo = a1$lo, hi = a1$hi, p = a1$p)
print(e3)
pW3c <- est_panel(e3, ylab = "Log-odds [95% CI]", title = "Binomial GLMM (RV1)")
save2(tagit((pW3a + theme(legend.position = "top")) + (pW3b + theme(legend.position = "none")) + pW3c + plot_layout(widths = c(1.5, 1, .8))), "choices_glmm", 7.2, 3.2)
