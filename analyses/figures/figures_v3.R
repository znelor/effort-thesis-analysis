## Refactored from analysis/10_figures_v3.R
## v3 figures: unified publication style (Hauser-lab / Dignath-style conventions)
## Uses only existing data and model outputs in out/. Writes PDF (cairo) + 300 dpi PNG (ragg) to out/v3/.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(ggplot2); library(data.table); library(patchwork); library(ggdist); library(lme4); library(scales)})
set.seed(20261009)
 v3 <- out_dir("v3")
FONT <- "Open Sans"
cols  <- c(tap = "#0072B2", grip = "#D55E00")          # Okabe-Ito blue / vermillion, used in every figure
labsM <- c(tap = "Tapping", grip = "Grip")
th <- theme_classic(base_size = 9, base_family = FONT) +
  theme(axis.line = element_line(linewidth = .35), axis.ticks = element_line(linewidth = .35),
        axis.text = element_text(colour = "grey15"), strip.background = element_blank(),
        strip.text = element_text(face = "bold", size = 8.5), legend.position = "top",
        legend.key.size = unit(.8, "lines"), legend.margin = margin(0, 0, 0, 0),
        plot.tag = element_text(face = "bold", size = 12), plot.title = element_text(size = 9, face = "plain"),
        panel.grid = element_blank())
