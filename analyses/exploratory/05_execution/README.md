# 05_execution: Execution in the familiarisation and choice phases

**Question.** How closely was grip force held at the target, how successful were the trials, and how long did execution take, by phase, task, and target level?

**Thesis.** Section 4.11; Appendix A Table A4 (figure: `base/07_figures`, Fig. 4.12)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `tap_execution.R` - tapping time to criterion per trial; run first
  `Rscript analyses/exploratory/05_execution/tap_execution.R`
- `execution_by_phase.R` - grip force/target, success and time to criterion by phase and target
  `Rscript analyses/exploratory/05_execution/execution_by_phase.R`

**Inputs.** effortlib::prepare_trials(), tap_trial_timing()

**Outputs.** `tap_exec_trials.csv`, `tap_exec_seconds.csv`, `grip_force_by_target_phase.csv`, `exec_time_by_target_phase.csv`, `execution_by_phase.txt`
