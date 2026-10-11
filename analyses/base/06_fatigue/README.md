# 06_fatigue: Reported fatigue

**Question.** How did reported fatigue develop by task and task order, absolute and relative to each person's minimum, in familiarisation vs choice, at the task switch, and with elapsed time?

**Thesis.** Section 4.10 (figures: `07_figures`, Figs. 4.10-4.11)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `fatigue_order.R` - baseline fatigue, fatigue ~ task x order models, within-block rise
  `Rscript analyses/base/06_fatigue/fatigue_order.R`
- `fatigue_relative_timing.R` - relative fatigue, familiarisation/choice split model, transitions, timing
  `Rscript analyses/base/06_fatigue/fatigue_relative_timing.R`

**Inputs.** effortlib::prepare_fatigue(), prepare_trials(), run_summary, questionnaire

**Outputs.** `fatigue_prepared.csv`, `fatigue_reports.csv`, `fatigue_transitions.csv`, `session_timing.csv`, `fatigue_models.rds`, `fatigue_order.txt`, `fatigue_relative_timing.txt`
