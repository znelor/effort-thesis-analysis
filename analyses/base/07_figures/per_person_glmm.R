## Figure of an earlier draft (cf. Fig. A.1): participant-specific conditional slopes and exchange rates (RV5 structure).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
theme_set(theme_v3())
set.seed(20261009)
pk <- fread(analysis_output("exploratory/03_per_person", "per_person_glmm_conditional.csv"))
## ---------- Fig D1: per-person conditional estimates (RV5 structure) ---------------------
pD1a <- sc(pk, "bE_tap", "bE_grip", "Effort slope, tapping", "Effort slope, grip") + scale_x_continuous(limits = lim(c(pk$bE_tap, pk$bE_grip))) + scale_y_continuous(limits = lim(c(pk$bE_tap, pk$bE_grip)))
pD1b <- sc(pk, "bR_tap", "bR_grip", "Reward slope, tapping", "Reward slope, grip") + geom_hline(yintercept = 0, colour = "grey80", linewidth = .3) + scale_x_continuous(limits = lim(c(pk$bR_tap, pk$bR_grip))) + scale_y_continuous(limits = lim(c(pk$bR_tap, pk$bR_grip)))
pkp <- pk[bR_grip > 0 & bR_tap > 0]
pD1c <- sc(pkp, "k_tap", "k_grip", expression(italic(k)~"tapping"), expression(italic(k)~"grip")) + scale_x_log10(limits = range(c(pkp$k_tap, pkp$k_grip)) * c(.85, 1.15)) + scale_y_log10(limits = range(c(pkp$k_tap, pkp$k_grip)) * c(.85, 1.15))
save2(tagit(pD1a + pD1b + pD1c), "per_person_glmm", 7.2, 2.7)
