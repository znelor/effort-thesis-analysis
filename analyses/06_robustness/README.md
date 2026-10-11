# 06_robustness: Robustness of the exchange-rate ratio

**Question.** Does the ratio k_grip/k_tap survive 17 variants (order, fatigue, position, presentation, capacity, previous failure, ...) of RV2-RV4?

**Thesis.** Section 4.8; Figure 4.8

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `robustness.R` - 51 fits (analysis/08_robustness.R)
  `Rscript analyses/06_robustness/robustness.R`
- `order_slopes.R` - slopes per order group (analysis/08b_order_slopes.R)
  `Rscript analyses/06_robustness/order_slopes.R`
- `robustness_forest.R` - summary table and quick forest plot (analysis/09_robustness_forest.R)
  `Rscript analyses/06_robustness/robustness_forest.R`

**Inputs.** effortlib::core_trials(), prepare_trials(), prepare_fatigue(), calibration, questionnaire

**Outputs.** out/core_robustness.rds, out/robustness_ratio.csv, out/robustness_table.csv
