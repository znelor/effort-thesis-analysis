## Refactored from analysis/14b_fig_familiarisation.R
## v5 Figure: familiarisation, subjective vs objective by task (whisker style); asterisks = Holm-corrected grip-tap contrasts (p < .05)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
save2 <- function(p, name, w, h) save_fig(p, name, w, h, dir = out_dir("v5"))
suppressPackageStartupMessages(library(lmerTest)); fa <- fread(analysis_output("07_familiarisation", "fam_trials_v5.csv")); fa[, modality := factor(mod, c("tap", "grip"))]
ct <- fread(analysis_output("07_familiarisation", "fam_contrasts_holm.csv")); ct[, target := as.integer(as.character(tf))]
off <- c(tap = 1.6, grip = -1.6)
wpanel <- function(dd, var, ylab, ref = NULL, outc = NULL, ylim = NULL, abl = FALSE) {
  pm <- dd[, .(v = mean(get(var), na.rm = TRUE)), by = .(upload_id, modality, target)][!is.na(v)]
  pm[, xp := target + off[as.character(modality)]]
  bs <- pm[, bstats(v), by = .(modality, target, xp)]; ol <- pm[, .(v = outl(v)), by = .(modality, target, xp)]
  p <- ggplot()
  if (!is.null(ref)) p <- p + geom_hline(yintercept = ref, linetype = 2, linewidth = .3)
  if (abl) p <- p + geom_abline(linetype = 2, linewidth = .3)
  p <- p + geom_whiskerbox(bs, ol, w = 2.4) + geom_line(data = bs, aes(xp, mean, colour = modality), linewidth = .5) +
    geom_point(data = bs, aes(xp, mean, colour = modality), size = 1.2)
  if (!is.null(outc)) { s <- ct[outcome == outc & p_holm < .05]
    top <- max(c(bs$whi, ol$v)); rg <- diff(range(c(bs$wlo, bs$whi, ol$v)))
    if (nrow(s)) p <- p + annotate("text", x = s$target, y = top + .06 * rg, label = "*", size = 4, family = FONT) }
  p + scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
    scale_x_continuous(breaks = seq(20, 80, 10), limits = c(15, 85)) + labs(x = "Target level (%)", y = ylab) +
    (if (!is.null(ylim)) coord_cartesian(ylim = ylim) else NULL)
}
## A success: participant success rates, mean +- 95% CI
su <- fa[, .(s = 100 * mean(success)), by = .(upload_id, modality, target)]
sm <- su[, .(m = mean(s), lo = mean(s) - qt(.975, .N - 1) * sd(s) / sqrt(.N), hi = pmin(100, mean(s) + qt(.975, .N - 1) * sd(s) / sqrt(.N))), by = .(modality, target)]
sm[, xp := target + off[as.character(modality)]]
pA <- ggplot(sm, aes(xp, m, colour = modality)) + guides(colour = "none") + geom_linerange(aes(ymin = lo, ymax = hi), linewidth = .6) + geom_line(linewidth = .5) + geom_point(size = 1.4) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_x_continuous(breaks = seq(20, 80, 10), limits = c(15, 85)) +
  labs(x = "Target level (%)", y = "Success (% of trials)")
s <- ct[outcome == "success (log-odds)" & p_holm < .05]
fs <- fa[success == TRUE]
pB <- wpanel(fs, "time", "Time to criterion (s)", outc = "log time")
pC <- wpanel(fs, "realised", "Realised intensity\n(% of calibrated capacity)", outc = "realised intensity", abl = TRUE, ref = 100)
pD <- wpanel(fa, "sub_disp", "Rating minus\ndisplayed target (points)", ref = 0, outc = "rating")
pE <- wpanel(fs, "sub_real", "Rating minus\nrealised intensity (points)", ref = 0, outc = "rating - realised")
## F tap rate relative to calibration and grip force/target (raw execution measures)
g <- fs[modality == "grip", .(v = mean(hold_mean_ratio)), by = .(upload_id, target)][, lab := "Grip: force / target"]
t <- fs[modality == "tap", .(v = mean(tap_rate, na.rm = TRUE)), by = .(upload_id, target)][, lab := "Tapping: taps per second"]
pm <- rbind(g[, modality := "grip"], t[, modality := "tap"]); pm[, xp := target]
bs <- pm[, bstats(v), by = .(lab, modality, target, xp)]; ol <- pm[, .(v = outl(v)), by = .(lab, modality, target, xp)]
pF <- ggplot() + geom_hline(data = data.table(lab = "Grip: force / target", y = 1), aes(yintercept = y), linetype = 2, linewidth = .3) +
  geom_whiskerbox(bs, ol, w = 4) + geom_line(data = bs, aes(xp, mean, colour = modality), linewidth = .5) + geom_point(data = bs, aes(xp, mean, colour = modality), size = 1.2) +
  facet_wrap(~lab, scales = "free_y", ncol = 1) + scale_colour_manual(values = cols, labels = labsM, name = NULL, guide = "none") +
  scale_fill_manual(values = cols, labels = labsM, name = NULL, guide = "none") + scale_x_continuous(breaks = seq(20, 80, 20)) + labs(x = "Target level (%)", y = NULL)
p <- (pA + pB + pF) / (pC + pD + pE) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "A") &
  theme(legend.position = "top", plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2(p, "figV1_familiarisation_subj_obj", 7.4, 5.6)
cat("asterisks success (Holm):", nrow(s), "levels (not drawn in A; see text)\n")
