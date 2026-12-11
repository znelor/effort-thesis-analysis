# Effort valuation in gripping and tapping - thesis analysis code

Hypotheses: larger rewards increase (H1) and larger efforts decrease (H2) choices of the
higher-demand option; the effort-to-reward exchange rate k = -b_E/b_R is higher for gripping than for tapping (H3).

This repository contains the code and figures of the analyses. No participant data, tables, model fits, or the study app (source or credentials) are included.

**To reproduce the figures of the thesis, or to analyse your own data:** open [`notebooks/`](notebooks/README.md). `notebooks/analysis.ipynb` takes a folder with the data of the effort app (JSON uploads or CSV tables), runs the analyses of the thesis and shows the figures under their thesis numbers. The guide is in [`notebooks/README.md`](notebooks/README.md). Section and figure numbers in this repository follow the thesis as it stands (2 Methods, 3 Results, 4 Discussion, Appendices A to C).

## Layout

```
effortlib/        R package: data paths/config, loaders, raw uploads, derived variables, figure style, model helpers
python/effortlib/ Python counterpart (paths, loaders, raw uploads, core_for_models) for the Python analyses
analyses/base/        core thesis analyses (cohort, familiarisation, H1-H3 choice models, choice behaviour,
                      effort-slope difference, fatigue) and the figures of an earlier draft
analyses/exploratory/ robustness, bootstrap, per-person, SV models, execution, capacity, sensitivity, sampling rate
                      each analysis folder: README (question, inputs, outputs, thesis section), script(s), out/ (git-ignored)
analyses/setup.R  sourced by every R script: loads effortlib from this repository, sets the theme, defines out/ and figs
notebooks/        analysis.ipynb: all thesis analyses and figures (by thesis number) on your own data (JSON or CSV);
                  thesis/: one notebook per Results/Appendix section with the reported values (needs the thesis project)
output/           figures only (PDF/PNG/SVG), same structure as analyses/: output/base/<analysis>/, output/exploratory/<analysis>/
data/             put the data here (git-ignored except README.md) - see data/README.md
config.yml        data folder and data layout settings
run_all.sh        runs everything in dependency order
```

## Setup

1. **R** (4.5.0 used): `Rscript install_packages.R` (package versions in `sessionInfo.txt`). The scripts load
   `effortlib` straight from `effortlib/` with pkgload, so no installation of the library is needed.
   Figures use the font *Open Sans* (falls back to the default sans font if missing).
2. **Python** (3.13 used) for `exploratory/04_sv_models` and `exploratory/08_sampling_rate`:
   `python -m venv .venv && .venv/bin/pip install -r requirements.txt`.
3. **Data**: copy your data into `data/` with this layout (details in [`data/README.md`](data/README.md)):

   ```
   data/thesis_data_main/31-participants-2026-09-06/tables/{trials,fatigue,calibration,questionnaire,run_summary}.csv
   data/thesis_data_main/vps-export-2026-09-28/analysis-cohort.json   (+ rest of the export)
   data/thesis_data_uploads1/upload-NNNN.json.gz                      (raw run uploads; also thesis_data_uploads2/)
   ```

   The default `data/` is resolved relative to the repository/library, not the working directory, so after cloning
   and copying the data everything runs from any folder. Data elsewhere: set `data_dir` in `config.yml`, or
   `export EFFORT_DATA_DIR=/path/to/data`, or pass `dir =` to a loader.

## Running

