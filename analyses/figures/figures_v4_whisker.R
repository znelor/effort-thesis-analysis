## Refactored from analysis/11_figures_v4_whisker.R
## v4: "whisker" style after M. Szul's notebooks (box-and-whisker distributions per level + side panel of
## model estimates with 95% CI whiskers). Same palette/fonts as v3. Only real data and refits of existing models.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(ggplot2); library(data.table); library(patchwork); library(lme4); library(lmerTest); library(scales)})
 v4 <- out_dir("v4")
FONT <- "Open Sans"; cols <- c(tap = "#0072B2", grip = "#D55E00"); labsM <- c(tap = "Tapping", grip = "Grip")
theme_set(theme_classic(base_size = 9, base_family = FONT) +
  theme(axis.line = element_line(linewidth = .35), axis.ticks = element_line(linewidth = .35), strip.background = element_blank(),
        strip.text = element_text(face = "bold", size = 8.5), legend.position = "top", legend.key.size = unit(.8, "lines"),
        plot.tag = element_text(face = "bold", size = 12), plot.title = element_text(size = 9, hjust = .5)))
tagit <- function(p) p + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2 <- function(p, name, w, h) {
  ggsave(file.path(v4, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)
  ggsave(file.path(v4, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = ragg::agg_png, bg = "white")
}
## Tukey box stats (whiskers to most extreme point within 1.5 IQR), drawn manually so whiskers/caps can be thin black
bstats <- function(v) { q <- quantile(v, c(.25, .5, .75), names = FALSE); i <- q[3] - q[1]
  list(q1 = q[1], med = q[2], q3 = q[3], wlo = min(v[v >= q[1] - 1.5 * i]), whi = max(v[v <= q[3] + 1.5 * i]), mean = mean(v)) }
outl <- function(v) { q <- quantile(v, c(.25, .75), names = FALSE); i <- q[2] - q[1]; v[v < q[1] - 1.5 * i | v > q[2] + 1.5 * i] }
geom_whiskerbox <- function(bs, ol, w, cap = w * .5) list(
  geom_segment(data = bs, aes(x = xp, xend = xp, y = wlo, yend = q1), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp, xend = xp, y = q3, yend = whi), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - cap / 2, xend = xp + cap / 2, y = wlo, yend = wlo), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - cap / 2, xend = xp + cap / 2, y = whi, yend = whi), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_rect(data = bs, aes(xmin = xp - w / 2, xmax = xp + w / 2, ymin = q1, ymax = q3, fill = modality), alpha = .35, colour = NA, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - w / 2, xend = xp + w / 2, y = med, yend = med), colour = "grey10", linewidth = .8, inherit.aes = FALSE),
  geom_point(data = ol, aes(x = xp, y = v, colour = modality), size = .7, inherit.aes = FALSE, show.legend = FALSE))
## estimate panel: coloured points + 95% CI whiskers, dashed zero, nominal p shown as * (p < .05)
est_panel <- function(e, ylab = "Model estimate [95% CI]", title = NULL) {
  ## Szul convention: one colour per term, vertical 95% CI whiskers, dashed zero, '*' for nominal p < .05,
  ## no x axis, small legend inside the lower part of the panel (extra space reserved below the data)
  e <- copy(e); e[, term := factor(term, term)]; e[, star := ifelse(p < .05, "*", "")]; e[, x := seq_len(.N)]
  rg <- diff(range(c(e$lo, e$hi, 0))); top <- max(e$hi, 0) + .08 * rg
  ggplot(e, aes(x, est, colour = term)) + geom_hline(yintercept = 0, linetype = 2, linewidth = .3) +
    geom_linerange(aes(ymin = lo, ymax = hi), linewidth = 1.1) + geom_point(size = 1.9) +
    geom_text(aes(y = top, label = star), colour = "black", size = 4, family = FONT, show.legend = FALSE) +
    scale_colour_manual(values = c("#4D4D4D", "#009E73", "#CC79A7", "#E69F00", "#56B4E9", "#882255", "#999933")[seq_len(nrow(e))], name = NULL) +
    scale_x_continuous(limits = c(.5, nrow(e) + .5)) +
    scale_y_continuous(limits = c(min(e$lo, 0) - .75 * rg, top + .05 * rg)) +
    labs(x = NULL, y = ylab, title = title) +
    theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(), axis.line.x = element_blank(),
          legend.position = "inside", legend.position.inside = c(.5, .02), legend.justification = c(.5, 0),
          legend.text = element_text(size = 6.5), legend.key.size = unit(.55, "lines"), legend.key.spacing.y = unit(0, "pt"),
          legend.background = element_blank())
}
ci_lmer <- function(m, keep, labels) { s <- summary(m)$coefficients; s <- s[keep, , drop = FALSE]
  data.table(term = labels, est = s[, 1], lo = s[, 1] - qt(.975, s[, 3]) * s[, 2], hi = s[, 1] + qt(.975, s[, 3]) * s[, 2], p = s[, 5]) }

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
save2(tagit(pW1a + pW1b + pW1c + plot_layout(widths = c(1.6, 1, .8))), "figW1_effort_ratings", 7.2, 3.1)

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
save2(tagit(pW2a + pW2b + plot_layout(widths = c(3.3, 1.1))), "figW2_fatigue_by_order", 7.2, 3.2)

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
m1 <- readRDS(analysis_output("02_table5_reproduction", "table5_models.rds"))[["M1_historical"]]   # = RV1, interaction parameterisation (Table D1)
s <- summary(m1)$coefficients[c("R", "E", "G", "R:G", "E:G"), ]
e3 <- data.table(term = c("Reward (+1 coin)", "Effort (+10 pp)", "Grip vs tapping", "Reward × grip", "Effort × grip"),
                 est = s[, 1], lo = s[, 1] - 1.96 * s[, 2], hi = s[, 1] + 1.96 * s[, 2], p = s[, 4])
