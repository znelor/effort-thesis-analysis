## Figure of an earlier draft (not in the current thesis; cf. Section 3.4): effort-slope difference (grip - tapping) in RV1-RV4, 95% Wald CIs (from base/05_effort_slope_difference).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
theme_set(theme_v3())
set.seed(20261009)
es <- fread(analysis_output("base/05_effort_slope_difference", "effort_slope_difference.csv"))[model %in% paste0("RV", 1:4)]
es[, spec := factor(model, rev(model))]
p47 <- ggplot(es, aes(EG, spec)) + geom_vline(xintercept = 0, linetype = 2, colour = "grey45", linewidth = .35) +
  geom_pointrange(aes(xmin = EG_lo, xmax = EG_hi), size = .3, linewidth = .7) +
  labs(x = "Effort-slope difference, grip − tapping (log-odds per 10 pp)", y = NULL)
print(es[, .(model, EG, EG_lo, EG_hi, EG_p)], digits = 3)
save2(p47, "effort_slope_difference", 5.2, 2.6)
