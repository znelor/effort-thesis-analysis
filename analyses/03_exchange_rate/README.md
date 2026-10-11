# 03_exchange_rate: Relative effort valuation: exchange rate k (RV1-RV7)

**Question.** How many coins compensate 10 pp of additional effort in each task (k = -b_E/b_R), and is k higher for gripping (H3)? Seven random-effects/covariate specifications, delta-method CIs (effortlib::exchange_rate) and profile likelihood-ratio test of a common k.

**Thesis.** Section 4.6; Table 4.4; Figure 4.6

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `relative_valuation.R` - fits RV1-RV7, exchange rates, ratio, profile LRT (analysis/03_relative_valuation.R)
  `Rscript analyses/03_exchange_rate/relative_valuation.R`

**Inputs.** effortlib::core_trials()

**Outputs.** out/relval_models.rds, out/relative_valuation_by_model.csv
