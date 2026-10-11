## Refactored from analysis/13_execution_by_phase.R
## Execution separately for familiarisation (assigned targets) and choice phase (selected targets)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages({library(data.table); library(lme4); library(lmerTest)})

sink(file.path(out, "13_execution_by_phase.txt"), split = TRUE)
tr <- prepare_trials(); tr[, target := raw_effort]
tp <- fread(file.path(out, "tap_exec_trials.csv")); tp[, `:=`(modality = "tap", id = factor(id))]
g <- tr[modality == "grip", .(id, trial_kind, target, s = exec_ms / 1000, success, ratio = hold_mean_ratio)]
res <- list()
for (k in c("familiarization", "choice")) {
  cat("\n=====", k, "=====\n")
  gk <- g[trial_kind == k]
  cat("Success by target (trials):\n")
  sk <- rbind(gk[, .(modality = "grip", target, success)], tr[modality == "tap" & trial_kind == k, .(modality = "tap", target, success)])
  print(dcast(sk[, .(v = sprintf("%.1f%% (n=%d)", 100 * mean(success), .N)), by = .(modality, target)], target ~ modality, value.var = "v"))
  print(sk[, .(succ = round(100 * mean(success), 1), n = .N), by = modality])
  gp <- gk[!is.na(ratio), .(ratio = mean(ratio)), by = .(id, target)]
  cat("Grip force/target (participant means):\n")
  print(gp[, .(n_pp = .N, mean = round(mean(ratio), 3), lo = round(mean(ratio) - qt(.975, .N - 1) * sd(ratio) / sqrt(.N), 3), hi = round(mean(ratio) + qt(.975, .N - 1) * sd(ratio) / sqrt(.N), 3), median = round(median(ratio), 3)), keyby = target])
  tt <- rbind(gk[success == TRUE, .(id = as.character(id), modality = "grip", target, s)], tp[trial_kind == k & success == TRUE, .(id = as.character(id), modality, target, s)])
  ts <- tt[, .(s = mean(s)), by = .(id, modality, target)]
  cat("Time to criterion, successful trials (participant means):\n")
  print(dcast(ts[, .(v = sprintf("%.2f (n=%d)", mean(s), .N)), by = .(modality, target)], target ~ modality, value.var = "v"))
  gp[, phase := k]; ts[, phase := k]; res[[k]] <- list(gp = gp, ts = ts)
  gg <- gk[!is.na(ratio)][, tgt10 := (target - 50) / 10]
  m <- lmer(log(ratio) ~ tgt10 + I(tgt10^2) + (1 + tgt10 | id), gg)
  cat("LMM log(force/target) ~ target + target^2 + (1+target|id):\n"); print(round(summary(m)$coefficients, 4))
}
fwrite(rbind(res$familiarization$gp, res$choice$gp), file.path(out, "grip_force_by_target_phase.csv"))
fwrite(rbind(res$familiarization$ts, res$choice$ts), file.path(out, "exec_time_by_target_phase.csv"))
sink()
