# 08_fatigue: Reported fatigue

**Question.** How did fatigue develop by task and order, absolute and relative to each person's minimum, in familiarisation vs choice, at the task switch, and with elapsed time?

**Thesis.** Section 4.10; Figures 4.10-4.11

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `fatigue_execution_v2.R` - original fatigue x order models plus execution summaries used by the v3/v4 figures (analysis/04_fatigue_execution.R)
  `Rscript analyses/08_fatigue/fatigue_execution_v2.R`
- `fatigue_v5.R` - relative fatigue, phase split, transitions, timing (analysis/15_fatigue_v5.R)
  `Rscript analyses/08_fatigue/fatigue_v5.R`

**Inputs.** effortlib::prepare_fatigue(), prepare_trials(), core_trials(), run_summary

**Outputs.** out/fatigue_prepared.csv, out/grip_force_by_target.csv, out/tap_execution_by_target.csv, out/fatigue_v5.csv, out/fatigue_transitions.csv, out/session_timing.csv, out/fatigue_models.rds
