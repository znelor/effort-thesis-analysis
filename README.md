# Effort valuation in gripping and tapping - thesis analysis code

Analysis code for Lorenz's master's thesis *[TODO: thesis title]*. Thirty-one adults made 60 core choices per task
between a lower-demand option with fewer coins and a higher-demand option with more coins, once in a **grip task**
(portable handgrip device) and once in a **tapping task** (smartphone), with effort expressed relative to individually
calibrated capacity, and performed the chosen action after every choice (within-person design, task order
counterbalanced). Hypotheses: larger rewards increase (H1) and larger efforts decrease (H2) choices of the
higher-demand option; the effort-to-reward exchange rate k = -b_E/b_R is higher for gripping than for tapping (H3).

This repository contains **code only**. No participant data, outputs, or the study app (source or credentials) are included.

## Layout

```
effortlib/        R package: data paths/config, loaders, raw uploads, derived variables, figure style, model helpers
python/effortlib/ Python counterpart (paths, loaders, raw uploads, core_for_models) for the Python analyses
analyses/NN_*/    one folder per analysis: README (question, inputs, outputs, thesis section), script(s), out/ (git-ignored)
analyses/setup.R  sourced by every R script: loads effortlib from this repository, sets the theme, defines out/
data/             put the data here (git-ignored except README.md) - see data/README.md
config.yml        data folder and data layout settings
run_all.sh        runs everything in dependency order
```

## Setup

1. **R** (4.5.0 used): `Rscript install_packages.R` (package versions in `sessionInfo.txt`). The scripts load
   `effortlib` straight from `effortlib/` with pkgload, so no installation of the library is needed.
   Figures use the font *Open Sans* (falls back to the default sans font if missing).
2. **Python** (3.13 used) for `11_sv_models` and `13_sampling_rate`:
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

Each script writes to `out/` inside its own folder. Run single analyses with e.g.
`Rscript analyses/07_familiarisation/familiarisation_modality.R` (from any directory), or everything with
`./run_all.sh` (with `PYTHON=.venv/bin/python`). Analyses that read another analysis' outputs stop with a message
naming the analysis to run first. The first run parses the raw uploads once (several minutes) and caches the
result in `cache/` (git-ignored).

## Analyses

| Folder | What it does | Main outputs | Thesis |
|---|---|---|---|
| `01_descriptives_cohort` | analysis cohort (31 runs; pilots excluded), sample, data quality, catch/anchor trials | `cohort_and_core.txt`, `cohort_flags.csv` | 3.1, 4.1 |
| `02_table5_reproduction` | original GLMM sequence M1-M4 (effort-slope difference) and M3/M4 covariate variants | `table5_reproduction.csv`, `table5_models.rds` | 4.5, 4.7; Table 4.5; Fig. 4.7; Tables A1-A2 |
| `03_exchange_rate` | exchange rate k per task and grip/tap ratio in RV1-RV7 (delta method, profile LRT) | `relative_valuation_by_model.csv`, `relval_models.rds` | 4.6; Table 4.4; Fig. 4.6 |
| `04_bootstrap` | participant cluster bootstrap of k and the ratio (RV2, RV4) | `bootstrap_RV2.csv`, `bootstrap_RV4.csv` | 4.6; Table A3 |
| `05_per_person` | conditional per-person exchange rates; Firth fits | `per_person_glmm_conditional.csv` | 4.6; Fig. A1 |
| `06_robustness` | ratio across 17 variants x RV2-RV4 | `robustness_ratio.csv`, `robustness_table.csv` | 4.8; Fig. 4.8 |
| `07_familiarisation` | ratings, execution, tap rate, realised intensity, success; subjective vs objective with Holm contrasts | `fam_trials_v5.csv`, `fam_contrasts_holm.csv` | 4.2-4.3; Tables 4.1-4.2; Figs. 4.1-4.2 |
| `08_fatigue` | fatigue by task/order, relative to own minimum, phases, task switch, timing | `fatigue_v5.csv`, `fatigue_transitions.csv`, `session_timing.csv` | 4.10; Figs. 4.10-4.11 |
| `09_choice_behaviour` | choice summaries, choice time and conflict, changes of mind | `choice_summaries.csv`, `choice_pp.csv` | 4.4; Table 4.3; Fig. 4.3 |
| `10_execution` | grip force at target and execution time by phase; tapping time to criterion | `grip_force_by_target_phase.csv`, `exec_time_by_target_phase.csv` | 4.11; Fig. 4.12; Table A4 |
| `11_sv_models` | hierarchical SV models (linear/parabolic/exponential/hyperbolic, +bias), iBIC, CV, parameter/model recovery, common-prior test (Python) | `sv_model_comparison.csv`, `sv_fits.csv`, `sv_common_prior.csv` | 4.9; Table 4.6; Fig. 4.9 |
| `12_capacity_anthropometrics` | absolute capacity, sex, hand span, compensation, person-level correlations (Holm) | `capacity_correlations.csv`, `person_level_v5.csv` | 4.12; Fig. 4.13 |
| `13_sampling_rate` | grip sensor sampling rate, packet loss, duplicates (Python) | `grip_sampling_rate.csv` | 3.2 |
| `figures` | final v3/v4/v5 figure scripts | `out/v3`, `out/v4`, `out/v5` | Chapter 4, Appendix A |

Dependencies between analyses: 09 needs 03; 11 (`sv_person.R`) needs 05; 12 needs 05, 07, 09; `figures` needs the
analyses whose outputs they plot. `run_all.sh` respects this order.

## Not included

- The study app (Flutter) and handgrip firmware, and any API tokens or server credentials.
- Participant data and all outputs (git-ignored: `data/*`, `*.csv`, `*.rds`, `*.json.gz`, `*.sqlite`, `out/`, `cache/`).
- `analysis/06_figures.R` (v2 figures, superseded by the v3-v5 figure scripts).
