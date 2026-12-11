## Figure of an earlier draft (cf. Fig. 3.2): choices of the higher-demand option (participant proportions; RV2 choice curves).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
theme_set(theme_v3())
set.seed(20261009)
d <- core_trials()
d[, modality := factor(modality, c("tap", "grip"))]
## ---------- choices -------------------------------------------------------------
pp <- d[, .(p = mean(y)), by = .(id, modality)]
pw <- dcast(pp, id ~ modality, value.var = "p"); pw[, diff := grip - tap]
bt <- bootci(pw$diff * 100)
cat(sprintf("Choice diff grip-tap: %.1f pp boot [%.1f, %.1f]; fewer in grip %d, more %d, equal %d\n",
            bt$m, bt$lo, bt$hi, sum(pw$diff < 0), sum(pw$diff > 0), sum(pw$diff == 0)))
pp[, x := as.numeric(modality)]
pp[, xj := x + ifelse(modality == "tap", .12, -.12) + runif(.N, -.03, .03)]
sm <- pp[, tci(p), by = .(modality, x)]
p41a <- rain(pp, "p", "Higher-demand choices\n(proportion per participant)", sm = sm) + scale_y_continuous(labels = percent, breaks = seq(0, 1, .25)) + coord_cartesian(ylim = c(0, 1))
## choice curves: RV2 fixed-effect predictions with 95% CI + faint per-person conditional predictions + binned data
m2 <- readRDS(analysis_output("base/03_choice_models", "relval_models.rds"))[["RV2_hist_plus_modRE"]]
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
save2(tagit(p41a + p41b + plot_layout(widths = c(1, 2.6))), "choices", 7.2, 3.0)
