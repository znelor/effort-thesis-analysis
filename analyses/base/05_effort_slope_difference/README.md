# 05_effort_slope_difference: Effort-slope difference between tasks

**Question.** Is the effort slope steeper in the grip task (effort x task interaction, E_g - E_t), and how do reward and effort slopes compare between tasks in RV1-RV7? Linear contrasts of the fitted models from `03_choice_models` (no refits); RV1/RV2 equal M1/M2 of the interaction parameterisation.

**Thesis.** Section 3.4; Appendix B (figures of an earlier draft: `07_figures`, `choices_glmm` panel C and `effort_slope_difference`)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `effort_slope_difference.R` - task-specific slopes, E_g - E_t and R_g - R_t with Wald CIs, AIC; RV1 in the interaction parameterisation
  `Rscript analyses/base/05_effort_slope_difference/effort_slope_difference.R`

**Inputs.** `base/03_choice_models/out/relval_models.rds`

**Outputs.** `effort_slope_difference.csv`, `rv1_interaction_parameterisation.csv`, `effort_slope_difference.txt`
