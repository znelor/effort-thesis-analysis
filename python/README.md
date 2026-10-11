# effortlib (Python)

Minimal Python counterpart of the R library for the Python analyses (`analyses/exploratory/04_sv_models`, `analyses/exploratory/08_sampling_rate`):
same `config.yml`, same data folder rules (`dir=` argument > `EFFORT_DATA_DIR` > `config.yml` > `<repo>/data`),
same cohort definition. Functions: `data_dir`, `tables_dir`, `export_dir`, `upload_files`, `out_dir`,
`load_table`, `load_cohort`, `cohort_ids`, `read_upload`, `upload_run`, `iter_runs`,
`force_samples(trial, dedup=True)`, `core_for_models`. The analysis scripts add `python/` to `sys.path` themselves.
