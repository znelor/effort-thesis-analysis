# 05_per_person: Participant-level trade-offs

**Question.** How many participants show a higher conditional exchange rate in the grip task? (GLMM conditional modes; per-person Firth logistic regressions)

**Thesis.** Section 4.6; Appendix A (Figure A1)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `per_person.R` - conditional estimates and Firth fits (analysis/07_per_person.R)
  `Rscript analyses/05_per_person/per_person.R`

**Inputs.** effortlib::core_trials()

**Outputs.** out/per_person_glmm_conditional.csv, out/per_person_firth.csv, out/07_per_person.txt
