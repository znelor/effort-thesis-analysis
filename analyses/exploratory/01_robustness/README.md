# 01_robustness: Robustness of the exchange-rate ratio

**Question.** Does the ratio k_grip/k_tap hold across 17 variants (task order, fatigue, trial position, presentation, capacity, previous failure, questionnaire measures, sex, age) of RV2-RV4, and how do slopes differ between order groups?

**Thesis.** Section 3.4; Appendix B.3 (figure of an earlier draft: `base/07_figures`, `robustness_forest`)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `robustness.R` - 51 GLMM fits (17 variants x RV2-RV4)
  `Rscript analyses/exploratory/01_robustness/robustness.R`
- `order_slopes.R` - reward and effort slopes per task-order group
  `Rscript analyses/exploratory/01_robustness/order_slopes.R`
- `robustness_table.R` - summary table of ratios and moderator tests; run after `robustness.R`
  `Rscript analyses/exploratory/01_robustness/robustness_table.R`

**Inputs.** effortlib::core_trials(), prepare_trials(), prepare_fatigue(), calibration, questionnaire

**Outputs.** `core_robustness.rds`, `robustness_ratio.csv`, `robustness_table.csv` (order slopes printed to the console)
