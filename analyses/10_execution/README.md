# 10_execution: Execution in familiarisation and choice phases

**Question.** How closely was grip force held at target, and how long did execution take, by phase and target level?

**Thesis.** Section 4.11; Figure 4.12; Table A4

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `tap_execution.R` - tapping time to criterion per trial (replaces analysis/01b_tap_exec.py and 01d_tap_exec_by_kind.py); run first
  `Rscript analyses/10_execution/tap_execution.R`
- `execution_by_phase.R` - grip force and execution time by phase (analysis/13_execution_by_phase.R)
  `Rscript analyses/10_execution/execution_by_phase.R`

**Inputs.** effortlib::prepare_trials(), tap_trial_timing()

**Outputs.** out/tap_exec_trials.csv, out/tap_exec_seconds.csv, out/grip_force_by_target_phase.csv, out/exec_time_by_target_phase.csv