theme_set(th)
tagit <- function(p) p + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2 <- function(p, name, w, h) {
  ggsave(file.path(v3, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)
  ggsave(file.path(v3, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = ragg::agg_png, bg = "white")
}
tci <- function(x) { x <- x[is.finite(x)]; n <- length(x); m <- mean(x); h <- qt(.975, n - 1) * sd(x) / sqrt(n); list(m = m, lo = m - h, hi = m + h, n = n) }
bootci <- function(x, B = 5000) { x <- x[is.finite(x)]; b <- replicate(B, mean(sample(x, replace = TRUE))); list(m = mean(x), lo = quantile(b, .025), hi = quantile(b, .975)) }

d <- core_trials()
d[, modality := factor(modality, c("tap", "grip"))]

## ---------- Fig 4.1: choices -------------------------------------------------------------
pp <- d[, .(p = mean(y)), by = .(id, modality)]
pw <- dcast(pp, id ~ modality, value.var = "p"); pw[, diff := grip - tap]
bt <- bootci(pw$diff * 100)
cat(sprintf("Choice diff grip-tap: %.1f pp boot [%.1f, %.1f]; fewer in grip %d, more %d, equal %d\n",
            bt$m, bt$lo, bt$hi, sum(pw$diff < 0), sum(pw$diff > 0), sum(pw$diff == 0)))
pp[, x := as.numeric(modality)]
pp[, xj := x + ifelse(modality == "tap", .12, -.12) + runif(.N, -.03, .03)]
sm <- pp[, tci(p), by = .(modality, x)]
rain <- function(dat, yvar, ylab, ylim = NULL, sm, slab_scale = .55) {
  ggplot(dat, aes(x = x)) +
    stat_slab(data = dat[modality == "tap"], aes(y = .data[[yvar]]), side = "left", fill = cols["tap"], alpha = .55, scale = slab_scale, position = position_nudge(x = -.05)) +
    stat_slab(data = dat[modality == "grip"], aes(y = .data[[yvar]]), side = "right", fill = cols["grip"], alpha = .55, scale = slab_scale, position = position_nudge(x = .05)) +
    geom_line(aes(x = xj, y = .data[[yvar]], group = id), colour = "grey70", linewidth = .25) +
    geom_point(aes(x = xj, y = .data[[yvar]], colour = modality), size = 1.1, alpha = .75, show.legend = FALSE) +
    geom_pointrange(data = sm, aes(x = x + ifelse(modality == "tap", .3, -.3), y = m, ymin = lo, ymax = hi), colour = "black", size = .3, linewidth = .6) +
    scale_colour_manual(values = cols) + scale_x_continuous(breaks = 1:2, labels = labsM, expand = expansion(add = .55)) +
    labs(x = NULL, y = ylab)
}
p41a <- rain(pp, "p", "Higher-demand choices\n(proportion per participant)", sm = sm) + scale_y_continuous(labels = percent, breaks = seq(0, 1, .25)) + coord_cartesian(ylim = c(0, 1))
## choice curves: RV2 fixed-effect predictions with 95% CI + faint per-person conditional predictions + binned data
m2 <- readRDS(analysis_output("03_exchange_rate", "relval_models.rds"))[["RV2_hist_plus_modRE"]]
grid <- CJ(modality = c("tap", "grip"), R = 1:3, E = seq(2, 6, by = .05))
grid[, `:=`(tap = as.numeric(modality == "tap"), grip = as.numeric(modality == "grip"))]
grid[, `:=`(R_t = R * tap, R_g = R * grip, E_t = E * tap, E_g = E * grip, G = grip)]
X <- as.matrix(grid[, .(tap, grip, R_t, R_g, E_t, E_g)]); b <- fixef(m2)[colnames(X)]; V <- as.matrix(vcov(m2))[colnames(X), colnames(X)]
grid[, eta := as.vector(X %*% b)][, se := sqrt(rowSums((X %*% V) * X))]
## population-averaged curve: mean over participants of conditional predictions; band = 95% quantiles over
## 1000 draws of the fixed effects from their estimated sampling distribution (conditional modes held fixed)
pa <- CJ(id = levels(d$id), modality = c("tap", "grip"), R = 1:3, E = seq(2, 6, by = .1))
pa[, `:=`(tap = as.numeric(modality == "tap"), grip = as.numeric(modality == "grip"))]
pa[, `:=`(R_t = R * tap, R_g = R * grip, E_t = E * tap, E_g = E * grip, G = grip)][, id := factor(id, levels(d$id))]
pa[, re := predict(m2, newdata = pa, re.form = NULL) - predict(m2, newdata = pa, re.form = NA)]
Xa <- as.matrix(pa[, .(tap, grip, R_t, R_g, E_t, E_g)])
draws <- MASS::mvrnorm(1000, b, V)
cellg <- interaction(pa$modality, pa$R, pa$E, drop = TRUE)
P <- plogis(Xa %*% t(draws) + pa$re)
Pm <- rowsum(P, cellg) / as.vector(table(cellg))
key <- unique(pa[, .(modality, R, E, cell = interaction(modality, R, E, drop = TRUE))])
fitv <- as.vector(rowsum(plogis(as.vector(Xa %*% b) + pa$re), cellg) / as.vector(table(cellg))); names(fitv) <- rownames(Pm)
key <- key[match(rownames(Pm), as.character(cell))]
key[, fit := fitv[as.character(cell)]]
key[, `:=`(lo = apply(Pm, 1, quantile, .025), hi = apply(Pm, 1, quantile, .975))]
grid <- key[, .(modality, R, E, fit, lo, hi)]
ids <- levels(d$id); pg <- CJ(id = ids, modality = c("tap", "grip"), R = 1:3, E = seq(2, 6, by = .25))
pg[, `:=`(tap = as.numeric(modality == "tap"), grip = as.numeric(modality == "grip"))]
pg[, `:=`(R_t = R * tap, R_g = R * grip, E_t = E * tap, E_g = E * grip, G = grip)]
pg[, id := factor(id, levels(d$id))]
pg[, fit := predict(m2, newdata = pg, type = "response", re.form = NULL)]
obs <- d[, .(p = mean(y)), by = .(id, modality, R, E)][, tci(p), by = .(modality, R, E)]
rl <- function(x) factor(paste0("+", x, ifelse(x == 1, " coin", " coins")), paste0("+", 1:3, c(" coin", " coins", " coins")))
for (z in list(grid, pg, obs)) z[, `:=`(rlab = rl(R), modality = factor(modality, c("tap", "grip")))]
p41b <- ggplot(grid, aes(E * 10, fit, colour = modality, fill = modality)) +
  geom_line(data = pg, aes(group = interaction(id, modality)), alpha = .12, linewidth = .25) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .22, colour = NA) + geom_line(linewidth = .8) +
  geom_pointrange(data = obs, aes(y = m, ymin = lo, ymax = hi), position = position_dodge(width = 3), size = .22, linewidth = .45, shape = 21, fill = "white", stroke = .7) +
  facet_wrap(~rlab) + scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_y_continuous(labels = percent, limits = c(0, 1)) + scale_x_continuous(breaks = seq(20, 60, 10)) +
  labs(x = "Additional effort of the higher-demand option (pp of capacity)", y = "P(higher-demand choice)")
save2(tagit(p41a + p41b + plot_layout(widths = c(1, 2.6))), "fig4_1_choices", 7.2, 3.0)

## ---------- Fig 4.2: exchange rates ------------------------------------------------------
rv <- fread(analysis_output("03_exchange_rate", "relative_valuation_by_model.csv"))
rv[, M := sub("_.*", "", model)][, M := factor(M, rev(M))][, sing := ifelse(singular, " (singular)", "")]
rv[, Mlab := factor(paste0(M, sing), rev(paste0(M, sing)))]
kl <- rbind(rv[, .(Mlab, modality = "tap", k = k_tap, lo = k_tap_lo, hi = k_tap_hi)], rv[, .(Mlab, modality = "grip", k = k_grip, lo = k_grip_lo, hi = k_grip_hi)])
kl[, modality := factor(modality, c("tap", "grip"))]
p42a <- ggplot(kl, aes(k, Mlab, colour = modality)) +
  geom_pointrange(aes(xmin = lo, xmax = hi), position = position_dodge(width = .55), size = .25, linewidth = .6) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_x_continuous(limits = c(0, NA)) +
  labs(x = expression(italic(k)~"(coins per +10 pp effort)"), y = NULL)
bs <- rbind(fread(analysis_output("04_bootstrap", "bootstrap_RV2.csv"))[, M := "RV2"], fread(analysis_output("04_bootstrap", "bootstrap_RV4.csv"))[, M := "RV4"])
bs <- bs[is.finite(ratio) & ratio > 0]
bs[, Mlab := factor(rv$Mlab[match(M, rv$M)], levels(rv$Mlab))]
p42b <- ggplot(rv, aes(ratio_grip_tap, Mlab)) + geom_vline(xintercept = 1, linetype = 2, colour = "grey45", linewidth = .35) +
  stat_slab(data = bs, aes(x = ratio, y = Mlab), fill = "grey55", alpha = .45, scale = .5, position = position_nudge(y = .1), normalize = "groups") +
  geom_pointrange(aes(xmin = ratio_lo, xmax = ratio_hi), size = .28, linewidth = .7) +
  scale_x_log10(breaks = c(.75, 1, 1.5, 2, 3)) + scale_y_discrete(limits = levels(rv$Mlab)) + coord_cartesian(xlim = c(.65, 3.6)) +
  labs(x = expression(italic(k)[grip]/italic(k)[tap]~"(log scale)"), y = NULL) + theme(axis.text.y = element_blank())
pk <- fread(analysis_output("05_per_person", "per_person_glmm_conditional.csv"))
cat(sprintf("Per-person k (RV5 structure): higher in grip %d/%d (bR_grip>0: %d); median tap %.2f grip %.2f\n",
            pk[, sum(k_grip > k_tap & bR_grip > 0)], nrow(pk), pk[, sum(bR_grip > 0)], pk[, median(k_tap)], pk[bR_grip > 0, median(k_grip)]))
pkl <- melt(pk[bR_grip > 0 & bR_tap > 0, .(id, tap = k_tap, grip = k_grip)], id.vars = "id", variable.name = "modality", value.name = "k")
pkl[, modality := factor(modality, c("tap", "grip"))][, x := as.numeric(modality)]
pkl[, xj := x + ifelse(modality == "tap", .12, -.12) + runif(.N, -.03, .03)]
pkl[, lk := log10(k)]
smk <- pkl[, .(m = median(lk), lo = quantile(lk, .25), hi = quantile(lk, .75)), by = .(modality, x)]
p42c <- rain(pkl, "lk", expression("Conditional"~italic(k)~"per participant"), sm = smk) +
  scale_y_continuous(breaks = log10(c(.1, .2, .5, 1, 2, 5)), labels = c(.1, .2, .5, 1, 2, 5))
save2(tagit((p42a | p42b | p42c) + plot_layout(widths = c(1.25, 1, .9))), "fig4_2_exchange_rate", 7.2, 3.1)

## ---------- Fig 4.3: effort-slope difference ---------------------------------------------
t5 <- fread(analysis_output("02_table5_reproduction", "table5_reproduction.csv"))
lab <- c("M1 (= RV1)", "M2 (= RV2)", "M3 (= RV3)", "M4 (= RV4)")
t5[, spec := factor(lab, rev(lab))][, source := "Reanalysis"]
dr <- data.table(spec = factor(lab, rev(lab)), beta_EG = c(-.174, -.149, -.121, -.134), lo = c(-.310, -.299, -.286, -.365), hi = c(-.037, .002, .043, .097), source = "Original draft")
pd <- rbind(t5[, .(spec, beta_EG, lo, hi, source)], dr); pd[, source := factor(source, c("Original draft", "Reanalysis"))]
bse <- bs[, .(EG, spec = factor(ifelse(M == "RV2", lab[2], lab[4]), rev(lab)))]
p43 <- ggplot(pd, aes(beta_EG, spec)) + geom_vline(xintercept = 0, linetype = 2, colour = "grey45", linewidth = .35) +
  geom_pointrange(aes(xmin = lo, xmax = hi, colour = source, shape = source), position = position_dodge(width = .45), size = .3, linewidth = .7) +
  scale_colour_manual(values = c("Original draft" = "grey60", "Reanalysis" = "black"), name = NULL) +
  scale_shape_manual(values = c("Original draft" = 1, "Reanalysis" = 16), name = NULL) +
  scale_y_discrete(limits = levels(pd$spec)) +
  labs(x = "Effort-slope difference, grip − tapping (log-odds per 10 pp)", y = NULL)
save2(p43, "fig4_3_effort_slope_difference", 5.2, 2.8)

## ---------- Fig 4.4: robustness forest ---------------------------------------------------
r <- fread(analysis_output("06_robustness", "robustness_ratio.csv"))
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
save2(p44, "fig4_4_robustness_forest", 7.2, 5.0)

## ---------- Fig 4.5: fatigue -------------------------------------------------------------
f <- prepare_fatigue(as_factors = FALSE)
f[, order_lab := factor(ifelse(task_order == "tap_first", "Tap first (n = 18)", "Grip first (n = 13)"), c("Tap first (n = 18)", "Grip first (n = 13)"))]
base <- unique(f[, .(id, order_lab, fatigue = base_fatigue)])[, `:=`(prompt_all = 0L, modality = "baseline")]
fl <- rbind(f[, .(id, order_lab, prompt_all, modality, fatigue)], base)
fs <- fl[, tci(fatigue), by = .(order_lab, prompt_all, modality)]
fs[, seg := paste(modality)]
bandsdf <- data.table(xmin = c(.5, 11.5), xmax = c(3.5, 14.5))
p45 <- ggplot(fs, aes(prompt_all, m)) +
  geom_rect(data = bandsdf, aes(xmin = xmin, xmax = xmax, ymin = -Inf, ymax = Inf), inherit.aes = FALSE, fill = "grey93") +
  geom_vline(xintercept = 11.5, colour = "grey40", linewidth = .35) +
  geom_line(data = fl[modality != "baseline"], aes(y = fatigue, group = interaction(id, modality), colour = modality), alpha = .13, linewidth = .25) +
  geom_ribbon(data = fs[modality != "baseline"], aes(ymin = lo, ymax = hi, fill = modality, group = modality), alpha = .25) +
  geom_line(data = fs[modality != "baseline"], aes(colour = modality, group = modality), linewidth = .8) +
  geom_point(data = fs[modality != "baseline"], aes(colour = modality), size = 1.1) +
  geom_pointrange(data = fs[modality == "baseline"], aes(ymin = lo, ymax = hi), colour = "grey30", shape = 15, size = .3) +
  facet_wrap(~order_lab) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL, breaks = c("tap", "grip")) + scale_fill_manual(values = cols, labels = labsM, name = NULL, breaks = c("tap", "grip")) +
  scale_x_continuous(breaks = c(0, 1, 4, 8, 11, 12, 15, 19, 22), labels = c("B", 1, 4, 8, 11, 12, 15, 19, 22)) +
  scale_y_continuous(limits = c(0, 100)) +
  labs(x = "Fatigue report (B = baseline; every 10 motor trials thereafter)", y = "Reported fatigue (1–100)")
