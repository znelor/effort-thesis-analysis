# 09_choice_behaviour: Choice behaviour: summaries, choice time, changes of mind

**Question.** How do the tasks differ in P(higher-demand), chosen levels, chosen-minus-unchosen differences, coins, choice time (incl. decision conflict), and changes of mind (Holm over 8 measures)?

**Thesis.** Section 4.4; Table 4.3; Figure 4.3

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `choice_v5.R` - (analysis/16_choice_v5.R); needs 03_exchange_rate
  `Rscript analyses/09_choice_behaviour/choice_v5.R`

**Inputs.** effortlib::core_trials(), 03_exchange_rate/out/relval_models.rds

**Outputs.** out/choice_summaries.csv, out/choice_pp.csv, out/choice_trials_v5.csv
