# 03_choice_models: Choice models RV1-RV7: reward and effort effects (H1, H2) and exchange rate k (H3)

**Question.** Do larger rewards increase (H1) and larger efforts decrease (H2) choices of the higher-demand option, and is the effort-to-reward exchange rate k = -b_E/b_R higher for gripping than for tapping (H3)? Binomial GLMMs with task-specific intercepts, reward and effort slopes in seven random-effects/covariate specifications (RV1-RV7); delta-method CIs for k and the ratio k_grip/k_tap (effortlib::exchange_rate) and a profile likelihood-ratio test of a common k.

**Thesis.** Sections 3.3 and 3.4; Appendix B (figures of an earlier draft: `07_figures`, `choices`, `choices_glmm`, `exchange_rate`)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `choice_models_rv1_rv7.R` - fits RV1-RV7, slopes, exchange rates, ratio, profile LRT
  `Rscript analyses/base/03_choice_models/choice_models_rv1_rv7.R`

**Inputs.** effortlib::core_trials()

**Outputs.** `relval_models.rds` (fitted models, used by 04, 05 and the figures), `relative_valuation_by_model.csv`