save2(p45, "fig4_5_fatigue_by_order", 7.2, 3.0)

## ---------- Fig 4.6: execution -----------------------------------------------------------
gm <- fread(analysis_output("08_fatigue", "grip_force_by_target.csv"))
gp <- gm[, .(ratio = mean(ratio)), by = .(id, target)]   # participant means per target level
gs <- gp[, tci(ratio), by = target]
print(gs[order(target)])
p46a <- ggplot(gp, aes(factor(target), ratio)) + geom_hline(yintercept = 1, linetype = 2, colour = "grey45", linewidth = .35) +
  stat_slab(side = "right", fill = cols["grip"], alpha = .5, scale = .6, position = position_nudge(x = .08)) +
  geom_point(position = position_jitter(width = .07, height = 0, seed = 1), colour = cols["grip"], alpha = .55, size = .8) +
  geom_pointrange(data = gs, aes(y = m, ymin = lo, ymax = hi), position = position_nudge(x = -.18), size = .25, linewidth = .6) +
  scale_y_continuous(trans = "log2", breaks = c(.75, 1, 1.5, 2, 3, 4)) +
  labs(x = "Grip target (% of calibrated sustained force)", y = "Mean holding force / target (log scale)")
dur <- rbind(gm[, .(s = mean(exec_s)), by = .(id, target)][, modality := "grip"], fread(analysis_output("10_execution", "tap_exec_seconds.csv"))[, .(s = mean(s)), by = .(id, target, modality)])
dur[, modality := factor(modality, c("tap", "grip"))]
ds <- dur[, tci(s), by = .(target, modality)]
print(ds[order(modality, target)])
p46b <- ggplot(ds, aes(target, m, colour = modality, fill = modality)) +
  geom_line(data = dur, aes(y = s, group = interaction(id, modality)), alpha = .12, linewidth = .25) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .25, colour = NA) + geom_line(linewidth = .8) + geom_point(size = 1.2) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = seq(10, 80, 10)) +
  labs(x = "Target (% of calibrated capacity)", y = "Time to criterion (s)")
