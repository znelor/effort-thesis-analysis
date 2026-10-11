# effortlib (R)

Shared code for all analyses: data paths, loaders, derived variables, figure style, and model helpers.
Load it from the repository with `pkgload::load_all("effortlib")` (the analysis scripts do this through
`analyses/setup.R`), or install it with `R CMD INSTALL effortlib`.

## Where the data live

By default the data folder is **`<repo>/data/`**, resolved relative to the library location (the folder containing
`effortlib/`), not the working directory. Copy the data there with the layout in [`../data/README.md`](../data/README.md).
To use another location (first match wins):

1. `dir =` argument of any loader, e.g. `load_trials(dir = "/mnt/thesis_data")`
2. R option `options(effortlib.data_dir = "/mnt/thesis_data")`
3. environment variable `EFFORT_DATA_DIR=/mnt/thesis_data`
4. `data_dir:` in `config.yml` at the repository root (relative paths resolve against the repository root)

`effort_config()` shows the active settings; `data_dir()` stops with a hint if the folder is missing.

## Functions

| Area | Functions |
|---|---|
| Paths | `data_dir()`, `tables_dir()`, `export_dir()`, `upload_files()`, `repo_root()`, `out_dir()` (analysis' `out/`), `analysis_output(analysis, file)` (output of another analysis) |
| Tables | `load_trials()`, `load_fatigue()`, `load_calibration(wide = TRUE)`, `load_questionnaire()`, `load_baseline()`, `load_run_summary()`, `load_table(name)`; all restricted to the analysis cohort by default (`cohort_only = TRUE`) |
| Cohort | `load_cohort()` (all runs, inclusion flag, exclusion reason, pilot flag), `cohort_ids()` (31 upload_ids; pilots excluded) |
| Raw uploads | `read_upload(id)`, `upload_run(id)`, `force_samples(trial, dedup = TRUE)` (dedup by sensor sequence number), `raw_trial_features()`, `tap_trial_timing()`; raw-derived tables are cached in `<repo>/cache/` (use `refresh = TRUE` after changing the data) |
| Derived variables | `prepare_trials()` (all trials + raw features + task order, `G`, `period`, `order_gf`), `core_trials()` (60 core choices per task; `y`, `R`, `E` per 10 pp, `E0`, `R0`, side/display, `prog`, task-specific slopes `R_t`, `R_g`, `E_t`, `E_g`; check/anchor trials excluded), `prepare_fatigue()` (order, baseline fatigue, report counters, phase), `core_for_models()`, `load_participant_metadata()` (hand span, payment; merged with the experimenter log), `load_experimenter_log()`, `quality_flag_sets()`, `load_anthropometrics()` |
| Figure style | `FONT` (Open Sans), `mod_cols` (Okabe-Ito: tapping #0072B2, grip #D55E00), `mod_labels`, `theme_effort()`, `use_effort_style()`, `save_fig()` (PDF + 300-dpi PNG), `tagit()`, `bstats()`, `outl()`, `geom_whiskerbox()`, `est_panel()`, `ci_lmer()` |
| Models | `exchange_rate(m)` (k = -b_E/b_R per task, ratio grip/tap, delta-method CIs on the log scale), `cluster_bootstrap(d, formula, B)` (participant resampling), `holm_table()` |

The first call of `raw_trial_features()` parses all 31 raw uploads (several minutes); later calls read the cache.
