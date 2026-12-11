## Figure of an earlier draft (cf. Fig. 3.3): execution in the choice phase (grip force relative to target; time to criterion).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
source(file.path(script_dir(), "fig_helpers.R"))
suppressPackageStartupMessages(library(lmerTest))
## ---------- W4b: execution in the choice phase (grip force + time to criterion), earlier draft ----------
gpc <- fread(analysis_output("exploratory/05_execution", "grip_force_by_target_phase.csv"))[phase == "choice", .(id, target, r = ratio, modality = "grip", xp = target)]
b6 <- gpc[, bstats(r), by = .(modality, target, xp)]; o6 <- gpc[, .(v = outl(r)), by = .(modality, target, xp)]
pA <- ggplot() + geom_hline(yintercept = 1, linetype = 2, linewidth = .3) + geom_whiskerbox(b6, o6, w = 4) +
  geom_line(data = b6, aes(xp, mean), colour = cols[["grip"]], linewidth = .6) + geom_point(data = b6, aes(xp, mean), colour = cols[["grip"]], size = 1.5) +
  scale_fill_manual(values = cols, guide = "none") + scale_colour_manual(values = cols, guide = "none") +
  scale_y_continuous(trans = "log2", breaks = c(.75, 1, 1.5, 2, 3, 4)) + scale_x_continuous(breaks = seq(10, 80, 10)) +
  labs(x = "Grip target (% of calibrated sustained force)", y = "Mean holding force / target (log scale)")
etc <- fread(analysis_output("exploratory/05_execution", "exec_time_by_target_phase.csv"))[phase == "choice"]
etc[, modality := factor(modality, c("tap", "grip"))][, xp := target + ifelse(modality == "tap", 1.6, -1.6)]
b7 <- etc[, bstats(s), by = .(modality, target, xp)]; o7 <- etc[, .(v = outl(s)), by = .(modality, target, xp)]
pB <- ggplot() + geom_whiskerbox(b7, o7, w = 2.6) +
  geom_line(data = b7, aes(xp, mean, colour = modality), linewidth = .6) + geom_point(data = b7, aes(xp, mean, colour = modality), size = 1.5) +
  scale_colour_manual(values = cols, labels = labsM, name = NULL) + scale_fill_manual(values = cols, labels = labsM, name = NULL) +
  scale_x_continuous(breaks = seq(10, 80, 10)) + scale_y_continuous(limits = c(0, 10.2), breaks = seq(0, 10, 2)) +
  labs(x = "Target (% of calibrated capacity)", y = "Time to criterion (s)")
save2(tagit(pA + pB), "execution_choice", 7.2, 3.1)
