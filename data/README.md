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
`effortlib::load_participant_metadata()` / `load_anthropometrics()` and used in `analyses/exploratory/06_capacity_anthropometrics`.

| column | content |
|---|---|
| `study_id` | participant number 99001-99031, issued in chronological order of testing |
| `spent_eur` | compensation (EUR); superseded by `experimenter_log.csv` (99025 was mis-entered as 15.00; 99026-99031 empty) |
| `hand_span_cm` | hand span (cm), all 31 |
| `source_upload_id` | `upload_id` of the participant's app run; empty for 99025-99031 |

### experimenter_log.csv (authoritative; never commit)

Transcribed from the experimenter payment log. Columns: `id` (= study_id), `upload_id`, `spent_eur` (amount paid),
`note` (participant-level notes, e.g. calibration or device problems; read by `effortlib::quality_flag_sets()` for
`analyses/exploratory/07_sensitivity_exclusions`). Contact details are not stored.

**Run links.** 99001-99024 link to runs through `source_upload_id` (and the log agrees). 99025-99031 are **mapped by
chronological order, confirmed by Lorenz**, to runs 372-378: study ids were issued chronologically, run start times
of 344-378 increase with study id, and the paid amounts equal EUR 10.00 + the app's performance bonus for every
participant (bonus = 5 x earned points / 764, rounded to 0.50; recomputed from the trial table for 374-378, whose
end-of-run summary is missing), except 99020 and 99021 (EUR 12.50 base for prolonged sessions).
`load_participant_metadata()` takes `upload_id` and `spent_eur` from this log and stops if it contradicts
`source_upload_id`.

A legacy `anthropometrics.csv` (`upload_id` + measures) is also accepted if `participant_metadata.csv` is absent.

Only these three locations are read; the sub-folder names can be changed in `config.yml`
(`tables_subdir`, `export_subdir`, `uploads_glob`). To keep the data elsewhere, set `data_dir` in `config.yml`,
the environment variable `EFFORT_DATA_DIR`, or pass `dir =` to any loader.

Everything in this folder except this README and `.gitkeep` is ignored by git. Never commit participant data.
