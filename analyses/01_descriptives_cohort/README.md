# 01_descriptives_cohort: Cohort, data quality, and task understanding

**Question.** Which runs enter the analysis (31 main-study runs; pilots 333, 334, 337 and incomplete runs excluded), what does the core choice data set look like, and did participants understand the task (catch and anchor trials)?

**Thesis.** Sections 3.1 and 4.1

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `cohort_and_core.R` - cohort flags and exclusion reasons, trial counts, core choices, sample description (replaces analysis/00_prepare.R and 01_extract_raw.py; the logic is now in effortlib)
  `Rscript analyses/01_descriptives_cohort/cohort_and_core.R`
- `task_understanding_checks.R` - catch/anchor trial checks (analysis/09_checks.R)
  `Rscript analyses/01_descriptives_cohort/task_understanding_checks.R`

**Inputs.** tables (trials, run_summary, questionnaire), analysis-cohort.json, raw uploads (via effortlib::prepare_trials)

**Outputs.** out/cohort_and_core.txt, out/cohort_flags.csv
