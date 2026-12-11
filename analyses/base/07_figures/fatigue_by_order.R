## Figure of an earlier draft (cf. Fig. A.6): reported fatigue across the session by task order (LMM estimates).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
suppressPackageStartupMessages(library(lmerTest))
## ---------- W2: fatigue by order (cf. Szul fatigue_group) ----------
f <- prepare_fatigue(as_factors = FALSE)
f[, id := factor(id)][, task_order := factor(task_order, c("tap_first", "grip_first"))][, modality := factor(modality, c("tap", "grip"))]
fm1 <- lmer(fatigue ~ modality * task_order + scale(prompt_block, scale = FALSE) + (1 + G | id), f)
e2 <- ci_lmer(fm1, c("modalitygrip", "task_ordergrip_first", "scale(prompt_block, scale = FALSE)", "modalitygrip:task_ordergrip_first"),
              c("Grip vs tapping (tap-first)", "Grip-first vs tap-first (tapping)", "Report in block (+1)", "Grip × grip-first"))
print(e2)
f[, order_lab := factor(ifelse(task_order == "tap_first", "Tap first (n = 18)", "Grip first (n = 13)"), c("Tap first (n = 18)", "Grip first (n = 13)"))]
base <- unique(f[, .(id, order_lab, fatigue = base_fatigue)])[, `:=`(prompt_all = 0L, modality = "base")]
fl <- rbind(f[, .(id, order_lab, prompt_all, modality = as.character(modality), fatigue)], base)
fl[, xp := prompt_all]
bs2 <- fl[, bstats(fatigue), by = .(order_lab, modality, xp)]; ol2 <- fl[, .(v = outl(fatigue)), by = .(order_lab, modality, xp)]
pW2a <- ggplot() + annotate("rect", xmin = c(.5, 11.5), xmax = c(3.5, 14.5), ymin = -Inf, ymax = Inf, fill = "grey93") + geom_vline(xintercept = 11.5, colour = "grey40", linewidth = .3) +
  geom_whiskerbox(bs2, ol2, w = .6) +
  geom_line(data = bs2[modality != "base"], aes(xp, mean, colour = modality, group = modality), linewidth = .6) +
  geom_point(data = bs2, aes(xp, mean, colour = modality), size = 1.2) + facet_wrap(~order_lab) +
  scale_colour_manual(values = c(cols, base = "grey30"), breaks = c("tap", "grip"), labels = labsM, name = NULL) +
  scale_fill_manual(values = c(cols, base = "grey50"), breaks = c("tap", "grip"), labels = labsM, name = NULL) +
  scale_x_continuous(breaks = c(0, 1, 4, 8, 11, 15, 19, 22), labels = c("B", 1, 4, 8, 11, 15, 19, 22)) +
  scale_y_continuous(limits = c(0, 100)) +
  labs(x = "Fatigue report (B = baseline; 1–3 and 12–14 familiarisation)", y = "Reported fatigue (1–100)") +
  theme()
pW2b <- est_panel(e2, ylab = "Estimate [95% CI] (points)", title = "Linear mixed model")
save2(tagit(pW2a + pW2b + plot_layout(widths = c(3.3, 1.1))), "fatigue_by_order", 7.2, 3.2)
