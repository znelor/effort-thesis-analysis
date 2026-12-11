# 03_per_person: Participant-level trade-offs

**Question.** How many participants show a steeper effort slope, a smaller reward slope, and a higher conditional exchange rate in the grip task (GLMM conditional modes, RV5 structure)? Per-person Firth logistic regressions to show separation.

**Thesis.** Appendix C.3 (figure of an earlier draft: `base/07_figures`, `per_person_glmm`; cf. Fig. A.1)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `per_person.R` - conditional estimates and Firth fits
  `Rscript analyses/exploratory/03_per_person/per_person.R`

**Inputs.** effortlib::core_trials()

**Outputs.** `per_person_glmm_conditional.csv`, `per_person_firth.csv`, `per_person.txt`
