# 12_capacity_anthropometrics: Absolute capacity and participant characteristics

**Question.** How much did absolute grip and tapping capacity vary, how did they relate to sex and to each other, and do person-level characteristics predict choices or k (Holm over 49 correlations)?

**Thesis.** Section 4.12; Figure 4.13

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `capacity_anthro.R` - (analysis/18_capacity_anthro.R). TODO hook: hand size was not measured; if collected, place <data>/anthropometrics.csv (upload_id + measures) and it is merged automatically (effortlib::load_anthropometrics)
  `Rscript analyses/12_capacity_anthropometrics/capacity_anthro.R`

**Inputs.** calibration, questionnaire, run_summary, 05_per_person, 07_familiarisation, 09_choice_behaviour outputs

**Outputs.** out/capacity_correlations.csv, out/person_level_v5.csv
