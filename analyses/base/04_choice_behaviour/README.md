# 04_choice_behaviour: Choice behaviour: summaries, choice time, changes of mind

**Question.** How do the tasks differ in the proportion of higher-demand choices, chosen levels, chosen-minus-unchosen differences, coins, choice time (including decision conflict from RV2), and changes of mind (Holm over 8 measures)?

**Thesis.** Sections 3.2 and 3.8; Appendix C.2 (figure of an earlier draft: `07_figures`, `choice_summaries`)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `choice_behaviour.R` - participant-level summaries, choice-time and change-of-mind models; needs `03_choice_models`
  `Rscript analyses/base/04_choice_behaviour/choice_behaviour.R`

**Inputs.** effortlib::core_trials(), `base/03_choice_models/out/relval_models.rds`

**Outputs.** `choice_summaries.csv`, `choice_pp.csv`, `choice_trials.csv`, `choice_behaviour.txt`
