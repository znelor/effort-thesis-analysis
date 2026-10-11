## Refactored from analysis/15b_fig_fatigue.R
## v5 Figure: fatigue relative to own minimum, elapsed time, transitions, split-model contrasts
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
save2 <- function(p, name, w, h) save_fig(p, name, w, h, dir = out_dir("v5"))
suppressPackageStartupMessages(library(lmerTest)); suppressPackageStartupMessages(library(emmeans))
emm_options(lmer.df = "satterthwaite", lmerTest.limit = 5000)
f <- fread(analysis_output("08_fatigue", "fatigue_v5.csv")); f[, modality := factor(modality, c("tap", "grip"))][, task_order := factor(task_order, c("tap_first", "grip_first"))][, id := factor(id)]
f[, phase := factor(phase, c("familiarisation", "choice"))]
ol_lab <- c(tap_first = "Tap first (n = 18)", grip_first = "Grip first (n = 13)")
f[, order_lab := factor(ol_lab[as.character(task_order)], ol_lab)]
f[, xp := prompt_all]
bs <- f[, bstats(rel), by = .(order_lab, modality, xp)]; ol <- f[, .(v = outl(rel)), by = .(order_lab, modality, xp)]
pA <- ggplot() + annotate("rect", xmin = c(.5, 11.5), xmax = c(3.5, 14.5), ymin = -Inf, ymax = Inf, fill = "grey93") + geom_vline(xintercept = 11.5, colour = "grey40", linewidth = .3) +
  geom_whiskerbox(bs, ol, w = .6) + geom_line(data = bs, aes(xp, mean, colour = modality, group = modality), linewidth = .5) + geom_point(data = bs, aes(xp, mean, colour = modality), size = 1) +
  facet_wrap(~order_lab) + scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = c(1, 4, 8, 11, 15, 19, 22)) + labs(x = "Fatigue report (1–3 and 12–14 familiarisation)", y = "Fatigue minus own lowest report")
## B: absolute fatigue against elapsed time (participant trajectories + mean per report at mean time)
mt <- f[, .(t = mean(elapsed), m = mean(fatigue)), by = .(order_lab, modality, prompt_all)]
pB <- ggplot() + geom_line(data = f, aes(elapsed, fatigue, group = interaction(id, modality), colour = modality), alpha = .15, linewidth = .3) +
  geom_line(data = mt, aes(t, m, colour = modality, group = modality), linewidth = .7) + geom_point(data = mt, aes(t, m, colour = modality), size = 1) +
  facet_wrap(~order_lab) + scale_colour_manual(values = cols, labels = labsM, name = NULL, guide = "none") +
  labs(x = "Minutes since start of the run", y = "Reported fatigue (1–100)")
## C: change at transitions
tc <- fread(analysis_output("08_fatigue", "fatigue_transitions.csv")); tc[, task_order := factor(task_order, c("tap_first", "grip_first"))]
tc[, tr := factor(transition, c("fam->choice, block 1", "task switch", "fam->choice, block 2"), c("Familiarisation→\nchoice, block 1", "Task switch", "Familiarisation→\nchoice, block 2"))]
tc[, xp := as.numeric(tr) + ifelse(task_order == "tap_first", -.17, .17)]; tc[, modality := task_order]
bsc <- tc[, bstats(change), by = .(modality, tr, xp)]; olc <- tc[, .(v = outl(change)), by = .(modality, tr, xp)]
occ <- c(tap_first = "grey55", grip_first = "grey15")
pC <- ggplot() + geom_hline(yintercept = 0, linetype = 2, linewidth = .3) + geom_whiskerbox(bsc, olc, w = .28) +
  geom_point(data = bsc, aes(xp, mean, colour = modality), size = 1.4) +
  annotate("text", x = 2.17, y = max(tc$change) + 6, label = "*", size = 4, family = FONT) +
  scale_fill_manual(values = occ, labels = ol_lab, name = NULL) + scale_colour_manual(values = occ, labels = ol_lab, name = NULL) +
  scale_x_continuous(breaks = 1:3, labels = levels(tc$tr)) + labs(x = NULL, y = "Change in fatigue (points)") +
  theme(legend.position = "inside", legend.position.inside = c(.5, .02), legend.justification = c(.5, 0), legend.direction = "horizontal", legend.text = element_text(size = 6.5))
## D: grip - tap contrasts by order x phase from split model (Holm over 4)
m <- readRDS(analysis_output("08_fatigue", "fatigue_models.rds"))$m_sp
ct <- as.data.table(data.frame(unclass(summary(contrast(emmeans(m, ~ modality | task_order * phase, data = as.data.frame(f)), "revpairwise", by = c("task_order", "phase")), infer = TRUE, adjust = "none"))))
ct[, p := p.adjust(p.value, "holm")]
ct[, term := paste0(ifelse(task_order == "tap_first", "Tap first", "Grip first"), ", ", ifelse(phase == "familiarisation", "familiarisation", "choice"))]
ct <- ct[order(-as.integer(task_order == "tap_first"), phase)]
pD <- est_panel(ct[, .(term, est = estimate, lo = lower.CL, hi = upper.CL, p)], ylab = "Grip minus tapping [95% CI] (points)", title = "Split model")
p <- (pA | pD) / (pB | pC) + plot_layout(widths = c(2.6, 1.1)) + plot_annotation(tag_levels = "A") &
  theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2(p, "figV2_fatigue_relative_timing", 7.6, 6.2)
print(ct[, .(term, estimate, lower.CL, upper.CL, p)])
