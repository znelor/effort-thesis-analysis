## Tapping time to criterion per trial and per participant x target (replaces analysis/01b_tap_exec.py and
## 01d_tap_exec_by_kind.py; raw tap events via effortlib::tap_trial_timing()). Run before execution_by_phase.R.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/
tt <- tap_trial_timing()[n_ev > 0]
fwrite(tt[, .(id = upload_id, trial_kind, target, s = t_last, success)], file.path(out, "tap_exec_trials.csv"))
fwrite(tt[, .(modality = "tap", s = mean(t_last)), by = .(id = upload_id, target)][order(id, target), .(id, target, modality, s)],
       file.path(out, "tap_exec_seconds.csv"))
cat("tap trials with events:", nrow(tt), "\n")