save2(tagit(p46a + p46b + plot_layout(widths = c(1.2, 1))), "fig4_6_execution", 7.2, 3.0)

## ---------- Fig D1: per-person conditional estimates (RV5 structure) ---------------------
sc <- function(dat, xv, yv, xl, yl, logs = FALSE) {
  g <- ggplot(dat, aes(.data[[xv]], .data[[yv]])) + geom_abline(linetype = 2, colour = "grey45", linewidth = .35) +
    geom_point(shape = 21, fill = "grey35", colour = "white", size = 1.9, stroke = .3) + labs(x = xl, y = yl) + coord_equal()
  g
}
lim <- function(v) range(v) + c(-.05, .05) * diff(range(v))
pD1a <- sc(pk, "bE_tap", "bE_grip", "Effort slope, tapping", "Effort slope, grip") + scale_x_continuous(limits = lim(c(pk$bE_tap, pk$bE_grip))) + scale_y_continuous(limits = lim(c(pk$bE_tap, pk$bE_grip)))
pD1b <- sc(pk, "bR_tap", "bR_grip", "Reward slope, tapping", "Reward slope, grip") + geom_hline(yintercept = 0, colour = "grey80", linewidth = .3) + scale_x_continuous(limits = lim(c(pk$bR_tap, pk$bR_grip))) + scale_y_continuous(limits = lim(c(pk$bR_tap, pk$bR_grip)))
pkp <- pk[bR_grip > 0 & bR_tap > 0]
pD1c <- sc(pkp, "k_tap", "k_grip", expression(italic(k)~"tapping"), expression(italic(k)~"grip")) + scale_x_log10(limits = range(c(pkp$k_tap, pkp$k_grip)) * c(.85, 1.15)) + scale_y_log10(limits = range(c(pkp$k_tap, pkp$k_grip)) * c(.85, 1.15))
save2(tagit(pD1a + pD1b + pD1c), "figD1_per_person_glmm", 7.2, 2.7)

