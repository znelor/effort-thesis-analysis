## Shared figure style (thesis figures): Okabe-Ito palette, Open Sans, classic theme, whisker boxes ----------

FONT <- "Open Sans"
mod_cols <- c(tap = "#0072B2", grip = "#D55E00")      # Okabe-Ito blue / vermillion
mod_labels <- c(tap = "Tapping", grip = "Grip")

#' Thesis ggplot theme; use_effort_style() also sets it as the session default
theme_effort <- function(base_size = 9, family = FONT)
  theme_classic(base_size = base_size, base_family = family) +
  theme(axis.line = element_line(linewidth = .35), axis.ticks = element_line(linewidth = .35), strip.background = element_blank(),
        strip.text = element_text(face = "bold", size = 8.5), legend.position = "top", legend.key.size = unit(.8, "lines"),
        plot.tag = element_text(face = "bold", size = 12), plot.title = element_text(size = 9, hjust = .5))
use_effort_style <- function() invisible(theme_set(theme_effort()))

tagit <- function(p) p + patchwork::plot_annotation(tag_levels = "A") & theme(plot.tag = element_text(face = "bold", size = 12, family = FONT))

#' Save a figure as vector PDF (cairo) and 300-dpi PNG (ragg) into dir (default: <repo>/output/<analysis>, see fig_dir())
save_fig <- function(p, name, w, h, dir = fig_dir()) {
  dir.create(dir, FALSE, TRUE)
  ggsave(file.path(dir, paste0(name, ".pdf")), p, width = w, height = h, device = grDevices::cairo_pdf)
  dev <- if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png"
  ggsave(file.path(dir, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = dev, bg = "white")
  invisible(file.path(dir, paste0(name, c(".pdf", ".png"))))
}

#' Tukey box statistics (whiskers to the most extreme point within 1.5 IQR) and outliers
bstats <- function(v) { q <- quantile(v, c(.25, .5, .75), names = FALSE); i <- q[3] - q[1]
  list(q1 = q[1], med = q[2], q3 = q[3], wlo = min(v[v >= q[1] - 1.5 * i]), whi = max(v[v <= q[3] + 1.5 * i]), mean = mean(v)) }
outl <- function(v) { q <- quantile(v, c(.25, .75), names = FALSE); i <- q[2] - q[1]; v[v < q[1] - 1.5 * i | v > q[2] + 1.5 * i] }

#' Box with thin black whiskers and caps drawn from bstats() output (columns xp, modality, q1, med, q3, wlo, whi) and outliers (xp, v, modality)
geom_whiskerbox <- function(bs, ol, w, cap = w * .5) list(
  geom_segment(data = bs, aes(x = xp, xend = xp, y = wlo, yend = q1), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp, xend = xp, y = q3, yend = whi), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - cap / 2, xend = xp + cap / 2, y = wlo, yend = wlo), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - cap / 2, xend = xp + cap / 2, y = whi, yend = whi), colour = "black", linewidth = .25, inherit.aes = FALSE),
  geom_rect(data = bs, aes(xmin = xp - w / 2, xmax = xp + w / 2, ymin = q1, ymax = q3, fill = modality), alpha = .35, colour = NA, inherit.aes = FALSE),
  geom_segment(data = bs, aes(x = xp - w / 2, xend = xp + w / 2, y = med, yend = med), colour = "grey10", linewidth = .8, inherit.aes = FALSE),
  geom_point(data = ol, aes(x = xp, y = v, colour = modality), size = .7, inherit.aes = FALSE, show.legend = FALSE))

#' Estimate panel: one colour per term, 95% CI whiskers, dashed zero, '*' for nominal p < .05 (columns term, est, lo, hi, p)
est_panel <- function(e, ylab = "Model estimate [95% CI]", title = NULL) {
  e <- copy(as.data.table(e)); e[, term := factor(term, term)]; e[, star := ifelse(p < .05, "*", "")]; e[, x := seq_len(.N)]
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

#' Fixed effects of an lmerTest model with Satterthwaite 95% CIs (rows `keep`, renamed `labels`)
ci_lmer <- function(m, keep, labels) { s <- summary(m)$coefficients; s <- s[keep, , drop = FALSE]
  data.table(term = labels, est = s[, 1], lo = s[, 1] - qt(.975, s[, 3]) * s[, 2], hi = s[, 1] + qt(.975, s[, 3]) * s[, 2], p = s[, 5]) }
