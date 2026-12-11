## Shared helpers for the figure scripts in this folder (sourced after ../../setup.R).
## theme_v3(): style of choices.R, exchange_rate.R, effort_slope_difference.R, robustness_forest.R and per_person_glmm.R (classic, no grid, grey axis text); the other figures use
## effortlib::theme_effort() (set by setup.R).
suppressPackageStartupMessages({library(ggdist); library(scales)})
theme_v3 <- function() theme_classic(base_size = 9, base_family = FONT) +
  theme(axis.line = element_line(linewidth = .35), axis.ticks = element_line(linewidth = .35),
        axis.text = element_text(colour = "grey15"), strip.background = element_blank(),
        strip.text = element_text(face = "bold", size = 8.5), legend.position = "top",
        legend.key.size = unit(.8, "lines"), legend.margin = margin(0, 0, 0, 0),
        plot.tag = element_text(face = "bold", size = 12), plot.title = element_text(size = 9, face = "plain"),
        panel.grid = element_blank())
tci <- function(x) { x <- x[is.finite(x)]; n <- length(x); m <- mean(x); h <- qt(.975, n - 1) * sd(x) / sqrt(n); list(m = m, lo = m - h, hi = m + h, n = n) }
bootci <- function(x, B = 5000) { x <- x[is.finite(x)]; b <- replicate(B, mean(sample(x, replace = TRUE))); list(m = mean(x), lo = quantile(b, .025), hi = quantile(b, .975)) }
## raincloud: half-slabs per task, paired participant points, mean with 95% CI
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
## participant scatter with identity line (per_person_glmm.R)
sc <- function(dat, xv, yv, xl, yl, logs = FALSE) {
  g <- ggplot(dat, aes(.data[[xv]], .data[[yv]])) + geom_abline(linetype = 2, colour = "grey45", linewidth = .35) +
    geom_point(shape = 21, fill = "grey35", colour = "white", size = 1.9, stroke = .3) + labs(x = xl, y = yl) + coord_equal()
  g
}
lim <- function(v) range(v) + c(-.05, .05) * diff(range(v))
