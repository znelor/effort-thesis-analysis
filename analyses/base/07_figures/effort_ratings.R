## Figure of an earlier draft (cf. Figs. 3.4 and A.3): effort ratings during familiarisation (box-whisker by target and repetition; LMM estimates).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
suppressPackageStartupMessages(library(lmerTest))
## ---------- W1: effort ratings (cf. Szul fam_group + fam_slopes) ----------
tr <- prepare_trials()
fa <- tr[trial_kind == "familiarization"]
fa[, target := raw_effort][, tgt10 := (target - 50) / 10][, rep_c := ceiling(trial_index / 7) - 3]
fam1 <- lmer(subjective_effort_rating ~ G * tgt10 + G * rep_c + period + (1 + G * tgt10 | id), fa, control = lmerControl(optimizer = "bobyqa"))
e1 <- ci_lmer(fam1, c("G", "tgt10", "G:tgt10", "rep_c", "G:rep_c", "period"),
              c("Grip vs tapping", "Target (+10 pp)", "Grip × target", "Repetition", "Grip × repetition", "Second block"))
print(e1)
er <- fa[!is.na(subjective_effort_rating), .(r = mean(subjective_effort_rating)), by = .(id, modality, target)]
er[, modality := factor(modality, c("tap", "grip"))]; off <- c(tap = 1.6, grip = -1.6)
er[, xp := target + off[as.character(modality)]]
bs <- er[, bstats(r), by = .(modality, target, xp)]; ol <- er[, .(v = outl(r)), by = .(modality, target, xp)]
pW1a <- ggplot() + geom_abline(linetype = 2, linewidth = .3) + geom_whiskerbox(bs, ol, w = 2.4) +
  geom_line(data = bs, aes(xp, mean, colour = modality), linewidth = .6) + geom_point(data = bs, aes(xp, mean, colour = modality), size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = seq(20, 80, 10), limits = c(15, 85)) + scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 20)) +
  labs(x = "Target level (% of calibrated capacity)", y = "Effort rating (1–100)")
sl <- er[, .(slope = coef(lm(r ~ target))[2]), by = .(id, modality)]
slw <- dcast(sl, id ~ modality, value.var = "slope")
cat("Per-person rating slopes (points per pp): grip > tap in", slw[, sum(grip > tap)], "of", nrow(slw),
    "; median tap", round(median(slw$tap), 2), "grip", round(median(slw$grip), 2), "\n")
lims <- range(c(slw$tap, slw$grip)) + c(-.05, .05)
pW1b <- ggplot(slw, aes(tap, grip)) + geom_abline(linetype = 2, linewidth = .3) +
  geom_point(shape = 21, fill = "grey35", colour = "white", size = 2, stroke = .3) + coord_equal(xlim = lims, ylim = lims) +
  labs(x = "Rating slope, tapping\n(points per pp)", y = "Rating slope, grip\n(points per pp)")
pW1c <- est_panel(e1, title = "Linear mixed model")
save2(tagit(pW1a + pW1b + pW1c + plot_layout(widths = c(1.6, 1, .8))), "effort_ratings", 7.2, 3.1)
