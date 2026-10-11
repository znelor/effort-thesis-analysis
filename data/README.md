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
└── participant_metadata.csv        participant records kept outside the app (see below)
```

### participant_metadata.csv

One row per participant (31), kept by the experimenter outside the study app. Read by
`effortlib::load_participant_metadata()` / `load_anthropometrics()` and used in `12_capacity_anthropometrics`.

| column | content |
|---|---|
| `study_id` | participant number 99001-99031, issued in chronological order of testing |
| `spent_eur` | compensation actually paid (EUR); empty for 99026-99031 |
| `hand_span_cm` | hand span (cm), all 31 |
| `source_upload_id` | `upload_id` of the participant's app run; empty for 99025-99031 |

**Mapping status (11 Oct 2026).** 24 rows link to runs through `source_upload_id` (344-371). Rows 99025-99031 have no
link; the unlinked analysed runs are 372-378. Lorenz states that study ids were issued chronologically, which would
map 99025-99031 to 372-378 in order. Checks: run start times for 344-371 increase with study_id, and 372-378 all
start after 371 in that order; sex and grip capacity fit the hand spans (the three largest spans, 21-23 cm, would
go to the three male runs 374/375/377, which have the largest MVCs). **But** for the 24 linked rows
`spent_eur - app bonus` is 10.00 EUR (22 rows) or 12.50 EUR (2 rows), whereas 99025 -> 372 would give 10.50 EUR
(15.00 paid vs. 4.50 bonus), and 99026 has no amount although run 373 has a bonus (5.00). Because of this
discrepancy the chronological mapping is **not applied by default**. It can be used as a sensitivity analysis:
`load_anthropometrics(assume_chronological = TRUE)` or `Rscript analyses/12_capacity_anthropometrics/capacity_anthro.R chrono`.
Once confirmed, enter the upload ids in `source_upload_id`; nothing else needs to change.

A legacy `anthropometrics.csv` (`upload_id` + measures) is also accepted if `participant_metadata.csv` is absent.

Only these three locations are read; the sub-folder names can be changed in `config.yml`
(`tables_subdir`, `export_subdir`, `uploads_glob`). To keep the data elsewhere, set `data_dir` in `config.yml`,
the environment variable `EFFORT_DATA_DIR`, or pass `dir =` to any loader.

Everything in this folder except this README and `.gitkeep` is ignored by git. Never commit participant data.
