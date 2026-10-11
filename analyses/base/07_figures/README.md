# 07_figures: Final thesis figures

**Question.** Produce the figures of the thesis (Chapter 4 and Appendix A), one script per figure, named by figure number.
Figures 3.1-3.2 (session flow, app screens) are drawings/screenshots and not produced here.

**Thesis.** Figures 4.1-4.13 and A1

**Scripts** (run from anywhere after the analyses they read; outputs - PDF (cairo) and 300-dpi PNG - go to `output/base/07_figures/` at the repository root, tracked in git).
`fig_helpers.R` holds the shared helpers (style of Figs. 4.4 and 4.6-4.8/A1, raincloud and scatter panels); the
other figures use `effortlib::theme_effort()`.

| Script | Figure | Needs outputs of |
|---|---|---|
| `fig4_01_effort_ratings.R` | Fig. 4.1 effort ratings during familiarisation | 02 (refits the rating LMM) |
| `fig4_02_familiarisation_subj_obj.R` | Fig. 4.2 subjective and objective demand | 02 |
| `fig4_03_choice_summaries.R` | Fig. 4.3 choice summaries per participant | 04 |
| `fig4_04_choices.R` | Fig. 4.4 higher-demand choices and RV2 choice curves | 03 |
| `fig4_05_choices_glmm.R` | Fig. 4.5 choices by effort/reward level and RV1 fixed effects | 05 |
| `fig4_06_exchange_rate.R` | Fig. 4.6 exchange rates, ratio, bootstrap, per-person k | 03, exploratory 02, 03 |
| `fig4_07_effort_slope_difference.R` | Fig. 4.7 effort-slope difference RV1-RV4 | 05 |
| `fig4_08_robustness_forest.R` | Fig. 4.8 robustness of the ratio | exploratory 01 |
| `fig4_09_sv_models.R` | Fig. 4.9 computational models | exploratory 04 |
| `fig4_10_fatigue_by_order.R` | Fig. 4.10 fatigue by task order (refits the LMM) | 06 |
| `fig4_11_fatigue_relative_timing.R` | Fig. 4.11 relative fatigue, timing, transitions | 06 |
| `fig4_12_execution_choice.R` | Fig. 4.12 execution in the choice phase | exploratory 05 |
| `fig4_13_capacity.R` | Fig. 4.13 capacity and person-level associations | exploratory 06 |
| `figA1_per_person_glmm.R` | Fig. A1 participant-specific conditional estimates | exploratory 03 |

Run all: `for f in analyses/base/07_figures/fig[4A]*.R; do Rscript "$f"; done`
