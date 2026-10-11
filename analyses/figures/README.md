# figures: Final thesis figures (v3, v4, v5 styles)

**Question.** Publication figures; run after the analyses they read from.

**Thesis.** Chapter 4 and Appendix A figures

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `figures_v3.R` - v3 figures -> out/v3 (fig4_1_choices = Fig 4.4, fig4_2_exchange_rate = Fig 4.6, fig4_3_effort_slope_difference = Fig 4.7, fig4_4_robustness_forest = Fig 4.8, figD1_per_person_glmm = Fig A1; others superseded)
  `Rscript analyses/figures/figures_v3.R`
- `figures_v4_whisker.R` - v4 whisker figures -> out/v4 (figW1 = Fig 4.1, figW3 = Fig 4.5, figW2 = Fig 4.10, figW4_execution_choice = Fig 4.12)
  `Rscript analyses/figures/figures_v4_whisker.R`
- `figV1_familiarisation.R` - Fig 4.2 -> out/v5
  `Rscript analyses/figures/figV1_familiarisation.R`
- `figV2_fatigue.R` - Fig 4.11
  `Rscript analyses/figures/figV2_fatigue.R`
- `figV3_choice.R` - Fig 4.3
  `Rscript analyses/figures/figV3_choice.R`
- `figV4_sv_models.R` - Fig 4.9 (panel E only if model recovery exists)
  `Rscript analyses/figures/figV4_sv_models.R`
- `figV5_capacity.R` - Fig 4.13
  `Rscript analyses/figures/figV5_capacity.R`

**Inputs.** outputs of 02-12 (via effortlib::analysis_output) and effortlib loaders

**Outputs.** out/v3, out/v4, out/v5 (PDF + 300-dpi PNG)