print(e3)
pW3c <- est_panel(e3, ylab = "Log-odds [95% CI]", title = "Binomial GLMM (RV1)")
save2(tagit((pW3a + theme(legend.position = "top")) + (pW3b + theme(legend.position = "none")) + pW3c + plot_layout(widths = c(1.5, 1, .8))), "figW3_choices_glmm", 7.2, 3.2)

## ---------- W4: grip force / target (box-whisker alternative to Fig 4.6A) ----------
gm <- fread(analysis_output("08_fatigue", "grip_force_by_target.csv"))[, .(r = mean(ratio)), by = .(id, target)][, `:=`(modality = "grip", xp = target)]
bs5 <- gm[, bstats(r), by = .(modality, target, xp)]; ol5 <- gm[, .(v = outl(r)), by = .(modality, target, xp)]
pW4 <- ggplot() + geom_hline(yintercept = 1, linetype = 2, linewidth = .3) + geom_whiskerbox(bs5, ol5, w = 4) +
  geom_line(data = bs5, aes(xp, mean), colour = cols[["grip"]], linewidth = .6) + geom_point(data = bs5, aes(xp, mean), colour = cols[["grip"]], size = 1.5) +
  scale_fill_manual(values = cols, guide = "none") + scale_colour_manual(values = cols, guide = "none") +
  scale_y_continuous(trans = "log2", breaks = c(.75, 1, 1.5, 2, 3, 4)) + scale_x_continuous(breaks = seq(10, 80, 10)) +
  labs(x = "Grip target (% of calibrated sustained force)", y = "Mean holding force / target (log scale)")
save2(pW4, "figW4_grip_force", 3.8, 3.1)

## ---------- W4b: execution in the choice phase (grip force + time to criterion), used as thesis Fig 4.8 ----------
gpc <- fread(analysis_output("10_execution", "grip_force_by_target_phase.csv"))[phase == "choice", .(id, target, r = ratio, modality = "grip", xp = target)]
b6 <- gpc[, bstats(r), by = .(modality, target, xp)]; o6 <- gpc[, .(v = outl(r)), by = .(modality, target, xp)]
pA <- ggplot() + geom_hline(yintercept = 1, linetype = 2, linewidth = .3) + geom_whiskerbox(b6, o6, w = 4) +
  geom_line(data = b6, aes(xp, mean), colour = cols[["grip"]], linewidth = .6) + geom_point(data = b6, aes(xp, mean), colour = cols[["grip"]], size = 1.5) +
  scale_fill_manual(values = cols, guide = "none") + scale_colour_manual(values = cols, guide = "none") +
  scale_y_continuous(trans = "log2", breaks = c(.75, 1, 1.5, 2, 3, 4)) + scale_x_continuous(breaks = seq(10, 80, 10)) +
  labs(x = "Grip target (% of calibrated sustained force)", y = "Mean holding force / target (log scale)")
etc <- fread(analysis_output("10_execution", "exec_time_by_target_phase.csv"))[phase == "choice"]
etc[, modality := factor(modality, c("tap", "grip"))][, xp := target + ifelse(modality == "tap", 1.6, -1.6)]
b7 <- etc[, bstats(s), by = .(modality, target, xp)]; o7 <- etc[, .(v = outl(s)), by = .(modality, target, xp)]
pB <- ggplot() + geom_whiskerbox(b7, o7, w = 2.6) +
  geom_line(data = b7, aes(xp, mean, colour = modality), linewidth = .6) + geom_point(data = b7, aes(xp, mean, colour = modality), size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = seq(10, 80, 10)) + scale_y_continuous(limits = c(0, 10.2), breaks = seq(0, 10, 2)) +
  labs(x = "Target (% of calibrated capacity)", y = "Time to criterion (s)")
save2(tagit(pA + pB), "figW4_execution_choice", 7.2, 3.1)
cat("done\n")