## ---------- Fig D2: per-person Firth ------------------------------------------------------
pf <- fread(analysis_output("05_per_person", "per_person_firth.csv"))
pff <- pf[ok_wide == TRUE & k_tap > 0 & k_grip > 0][, fit := factor(ifelse(ok, "No separation", "Separation in one task"), c("No separation", "Separation in one task"))]
cat("Firth plotted:", nrow(pff), "clean:", sum(pff$ok), "\n")
pD2 <- ggplot(pff, aes(k_tap, k_grip, shape = fit)) + geom_abline(linetype = 2, colour = "grey45", linewidth = .35) +
  geom_point(size = 1.9, fill = "grey35", colour = "grey20", stroke = .5) + scale_shape_manual(values = c(21, 1), name = NULL) +
  scale_x_log10() + scale_y_log10() + coord_equal() + labs(x = expression(italic(k)~"tapping (Firth)"), y = expression(italic(k)~"grip (Firth)"))
save2(pD2 + theme(legend.position = "top"), "figD2_per_person_firth", 3.6, 3.4)

## ---------- Fig E1: participant choices ---------------------------------------------------
pw[, idf := factor(id, pw[order(diff), id])]
pE1a <- ggplot(pw, aes(y = idf)) + geom_segment(aes(x = tap, xend = grip, yend = idf), colour = "grey70", linewidth = .4) +
  geom_point(aes(x = tap, colour = "tap"), size = 1.4) + geom_point(aes(x = grip, colour = "grip"), size = 1.4) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL, breaks = c("tap", "grip")) + scale_x_continuous(labels = percent, limits = c(0, 1)) +
  labs(x = "Higher-demand choices (of 60 per task)", y = "Participant (sorted by difference)") + theme(axis.text.y = element_blank(), axis.ticks.y = element_blank())
