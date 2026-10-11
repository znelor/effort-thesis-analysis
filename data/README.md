# data/ - put the study data here (contents are git-ignored)

The data are not part of this repository. Copy them into this folder so that the layout looks like this
(it is what you get by extracting `thesis_data_main.zip`, `thesis_data_uploads1.zip`, and `thesis_data_uploads2.zip` here):

```
data/
├── thesis_data_main/
│   ├── 31-participants-2026-09-06/
│   │   └── tables/
│   │       ├── trials.csv          one row per trial (6,882 for the 31 analysed runs)
│   │       ├── fatigue.csv         fatigue reports (22 per participant)
│   │       ├── calibration.csv     long format: upload_id, measure, value (MVC, sustained grip, tap capacity)
│   │       ├── questionnaire.csv   long format: upload_id, section (baseline/final), item, value
│   │       └── run_summary.csv     one row per run (task order, durations, bonus, ...)
│   └── vps-export-2026-09-28/
│       ├── analysis-cohort.json    inclusion flags; pilot runs 333, 334, 337 are excluded
│       └── ...                     run-summary.json, schema.sql, upload-index.json, audits
├── thesis_data_uploads1/
│   └── upload-NNNN.json.gz         raw run uploads (one gzipped JSON per run: trials, force samples, tap events)
├── thesis_data_uploads2/
│   └── upload-NNNN.json.gz
└── anthropometrics.csv             OPTIONAL, not collected yet: upload_id + hand-size measures (see 12_capacity_anthropometrics)
```

Only these three locations are read; the sub-folder names can be changed in `config.yml`
(`tables_subdir`, `export_subdir`, `uploads_glob`). To keep the data elsewhere, set `data_dir` in `config.yml`,
the environment variable `EFFORT_DATA_DIR`, or pass `dir =` to any loader.

Everything in this folder except this README and `.gitkeep` is ignored by git. Never commit participant data.
