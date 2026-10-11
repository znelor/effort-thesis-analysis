# 11_sv_models: Computational subjective-value models

**Question.** Which effort-discounting function (linear, parabolic, exponential, hyperbolic; with/without bias) describes choices best (hierarchical EM fits, iBIC, 5-fold CV), are parameters recoverable, and does the cost parameter differ between tasks (common-prior refit)?

**Thesis.** Section 4.9; Table 4.6; Figure 4.9

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `sv_models.py` - `python sv_models.py [model-recovery reps, default 5]`; fits, comparison, parameter and model recovery (analysis/17_sv_models.py; 8 processes; model recovery is slow)
  `python analyses/11_sv_models/sv_models.py`
- `sv_common_prior.py` - conservative common-prior test (analysis/17c_sv_common_prior.py)
  `python analyses/11_sv_models/sv_common_prior.py`
- `sv_permutation.py` - permutation test (analysis/17c_sv_permutation.py; NOT run for the thesis - too slow)
  `python analyses/11_sv_models/sv_permutation.py`
- `sv_person.R` - person-level parameters and link to GLMM k (analysis/17b_sv_person.R); needs 05_per_person
  `Rscript analyses/11_sv_models/sv_person.R`

**Inputs.** effortlib (Python) core_for_models(), 05_per_person/out/per_person_glmm_conditional.csv

**Outputs.** out/sv_fits.csv, out/sv_model_comparison.csv, out/sv_param_recovery.csv, out/sv_model_recovery.csv, out/sv_common_prior.csv