Each script writes tables and model fits to `out/` inside its own folder (git-ignored) and figures to the matching
`output/<base|exploratory>/<analysis>/` folder at the repository root (tracked; see [`output/`](#output)). Run single analyses with e.g.
`Rscript analyses/base/02_familiarisation/subjective_objective.R` (from any directory), or everything with
`./run_all.sh` (with `PYTHON=.venv/bin/python`). Analyses that read another analysis' outputs stop with a message
naming the analysis to run first. The first run parses the raw uploads once (several minutes) and caches the
result in `cache/` (git-ignored).

## Analyses

Base analyses produce the confirmatory and core descriptive results; exploratory analyses the robustness checks,
follow-ups, and appendix material. The scripts were written for an earlier draft of the thesis (models RV1-RV7);
the column *Thesis* gives the section of the current thesis each analysis belongs to. The values and figures of
record of the current thesis are those of `notebooks/`. The figures here are made in `base/07_figures`.

### `analyses/base/`

| Analysis | Main outputs | Thesis |
|---|---|---|
| `01_cohort_data_quality` - analysis cohort (31 runs; pilots excluded), sample, core choices, catch/anchor trials | `cohort_and_core.txt`, `cohort_flags.csv` | 2.1, 3.1 |
| `02_familiarisation` - effort ratings, execution, success; subjective vs objective demand (Holm contrasts) | `fam_trials.csv`, `fam_contrasts_holm.csv`, `fam_models.rds` | 3.1, 3.5, 3.6 |
| `03_choice_models` - GLMMs RV1-RV7: reward and effort slopes (H1, H2), exchange rate k and ratio k_grip/k_tap (H3) | `relval_models.rds`, `relative_valuation_by_model.csv` | 3.3, 3.4; App. B |
| `04_choice_behaviour` - choice summaries, choice time and conflict, changes of mind | `choice_summaries.csv`, `choice_pp.csv`, `choice_trials.csv` | 3.2, 3.8; C.2 |
| `05_effort_slope_difference` - effort x task interaction and task-specific slopes in RV1-RV7; RV1 interaction parameterisation | `effort_slope_difference.csv`, `rv1_interaction_parameterisation.csv` | 3.4; App. B |
| `06_fatigue` - fatigue by task and order, relative to own minimum, phases, task switch, timing | `fatigue_reports.csv`, `fatigue_transitions.csv`, `fatigue_models.rds` | 3.7; C.4 |
| `07_figures` - figures of an earlier draft, one script per figure (the closest current figure is in its README) | `output/base/07_figures/<script name>.pdf/.png` | cf. Figs. 3.2-3.4, A.1, A.2, A.6-A.8, A.13 |

### `analyses/exploratory/`

| Analysis | Main outputs | Thesis |
|---|---|---|
| `01_robustness` - ratio across 17 variants x RV2-RV4; slopes by task order | `robustness_ratio.csv`, `robustness_table.csv` | 3.4; B.3 |
| `02_bootstrap` - participant cluster bootstrap of k and the ratio (RV2, RV4) | `bootstrap_RV2.csv`, `bootstrap_RV4.csv` | 3.4; B.3 |
| `03_per_person` - conditional per-person slopes and exchange rates; Firth fits | `per_person_glmm_conditional.csv`, `per_person_firth.csv` | C.3 (cf. Fig. A.1) |
| `04_sv_models` - hierarchical SV models, iBIC, CV, parameter/model recovery, common-prior test (Python + R) | `sv_model_comparison.csv`, `sv_fits.csv`, `sv_common_prior.csv` | not in the current thesis (cf. 3.9, B.5) |
| `05_execution` - grip force at target, success, time to criterion by phase | `grip_force_by_target_phase.csv`, `exec_time_by_target_phase.csv` | 3.5 (cf. Fig. 3.3) |
| `06_capacity_anthropometrics` - absolute capacity, sex, hand span, compensation, person-level correlations (Holm) | `capacity_correlations.csv`, `person_level.csv` | 2.1; A.1 (cf. Fig. A.2) |
| `07_sensitivity_exclusions` - key results without participants flagged in the experimenter log | `sensitivity_choice_models.csv`, `sensitivity_familiarisation.csv` | 2.1, 3.4; B.3; 4.10 |
| `08_sampling_rate` - grip sensor sampling rate, packet loss, duplicates; per-trial transport check (Python) | `grip_sampling_rate.csv`, `connection_check_<id>.csv` | 2.3.1 |

Dependencies: base `04` and `05` need base `03`; exploratory `04` (`sv_person.R`) needs exploratory `03`;
exploratory `06` needs base `02`, `04` and exploratory `03`; `base/07_figures` needs the analyses whose outputs it
plots (listed in its README), so it runs last. `run_all.sh` respects this order.

## Random-effects structure comparison

`analyses/random_effects_tests.R` is a self-contained script that reproduces the random-effects structure comparison
for the main choice model. It fits three nested specifications (RV1, RV2, RV6) and performs likelihood-ratio tests,
AIC/BIC comparison, singularity checks, and computes exchange-rate ratios with delta-method confidence intervals.

**Usage:**

```
Rscript analyses/random_effects_tests.R
```

The script reads data via `effortlib::core_trials()` (using `EFFORT_DATA_DIR` or `config.yml`) and writes:
- `analyses/out/random_effects_models.rds` (fitted models)
- `analyses/out/random_effects_comparison.csv` (summary table)

**Models fitted:**
- **RV1**: `(1 + R + E | id)` — baseline with correlated random intercept, reward, and effort slopes
- **RV2**: `(1 + R + E | id) + (0 + G | id)` — RV1 plus uncorrelated random grip intercept (primary model)
- **RV6**: `(0 + tap + grip + R_t + R_g + E_t + E_g | id)` — maximal task-specific random slopes

**Tests:**
- LRT: RV1 vs RV2 (tests random grip intercept)
- LRT: RV2 vs RV6 (tests task-specific random slopes)
- Exchange-rate ratio k_grip/k_tap (coins per 10 pp effort) with 95% CI

Expected values for verification: RV2 ratio 1.571 [1.117, 2.210]; logLik RV1 = -1472.53, RV2 = -1414.35, RV6 = -1408.51 (singular).

## Person-level covariate tests

`analyses/covariate_tests.R` tests whether person-level characteristics ('knobs') modulate choice behavior on top of
the primary RV2 random-effects structure. For each covariate, the script adds task-specific intercept shifts and
interactions with relevant effort slopes, then performs likelihood-ratio tests vs RV2.

**Usage:**

```
Rscript analyses/covariate_tests.R
```

The script reads data via effortlib loaders (using `EFFORT_DATA_DIR` or `config.yml`) and writes:
- `analyses/out/covariate_models.rds` (fitted models)
- `analyses/out/covariate_lrt.csv` (LRT results vs RV2 with Holm correction)
- `analyses/out/covariate_terms_single.csv` (covariate x effort terms from one-at-a-time models)
- `analyses/out/covariate_fatigue_within_terms.csv` (within-person fatigue model terms)
- `analyses/out/covariate_terms_full.csv` (all covariate terms from FULL model)
- `analyses/out/covariate_core_effects.csv` (slopes and k ratios per model)
- `analyses/out/covariate_descriptives.csv` (covariate summary statistics)

**Covariates tested (z-scored or centered):**
- Hand span (cm)
- Log grip MVC (maximum voluntary contraction)
- Tapping calibration (tap response vigor)
- Hand-use level (questionnaire)
- Tapping experience level (questionnaire)
- Baseline fatigue (pre-task state)
- Task order (grip-first vs tap-first, centered)
- Within-person fatigue (trial-level deviations from person-task means + between-person means)

**Model structure per covariate:**
Each covariate model adds to RV2:
- Task-specific intercept shifts: `covariate:tap + covariate:grip`
- Interactions with relevant effort slopes (e.g., `hand_span:E_g` for grip-related, `tapcal:E_t` for tap-related, `fatigue:E_t + fatigue:E_g` for both)

**Tests:**
- LRT vs RV2 for each covariate model, with Holm correction across covariate models
- Delta AIC
- Covariate x effort interaction terms with Holm-adjusted p-values
- FULL model with all covariates
- Exchange-rate ratio k_grip/k_tap with delta-method CI per model

Expected values for verification: hand_use LRT chi2(3) = 7.47, p = .058; fat_within chi2(8) = 84.3; E_t:fat_w est = -0.163, p_holm = .047; ratios 1.51-1.66 across models, FULL = 1.62.

## Not included

- The study app (Flutter) and handgrip firmware, and any API tokens or server credentials.
- Participant data and all outputs except the figures in `output/` (git-ignored: `data/*`, `*.csv`, `*.rds`, `*.json.gz`, `*.sqlite`, `out/`, `cache/`).
- Material used only to check the earlier draft (reproduction of the draft's GLMM table, covariate-variant search for
  M3/M4, superseded figure versions); the current models give the same numbers through `base/03` and `base/05`.

## `output/`

`output/` mirrors `analyses/` (`output/base/<analysis>/`, `output/exploratory/<analysis>/`) and holds the figures each
analysis produces, as vector PDF and 300-dpi PNG. Figure code saves there via `save_fig()` / `save2()` (R) or
`effortlib.fig_dir()` (Python), so re-running a script updates the committed figure. Only `*.png`, `*.pdf` and `*.svg`
are tracked in `output/` (see `.gitignore`); tables, model fits and anything participant-level stay in the git-ignored
`out/` folders. Currently only `base/07_figures` produces figures; the other folders are placeholders (`.gitkeep`).
