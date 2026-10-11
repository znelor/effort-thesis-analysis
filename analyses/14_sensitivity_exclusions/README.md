# 14_sensitivity_exclusions: Excluding participants flagged in the experimenter log

**Question.** Do the key results change when participants with experimenter notes are excluded?
Sets (effortlib::quality_flag_sets(), from `<data>/experimenter_log.csv`; the notes stay in that git-ignored file):
(a) 99023; (b) calibration-related notes: 99002, 99006, 99013, 99023; (c) all participants with a non-payment note (8).

**Thesis.** Section 4.8 (robustness) / 5.5 (limitations)

**Scripts** (outputs to git-ignored `out/`):

- `sensitivity_flags.R` - RV1-RV4 refits per set (H1/H2 slopes, k ratio, E_g - E_t = E:G of M1/M2) and familiarisation ratings (paired grip - tap, rating - target, LMM). 16 GLMMs in parallel (`EFFORT_CORES`, default 8).
  `Rscript analyses/14_sensitivity_exclusions/sensitivity_flags.R`

**Inputs.** effortlib::core_trials(), prepare_trials(), experimenter_log.csv

**Outputs.** out/sensitivity_flags.txt, out/sensitivity_choice_models.csv, out/sensitivity_familiarisation.csv
