## Refactored from analysis/18b_fig_capacity.R
## v5 Figure: absolute capacity, sex, and person-level correlations
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
save2 <- function(p, name, w, h) save_fig(p, name, w, h, dir = out_dir("v5"))
suppressPackageStartupMessages(library(lmerTest)); o <- fread(analysis_output("12_capacity_anthropometrics", "person_level_v5.csv")); cr <- fread(analysis_output("12_capacity_anthropometrics", "capacity_correlations.csv"))

cal <- dcast(load_table("calibration"), upload_id ~ measure, value.var = "value")
q <- load_table("questionnaire")[section == "baseline" & item == "sex", .(upload_id, sex = value)]
cal <- merge(cal, q, by = "upload_id")
lg <- melt(cal[, .(upload_id, sex, `Peak grip (MVC), raw units ×1000` = mvc_force_units / 1000, `Sustained grip capacity, raw units ×1000` = sustained_grip_force_units / 1000,
                   `Tapping capacity, taps per 10 s` = tap_response_vigor_taps)], id.vars = c("upload_id", "sex"))
lg[, modality := factor(sex, c("female", "male"))][, xp := as.numeric(modality)]
bs <- lg[, bstats(value), by = .(variable, modality, xp)]; ol <- lg[, .(v = outl(value)), by = .(variable, modality, xp)]
sc <- c(female = "#CC79A7", male = "#009E73")
pA <- ggplot() + geom_whiskerbox(bs, ol, w = .5) + geom_jitter(data = lg, aes(xp, value, colour = modality), width = .08, height = 0, size = .8, alpha = .7) +
  geom_point(data = bs, aes(xp, mean), shape = 23, fill = "white", size = 1.6) +
  facet_wrap(~variable, scales = "free_y", labeller = label_wrap_gen(22)) + scale_fill_manual(values = sc, name = NULL, labels = c("Female (n = 21)", "Male (n = 10)")) +
  scale_colour_manual(values = sc, guide = "none") + scale_x_continuous(breaks = 1:2, labels = c("Female", "Male"), limits = c(.5, 2.5)) + labs(x = NULL, y = NULL) +
  theme(strip.text = element_text(size = 7.5), legend.position = "none")
cr[, pred := factor(pred, unique(pred))][, outcome := factor(outcome, rev(unique(outcome)))]
cr[, lab := sprintf("%.2f%s", rho, ifelse(p_holm < .05, "*", ifelse(p < .05, "†", "")))]
pB <- ggplot(cr, aes(pred, outcome, fill = rho)) + geom_tile(colour = "white") + geom_text(aes(label = lab), size = 2.3, family = FONT) +
  scale_fill_gradient2(low = "#0072B2", mid = "white", high = "#D55E00", limits = c(-.6, .6), name = "Spearman ρ") +
  scale_x_discrete(labels = function(x) gsub(" \\(", "\n(", x)) + labs(x = NULL, y = NULL) +
  theme(axis.text.x = element_text(angle = 35, hjust = 1, size = 7), axis.text.y = element_text(size = 7), legend.position = "right", axis.line = element_blank(), axis.ticks = element_blank())
ov <- o[!is.na(log_ratio)]
pC <- ggplot(ov, aes(exp(log_gcap) / 1000, exp(log_ratio))) + geom_hline(yintercept = 1, linetype = 2, linewidth = .3) +
  geom_point(aes(colour = factor(male, 0:1, c("female", "male"))), size = 1.8) + scale_colour_manual(values = sc, name = NULL, labels = c("Female", "Male")) +
  scale_x_log10() + scale_y_log10() + labs(x = "Sustained grip capacity (raw units ×1000, log)", y = "k grip / k tap (log)") + theme(legend.position = "inside", legend.position.inside = c(.18, .9))
p <- (pA / (pC | pB + plot_layout())) + plot_layout(heights = c(1, 1.3)) + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
p <- pA / (pC + pB + plot_layout(widths = c(1, 1.6))) + plot_layout(heights = c(1, 1.35)) + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2(p, "figV5_capacity_person", 7.6, 6.4)
