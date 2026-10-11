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

#' Participant metadata kept outside the app (<data>/participant_metadata.csv): study_id, spent_eur (compensation paid),
#' hand_span_cm, source_upload_id (link to the app run; may be empty). Returns NULL if the file is absent.
load_participant_metadata <- function(dir = NULL, file = "participant_metadata.csv") {
  p <- file.path(data_dir(dir), file)
  if (!file.exists(p)) return(NULL)
  x <- fread(p); stopifnot(all(c("study_id", "source_upload_id") %in% names(x))); x[]
}

#' Anthropometrics per analysed run (upload_id + measures, currently hand_span_cm), from participant_metadata.csv
#' (or a legacy anthropometrics.csv with an upload_id column). Rows without source_upload_id are dropped unless
#' assume_chronological = TRUE, which assigns them, in study_id order, to the cohort runs without a mapped row in
#' order of run start time (study ids were issued chronologically). That assumption is NOT applied by default.
load_anthropometrics <- function(dir = NULL, assume_chronological = FALSE, measures = "hand_span_cm") {
  m <- load_participant_metadata(dir)
  if (is.null(m)) {
    p <- file.path(data_dir(dir), "anthropometrics.csv"); if (!file.exists(p)) return(NULL)
    x <- fread(p); return(x[upload_id %in% cohort_ids(dir)])
  }
  m <- copy(m)[, upload_id := as.integer(source_upload_id)]
  if (assume_chronological) {
    co <- load_cohort(dir)[upload_id %in% cohort_ids(dir)][order(started_at)]
    free <- setdiff(co$upload_id, m$upload_id)
    todo <- m[is.na(upload_id)][order(study_id), study_id]
    if (length(todo) != length(free)) stop("Cannot assign chronologically: ", length(todo), " unmapped rows vs ", length(free), " unmapped runs")
    m[match(todo, study_id), upload_id := free]
    m[, mapping := ifelse(is.na(source_upload_id), "chronological (assumed)", "source_upload_id")]
  }
  m <- m[!is.na(upload_id) & upload_id %in% cohort_ids(dir)]
  m[, c("upload_id", intersect(measures, names(m))), with = FALSE]
}
