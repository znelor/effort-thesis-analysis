## Figure of an earlier draft (cf. Figs. 3.2 and A.1): exchange rates k per task and model, grip/tap ratio with bootstrap distributions, per-person k.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
theme_set(theme_v3())
set.seed(20261009)
## ---------- exchange rates ------------------------------------------------------
rv <- fread(analysis_output("base/03_choice_models", "relative_valuation_by_model.csv"))
rv[, M := sub("_.*", "", model)][, M := factor(M, rev(M))][, sing := ifelse(singular, " (singular)", "")]
rv[, Mlab := factor(paste0(M, sing), rev(paste0(M, sing)))]
kl <- rbind(rv[, .(Mlab, modality = "tap", k = k_tap, lo = k_tap_lo, hi = k_tap_hi)], rv[, .(Mlab, modality = "grip", k = k_grip, lo = k_grip_lo, hi = k_grip_hi)])
kl[, modality := factor(modality, c("tap", "grip"))]
p42a <- ggplot(kl, aes(k, Mlab, colour = modality)) +
  geom_pointrange(aes(xmin = lo, xmax = hi), position = position_dodge(width = .55), size = .25, linewidth = .6) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_x_continuous(limits = c(0, NA)) +
  labs(x = expression(italic(k)~"(coins per +10 pp effort)"), y = NULL)
bs <- rbind(fread(analysis_output("exploratory/02_bootstrap", "bootstrap_RV2.csv"))[, M := "RV2"], fread(analysis_output("exploratory/02_bootstrap", "bootstrap_RV4.csv"))[, M := "RV4"])
bs <- bs[is.finite(ratio) & ratio > 0]
bs[, Mlab := factor(rv$Mlab[match(M, rv$M)], levels(rv$Mlab))]
p42b <- ggplot(rv, aes(ratio_grip_tap, Mlab)) + geom_vline(xintercept = 1, linetype = 2, colour = "grey45", linewidth = .35) +
  stat_slab(data = bs, aes(x = ratio, y = Mlab), fill = "grey55", alpha = .45, scale = .5, position = position_nudge(y = .1), normalize = "groups") +
  geom_pointrange(aes(xmin = ratio_lo, xmax = ratio_hi), size = .28, linewidth = .7) +
  scale_x_log10(breaks = c(.75, 1, 1.5, 2, 3)) + scale_y_discrete(limits = levels(rv$Mlab)) + coord_cartesian(xlim = c(.65, 3.6)) +
  labs(x = expression(italic(k)[grip]/italic(k)[tap]~"(log scale)"), y = NULL) + theme(axis.text.y = element_blank())
pk <- fread(analysis_output("exploratory/03_per_person", "per_person_glmm_conditional.csv"))
cat(sprintf("Per-person k (RV5 structure): higher in grip %d/%d (bR_grip>0: %d); median tap %.2f grip %.2f\n",
            pk[, sum(k_grip > k_tap & bR_grip > 0)], nrow(pk), pk[, sum(bR_grip > 0)], pk[, median(k_tap)], pk[bR_grip > 0, median(k_grip)]))
pkl <- melt(pk[bR_grip > 0 & bR_tap > 0, .(id, tap = k_tap, grip = k_grip)], id.vars = "id", variable.name = "modality", value.name = "k")
pkl[, modality := factor(modality, c("tap", "grip"))][, x := as.numeric(modality)]
pkl[, xj := x + ifelse(modality == "tap", .12, -.12) + runif(.N, -.03, .03)]
pkl[, lk := log10(k)]
smk <- pkl[, .(m = median(lk), lo = quantile(lk, .25), hi = quantile(lk, .75)), by = .(modality, x)]
p42c <- rain(pkl, "lk", expression("Conditional"~italic(k)~"per participant"), sm = smk) +
  scale_y_continuous(breaks = log10(c(.1, .2, .5, 1, 2, 5)), labels = c(.1, .2, .5, 1, 2, 5))
save2(tagit((p42a | p42b | p42c) + plot_layout(widths = c(1.25, 1, .9))), "exchange_rate", 7.2, 3.1)
