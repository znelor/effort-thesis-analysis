## Loaders for the exported tables and the analysis cohort ------------------------------------
## Every loader takes `dir` (data folder; default from config, see data_dir()).

#' Read one table (trials, fatigue, calibration, questionnaire, run_summary); cohort_only keeps the 31 analysed runs
load_table <- function(name, cohort_only = TRUE, dir = NULL) {
  x <- fread(file.path(tables_dir(dir), paste0(name, ".csv")))
  if (cohort_only && "upload_id" %in% names(x)) x <- x[upload_id %in% cohort_ids(dir)]
  x
}
load_trials        <- function(cohort_only = TRUE, dir = NULL) load_table("trials", cohort_only, dir)
load_fatigue       <- function(cohort_only = TRUE, dir = NULL) load_table("fatigue", cohort_only, dir)
load_questionnaire <- function(cohort_only = TRUE, dir = NULL) load_table("questionnaire", cohort_only, dir)
load_run_summary   <- function(cohort_only = TRUE, dir = NULL) load_table("run_summary", cohort_only, dir)

#' Calibration values; wide = one row per participant with one column per measure
load_calibration <- function(wide = TRUE, cohort_only = TRUE, dir = NULL) {
  x <- load_table("calibration", cohort_only, dir)
  if (wide) dcast(x, upload_id ~ measure, value.var = "value") else x
}

#' Baseline questionnaire, one row per participant (items as character columns)
load_baseline <- function(cohort_only = TRUE, dir = NULL) {
  q <- load_questionnaire(cohort_only, dir)
  dcast(q[section == "baseline"], upload_id ~ item, value.var = "value")
}

#' All uploaded runs with inclusion flag, exclusion reason, and pilot flag (vps export analysis-cohort.json)
load_cohort <- function(dir = NULL) {
  j <- jsonlite::fromJSON(file.path(export_dir(dir), "analysis-cohort.json"))
  r <- as.data.table(j$runs)
  r[, pilot := upload_id %in% j$pilot_upload_ids]
  attr(r, "criterion") <- j$criterion
  r
}

#' upload_ids of the main analysis cohort: include_in_main_trial_analysis and not a pilot run (cached per data folder)
cohort_ids <- local({
  cache <- list()
  function(dir = NULL, refresh = FALSE) {
    key <- data_dir(dir)
    if (is.null(cache[[key]]) || refresh) {
      r <- load_cohort(dir); ids <- sort(r[include_in_main_trial_analysis == TRUE & !pilot, upload_id])
      if (length(ids) != 31) warning("Analysis cohort has ", length(ids), " runs (thesis: 31).")
      cache[[key]] <<- ids
    }
    cache[[key]]
  }
})

#' Optional anthropometrics (e.g. hand size) in <data>/anthropometrics.csv with column upload_id plus measures
#' (e.g. hand_length_mm, hand_width_mm). Not collected in the study app; returns NULL if the file is absent.
load_anthropometrics <- function(dir = NULL, file = "anthropometrics.csv") {
  p <- file.path(data_dir(dir), file)
  if (!file.exists(p)) return(NULL)
  x <- fread(p); stopifnot("upload_id" %in% names(x)); x[upload_id %in% cohort_ids(dir)]
}
