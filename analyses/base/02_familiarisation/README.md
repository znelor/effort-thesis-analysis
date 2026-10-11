# 02_familiarisation: Familiarisation: execution, effort ratings, subjective vs objective demand

**Question.** How did effort ratings, execution time, tapping rate, realised intensity, and success depend on task and displayed target level, also controlling for capacity (Holm-corrected grip-tapping contrasts per level)?

**Thesis.** Sections 4.2-4.3; Tables 4.1-4.2 (figures: `07_figures`, Figs. 4.1-4.2)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `ratings_execution.R` - ratings and execution by target level and task (Table 4.1)
  `Rscript analyses/base/02_familiarisation/ratings_execution.R`
- `subjective_objective.R` - subjective vs objective demand: mixed models and Holm-corrected contrasts per level (Table 4.2)
  `Rscript analyses/base/02_familiarisation/subjective_objective.R`
- `success_sensitivity.R` - success model with and without capacity covariates; run after `subjective_objective.R`
  `Rscript analyses/base/02_familiarisation/success_sensitivity.R`

**Inputs.** effortlib::prepare_trials(), tap_trial_timing(), calibration

**Outputs.** `fam_trials.csv`, `fam_contrasts_holm.csv`, `fam_models.rds`, `ratings_execution.txt`, `subjective_objective.txt`, `success_sensitivity.txt`