dfl <- data.table(diff = pw$diff * 100)
pE1b <- ggplot(dfl, aes(x = "d", y = diff)) + geom_hline(yintercept = 0, linetype = 2, colour = "grey45", linewidth = .35) +
  stat_slab(side = "right", fill = "grey55", alpha = .5, scale = .45, position = position_nudge(x = .1)) +
  geom_point(position = position_jitter(width = .05, height = 0, seed = 2), alpha = .6, size = 1.1) +
  geom_pointrange(data = data.table(m = bt$m, lo = bt$lo, hi = bt$hi), aes(x = "d", y = m, ymin = lo, ymax = hi), position = position_nudge(x = -.2), size = .3, linewidth = .7) +
  scale_x_discrete(labels = NULL, expand = expansion(add = c(.4, .7))) + labs(x = NULL, y = "Grip − tapping (pp)") + theme(axis.ticks.x = element_blank())
save2(tagit(pE1a + pE1b + plot_layout(widths = c(2, 1))), "figE1_participant_choices", 6.3, 3.6)

## ---------- Fig E2: offer matrix ----------------------------------------------------------
cm <- d[, .(p = mean(y)), by = .(modality, extra_effort_pct, extra_reward)]
cmw <- dcast(cm, extra_effort_pct + extra_reward ~ modality, value.var = "p")
cm2 <- rbind(cm[, .(panel = ifelse(modality == "tap", "Tapping", "Grip"), extra_effort_pct, extra_reward, v = p)])
heat <- function(dd, title, fillscale, fmt) ggplot(dd, aes(factor(extra_effort_pct), factor(extra_reward), fill = v)) + geom_tile(colour = "white", linewidth = .6) +
  geom_text(aes(label = fmt(v), colour = abs(v) > .55), size = 2.6, family = FONT, show.legend = FALSE) + scale_colour_manual(values = c("black", "white")) +
  fillscale + labs(x = "Additional effort (pp)", y = "Reward (coins)", title = title) + coord_equal() + theme(axis.line = element_blank(), axis.ticks = element_blank(), legend.position = "right", plot.title = element_text(face = "bold", size = 8.5, hjust = .5))
