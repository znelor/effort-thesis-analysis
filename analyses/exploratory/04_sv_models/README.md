# 04_sv_models: Computational subjective-value models

**Question.** Which effort-discounting function (linear, parabolic, exponential, hyperbolic; with/without bias) describes choices best (hierarchical EM fits, iBIC, 5-fold CV), are parameters and models recoverable, and does the cost parameter differ between tasks (common-prior refit)?

**Thesis.** Not in the current thesis; the shape of the cost is in Section 3.9 and Appendix B.5 (figure of an earlier draft: `base/07_figures`, `sv_models`)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `sv_models.py` - fits, model comparison, parameter and model recovery; argument = model-recovery repetitions (default 5); 8 processes, slow
  `python analyses/exploratory/04_sv_models/sv_models.py 5`
- `sv_common_prior.py` - conservative common-prior test of the task difference
  `python analyses/exploratory/04_sv_models/sv_common_prior.py`
- `sv_person.R` - person-level parameters and link to the GLMM exchange rates; needs `exploratory/03_per_person`
  `Rscript analyses/exploratory/04_sv_models/sv_person.R`

**Inputs.** effortlib (Python) core_for_models(), `exploratory/03_per_person/out/per_person_glmm_conditional.csv`

**Outputs.** `sv_fits.csv`, `sv_model_comparison.csv`, `sv_param_recovery.csv`, `sv_model_recovery.csv`, `sv_common_prior.csv`, `sv_person.txt`
