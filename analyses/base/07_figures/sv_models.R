## Figure of an earlier draft (not in the current thesis; cf. Section 3.9): computational models of effort discounting
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); mc <- fread(analysis_output("exploratory/04_sv_models", "sv_model_comparison.csv")); fz <- fread(analysis_output("exploratory/04_sv_models", "sv_fits.csv")); pr <- fread(analysis_output("exploratory/04_sv_models", "sv_param_recovery.csv"))
mc[, dIBIC := iBIC - min(iBIC), by = modality]
lev <- mc[modality == "grip"][order(iBIC), model]
mc[, model := factor(model, rev(lev))][, modality := factor(modality, c("tap", "grip"))]
mc[, y := as.numeric(model) + ifelse(modality == "tap", -.17, .17)]
pA <- ggplot(mc, aes(dIBIC, y, colour = modality)) + geom_segment(aes(x = 0, xend = dIBIC, yend = y), linewidth = .4) +
  geom_point(size = 1.8) + scale_colour_manual(values = cols, labels = labsM, name = NULL) +
  scale_y_continuous(breaks = seq_along(levels(mc$model)), labels = levels(mc$model)) + scale_x_continuous(expand = expansion(mult = c(.02, .08))) +
  labs(x = "ΔiBIC relative to the best model", y = NULL) + theme(legend.position = "inside", legend.position.inside = c(.8, .93), legend.background = element_rect(fill = "white", colour = NA))
## B: fitted effort cost functions of the winning model (parabolic+bias): cost(e) = k e^2 in coins; participants thin, population thick
e <- seq(0, .8, .01)
pk <- fz[model == "parabolic+bias", .(id, modality, k = exp(logk))]
cur <- pk[, .(e = e, cost = k * e^2), by = .(id, modality)]
mu <- mc[model == "parabolic+bias", .(modality, k = exp(mu_logk))][, .(e = e, cost = k * e^2), by = modality]
cur[, modality := factor(modality, c("tap", "grip"))]; mu[, modality := factor(modality, c("tap", "grip"))]
pB <- ggplot() + geom_line(data = cur, aes(100 * e, cost, group = interaction(id, modality), colour = modality), alpha = .18, linewidth = .3) +
  geom_line(data = mu, aes(100 * e, cost, colour = modality), linewidth = 1.1) + scale_colour_manual(values = cols, labels = labsM, name = NULL, guide = "none") +
  coord_cartesian(ylim = c(0, 12)) + labs(x = "Effort level (% of calibrated capacity)", y = "Effort cost (coins), k·e²")
## C: per-participant k grip vs tap (parabolic+bias), log scale
w <- dcast(fz[model == "parabolic+bias"], id ~ modality, value.var = "logk")
lims <- exp(range(c(w$tap, w$grip)) + c(-.1, .1))
pC <- ggplot(w, aes(exp(tap), exp(grip))) + geom_abline(linetype = 2, linewidth = .3) + geom_point(shape = 21, fill = "grey35", colour = "white", size = 2, stroke = .3) +
  scale_x_log10(limits = lims) + scale_y_log10(limits = lims) + coord_equal() + labs(x = "k, tapping (log)", y = "k, grip (log)")
## D: parameter recovery, parabolic+bias
pr2 <- pr[model == "parabolic+bias"]
lg <- rbind(pr2[, .(par = "log k", true = true_logk, rec = rec_logk, modality)], pr2[, .(par = "log β", true = true_logbeta, rec = rec_logbeta, modality)], pr2[, .(par = "bias c", true = true_bias, rec = rec_bias, modality)])
lg[, par := factor(par, c("log k", "log β", "bias c"))][, modality := factor(modality, c("tap", "grip"))]
rr <- lg[, .(r = cor(true, rec)), by = .(par, modality)]
rr[, lab := sprintf("r = %.2f", r)][, y := ifelse(modality == "tap", .95, .85)]
pD <- ggplot(lg, aes(true, rec, colour = modality)) + geom_abline(linetype = 2, linewidth = .3) + geom_point(size = .6, alpha = .5) +
  geom_text(data = rr, aes(x = -Inf, y = Inf, label = lab, vjust = ifelse(modality == "tap", 1.3, 2.7)), hjust = -.1, size = 2.4, family = FONT, show.legend = FALSE) +
  facet_wrap(~par, scales = "free") + scale_colour_manual(values = cols, labels = labsM, name = NULL, guide = "none") + labs(x = "Generating value", y = "Recovered value")
plist <- list(pA, pB, pC, pD)
if (file.exists(analysis_output("exploratory/04_sv_models", "sv_model_recovery.csv", must_exist = FALSE))) {
  mr <- fread(analysis_output("exploratory/04_sv_models", "sv_model_recovery.csv")); ab <- c(linear = "Lin", parabolic = "Par", exponential = "Exp", hyperbolic = "Hyp")
  sh <- function(x) ifelse(grepl("bias", x), paste0(ab[sub("\\+bias", "", x)], "+b"), ab[x])
  levs <- c(sh(names(ab)), paste0(ab, "+b"))
  cm <- mr[, .N, by = .(modality, gen, winner)]; full <- CJ(modality = c("tap", "grip"), gen = unique(mr$gen), winner = unique(mr$gen)); cm <- merge(full, cm, all.x = TRUE); cm[is.na(N), N := 0]
  cm[, gen := factor(sh(gen), levs)][, winner := factor(sh(winner), levs)][, modality := factor(modality, c("tap", "grip"), c("Tapping", "Grip"))]
  pE <- ggplot(cm, aes(winner, gen, fill = N)) + geom_tile(colour = "white") + geom_text(aes(label = ifelse(N > 0, N, "")), size = 2.3, family = FONT) + facet_wrap(~modality) +
    scale_fill_gradient(low = "white", high = "grey35", guide = "none") + labs(x = "Winning model (iBIC)", y = "Generating model") +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 6.5), axis.text.y = element_text(size = 6.5), axis.line = element_blank(), axis.ticks = element_blank())
  p <- (pA + pB + pC) / (pD + pE + plot_layout(widths = c(1.4, 1.2))) + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
} else p <- (pA + pB + pC) / pD + plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))
save2(p, "sv_models", 7.6, 6.2)
