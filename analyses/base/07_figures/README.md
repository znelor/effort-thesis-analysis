# 07_figures: Figures of an earlier draft

**Question.** Figures of the analyses in this repository, one script per figure. They were made for an earlier draft
of the thesis (Results as Chapter 4, models RV1-RV7) and are **not** the figures of the current thesis. The figures of
the current thesis, under their numbers, are drawn by [`notebooks/analysis.ipynb`](../../../notebooks/README.md#figures-by-thesis-number)
(from your data) and by the notebooks in `notebooks/thesis/` (as reported). The column *Current thesis* names the
figure of the current thesis that shows the same thing, where there is one.

**Scripts** (run from anywhere after the analyses they read; outputs - PDF (cairo) and 300-dpi PNG - go to `output/base/07_figures/` at the repository root, tracked in git, under the name of the script).
`fig_helpers.R` holds the shared helpers (style of `choices`, `exchange_rate`, `effort_slope_difference`,
`robustness_forest` and `per_person_glmm`; raincloud and scatter panels); the other figures use `effortlib::theme_effort()`.

| Script | Figure | Current thesis | Needs outputs of |
|---|---|---|---|
| `effort_ratings.R` | effort ratings during familiarisation (refits the rating LMM) | cf. Figs. 3.4 and A.3 | 02 |
| `familiarisation_subj_obj.R` | subjective and objective demand | none; cf. Fig. 3.3 | 02 |
| `choice_summaries.R` | choice summaries per participant | none; cf. Sections 3.2 and C.2 | 04 |
| `choices.R` | higher-demand choices and RV2 choice curves | cf. Fig. 3.2 | 03 |
| `choices_glmm.R` | choices by effort/reward level and RV1 fixed effects | cf. Fig. 3.2 | 05 |
| `exchange_rate.R` | exchange rates, ratio, bootstrap, per-person k | cf. Figs. 3.2 and A.1 | 03, exploratory 02, 03 |
| `effort_slope_difference.R` | effort-slope difference RV1-RV4 | none; cf. Section 3.4 | 05 |
| `robustness_forest.R` | robustness of the ratio | cf. Fig. A.13 | exploratory 01 |
| `sv_models.R` | computational models | none; cf. Section 3.9 | exploratory 04 |
| `fatigue_by_order.R` | fatigue by task order (refits the LMM) | cf. Fig. A.6 | 06 |
| `fatigue_relative_timing.R` | relative fatigue, timing, transitions | cf. Figs. A.7 and A.8 | 06 |
| `execution_choice.R` | execution in the choice phase | cf. Fig. 3.3 | exploratory 05 |
| `capacity_person.R` | capacity and person-level associations | cf. Fig. A.2 | exploratory 06 |
| `per_person_glmm.R` | participant-specific conditional estimates | cf. Fig. A.1 | exploratory 03 |

Run all: `for f in analyses/base/07_figures/*.R; do [ "$(basename "$f")" = fig_helpers.R ] || Rscript "$f"; done`
