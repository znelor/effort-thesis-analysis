# 01_cohort_data_quality: Cohort, data quality, and task understanding

**Question.** Which runs enter the analysis (31 main-study runs; pilots 333, 334, 337 and incomplete runs excluded), what does the core choice data set look like, and did participants understand the task (catch and anchor trials)?

**Thesis.** Sections 3.1 and 4.1

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `cohort_and_core.R` - cohort flags and exclusion reasons, trial counts, core choices, sample description
  `Rscript analyses/base/01_cohort_data_quality/cohort_and_core.R`
- `task_understanding_checks.R` - catch and anchor trial checks
  `Rscript analyses/base/01_cohort_data_quality/task_understanding_checks.R`

**Inputs.** tables (trials, run_summary, questionnaire), analysis-cohort.json, raw uploads (via effortlib::prepare_trials)

**Outputs.** `cohort_and_core.txt`, `cohort_flags.csv`
