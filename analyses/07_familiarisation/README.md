# 07_familiarisation: Familiarisation: execution, effort ratings, subjective vs objective demand

**Question.** How did ratings, execution time, tapping rate, realised intensity, and success depend on task and displayed target level, controlling for capacity (Holm-corrected emmeans contrasts per level)?

**Thesis.** Sections 4.2-4.3; Tables 4.1-4.2; Figures 4.1-4.2

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `familiarisation_v4.R` - ratings and execution by target (analysis/12_familiarisation.R)
  `Rscript analyses/07_familiarisation/familiarisation_v4.R`
- `familiarisation_modality.R` - subjective vs objective GLMMs and Holm contrasts (analysis/14_familiarisation_modality.R)
  `Rscript analyses/07_familiarisation/familiarisation_modality.R`
- `success_sensitivity.R` - success model with capacity covariates (analysis/14c_success_sensitivity.R)
  `Rscript analyses/07_familiarisation/success_sensitivity.R`

**Inputs.** effortlib::prepare_trials(), tap_trial_timing(), calibration

**Outputs.** out/fam_trials_v5.csv, out/fam_contrasts_holm.csv, out/fam_models.rds, text reports
