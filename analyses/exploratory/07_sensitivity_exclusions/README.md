# 07_sensitivity_exclusions: Excluding participants flagged in the experimenter log

**Question.** Do the key results change when participants with experimenter notes are excluded? Sets (effortlib::quality_flag_sets(), from `<data>/experimenter_log.csv`; the notes stay in that git-ignored file): (a) 99023; (b) calibration-related notes: 99002, 99006, 99013, 99023; (c) all participants with a note (8).

**Thesis.** Sections 2.1 and 3.4; Appendix B.3; Discussion 4.10

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `sensitivity_flags.R` - RV1-RV4 refits per set (H1/H2 slopes, k ratio, effort-slope difference) and familiarisation ratings; GLMMs in parallel (`EFFORT_CORES`, default 8); cached fits are reused unless `refit` is given
  `Rscript analyses/exploratory/07_sensitivity_exclusions/sensitivity_flags.R`

**Inputs.** effortlib::core_trials(), prepare_trials(), experimenter_log.csv

**Outputs.** `sensitivity_flags.txt`, `sensitivity_choice_models.csv`, `sensitivity_familiarisation.csv`
