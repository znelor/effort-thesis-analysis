# 06_capacity_anthropometrics: Absolute capacity and participant characteristics

**Question.** How much did absolute grip and tapping capacity vary, how did they relate to sex, hand span, and each other, and do person-level characteristics predict choices or k (Holm-corrected correlation family)? Also compensation descriptives (Methods 3.1).

**Thesis.** Section 2.1; Appendix A.1 (figure of an earlier draft: `base/07_figures`, `capacity_person`; cf. Fig. A.2)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `capacity_anthro.R` - capacity, sex, hand span (from `participant_metadata.csv`, run links and payments from `experimenter_log.csv`, see data/README.md), compensation, person-level correlations. Option `chrono` assigns metadata rows without a run link chronologically (only relevant without the experimenter log; outputs `*_chrono`)
  `Rscript analyses/exploratory/06_capacity_anthropometrics/capacity_anthro.R`

**Inputs.** calibration, questionnaire, run_summary, participant metadata; outputs of `base/02_familiarisation`, `base/04_choice_behaviour`, `exploratory/03_per_person`

**Outputs.** `capacity_anthro.txt`, `capacity_correlations.csv`, `person_level.csv`