seqf <- scale_fill_gradient(low = "#F2F2F2", high = "#3B3B3B", limits = c(0, 1), labels = percent, name = NULL)
pE2a <- heat(cm2[panel == "Tapping"], "Tapping", seqf, function(v) sprintf("%.0f", 100 * v))
pE2b <- heat(cm2[panel == "Grip"], "Grip", seqf, function(v) sprintf("%.0f", 100 * v))
dmat <- cmw[, .(extra_effort_pct, extra_reward, v = grip - tap)]
pE2c <- heat(dmat, "Grip − tapping", scale_fill_gradient2(low = cols[["grip"]], mid = "white", high = cols[["tap"]], midpoint = 0, limits = c(-.35, .35), labels = function(x) sprintf("%+.0f", 100 * x), name = "pp"),
             function(v) sprintf("%+.0f", 100 * v)) + theme(axis.title.y = element_blank())
save2(tagit((pE2a + theme(legend.position = "none", plot.margin = margin(5, 5, 5, 18))) + (pE2b + theme(axis.title.y = element_blank())) + pE2c), "figE2_offer_matrix", 7.2, 2.4)
cat("E2 cell range diff pp:", round(range(dmat$v) * 100, 1), "\n")

## ---------- Fig E3: effort ratings --------------------------------------------------------
ta <- prepare_trials(); ta <- as.data.table(ta)
er <- ta[trial_kind == "familiarization" & !is.na(subjective_effort_rating), .(id = as.character(id), modality = factor(modality, c("tap", "grip")), target = raw_effort, rating = subjective_effort_rating)]
cat("ratings n =", nrow(er), " mean by task:", er[, round(mean(rating), 1), by = modality]$V1, "\n")
ep <- er[, .(r = mean(rating)), by = .(id, modality)]; ep[, x := as.numeric(modality)]
ep[, xj := x + ifelse(modality == "tap", .12, -.12) + runif(.N, -.03, .03)]
pE3a <- rain(ep, "r", "Mean effort rating (1–100)", sm = ep[, tci(r), by = .(modality, x)]) + coord_cartesian(ylim = c(0, 100))
et <- er[, .(r = mean(rating)), by = .(id, modality, target)]
es <- et[, { b <- bootci(r, 2000); list(m = b$m, lo = b$lo, hi = b$hi) }, by = .(modality, target)]
pE3b <- ggplot(es, aes(target, m, colour = modality, fill = modality)) + geom_abline(linetype = 2, colour = "grey45", linewidth = .35) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .25, colour = NA) + geom_line(linewidth = .8) + geom_point(size = 1.2) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = seq(10, 90, 10)) + scale_y_continuous(limits = c(0, 100)) + labs(x = "Target level (% of calibrated capacity)", y = "Effort rating (1–100)")
save2(tagit(pE3a + pE3b + plot_layout(widths = c(1, 1.6))), "figE3_effort_ratings", 6.3, 3.0)
cat("done\n")
