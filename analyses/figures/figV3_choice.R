## Refactored from analysis/16b_fig_choice.R
## v5 Figure: choice summaries per participant (paired, whisker), choice time and changes of mind vs decision conflict
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
save2 <- function(p, name, w, h) save_fig(p, name, w, h, dir = out_dir("v5"))
suppressPackageStartupMessages(library(lmerTest)); pp <- fread(analysis_output("09_choice_behaviour", "choice_pp.csv")); res <- fread(analysis_output("09_choice_behaviour", "choice_summaries.csv"))
vars <- c(p_hard = "P(higher-demand option), %", ch_eff = "Chosen effort level, %", ch_rew = "Chosen reward, coins", d_eff = "Chosen minus unchosen effort, pp",
          d_rew = "Chosen minus unchosen reward, coins", earned = "Coins earned (60 core trials)", rt = "Median choice time, s", com = "Changes of mind, %")
lg <- melt(pp, id.vars = c("id", "mod"), measure.vars = names(vars))
lg[, lab := factor(vars[as.character(variable)], vars)][, modality := factor(mod, c("tap", "grip"))][, xp := as.numeric(modality)]
bs <- lg[, bstats(value), by = .(lab, modality, xp)]; ol <- lg[, .(v = outl(value)), by = .(lab, modality, xp)]
st <- merge(res[, .(lab = factor(measure, vars), p_holm)], lg[, .(top = max(value), rg = diff(range(value))), by = lab], by = "lab")
st[, star := ifelse(p_holm < .05, "*", "")]
pA <- ggplot() + geom_line(data = lg, aes(xp, value, group = id), colour = "grey70", linewidth = .25, alpha = .6) +
  geom_whiskerbox(bs, ol, w = .45) + geom_point(data = bs, aes(xp, mean, colour = modality), size = 1.6, show.legend = FALSE) +
  geom_text(data = st, aes(x = 1.5, y = top + .08 * rg, label = star), size = 4.5, family = FONT) +
  geom_blank(data = st, aes(x = 1.5, y = top + .14 * rg)) +
  facet_wrap(~lab, scales = "free_y", ncol = 4, labeller = label_wrap_gen(24)) +
  scale_fill_manual(values = cols, labels = labsM, name = NULL) + scale_colour_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = 1:2, labels = labsM, limits = c(.5, 2.5)) + labs(x = NULL, y = NULL) +
  theme(strip.text = element_text(size = 7.5))
ct <- fread(analysis_output("09_choice_behaviour", "choice_trials_v5.csv")); ct[, modality := factor(mod, c("tap", "grip"))]
ct[, cbin := cut(conflict, c(-.001, .2, .4, .6, .8, 1), labels = c(.1, .3, .5, .7, .9))][, cb := as.numeric(as.character(cbin))]
rtb <- ct[decision_rt_s > .2 & decision_rt_s < 30, .(v = median(decision_rt_s)), by = .(id, modality, cb)]
rs <- rtb[, .(m = mean(v), lo = mean(v) - qt(.975, .N - 1) * sd(v) / sqrt(.N), hi = mean(v) + qt(.975, .N - 1) * sd(v) / sqrt(.N), n = .N), by = .(modality, cb)]
rs[, xp := cb + ifelse(modality == "tap", -.015, .015)]
pB <- ggplot(rs, aes(xp, m, colour = modality)) + geom_linerange(aes(ymin = lo, ymax = hi), linewidth = .6) + geom_line(linewidth = .5) + geom_point(size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_x_continuous(breaks = seq(.1, .9, .2)) +
  labs(x = "Decision conflict (1 − 2·|p̂ − 0.5|)", y = "Median choice time (s)")
cm <- ct[, .(v = 100 * mean(first_choice_changed), n = .N), by = .(modality, cb)]
cm[, xp := cb + ifelse(modality == "tap", -.015, .015)]
pC <- ggplot(cm, aes(xp, v, colour = modality)) + geom_line(linewidth = .5) + geom_point(aes(size = n)) + scale_size_area(max_size = 2.6, guide = "none") + guides(colour = "none") +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_x_continuous(breaks = seq(.1, .9, .2)) +
  labs(x = "Decision conflict (1 − 2·|p̂ − 0.5|)", y = "Changes of mind (% of trials)")
p <- pA / (pB + pC + plot_layout(guides = "collect")) + plot_layout(heights = c(2.1, 1)) + plot_annotation(tag_levels = "A") &
  theme(plot.tag = element_text(face = "bold", size = 12, family = FONT), legend.position = "top")
save2(p, "figV3_choice_summaries", 7.4, 7.2)
print(rs); print(cm)
