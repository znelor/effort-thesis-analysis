# 02_table5_reproduction: Reproduction of the original choice-model sequence (M1-M4)

**Question.** Do the originally reported GLMMs (effort-slope difference between tasks) reproduce, and how sensitive is M3/M4 to the covariate coding?

**Thesis.** Sections 4.5 and 4.7; Table 4.5; Figure 4.7; Tables A1-A2

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `table5_models.R` - M1-M4 GLMM sequence (analysis/02_table5_models.R)
  `Rscript analyses/02_table5_reproduction/table5_models.R`
- `m3_m4_covariate_variants.R` - M3/M4 covariate-coding variants (analysis/02b_m3_variants.R)
  `Rscript analyses/02_table5_reproduction/m3_m4_covariate_variants.R`

**Inputs.** effortlib::core_trials()

**Outputs.** out/table5_models.rds, out/table5_reproduction.csv, out/m3_m4_covariate_variants.csv
