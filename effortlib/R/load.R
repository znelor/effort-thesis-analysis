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

#' Experimenter log (<data>/experimenter_log.csv; authoritative for payments and the run link): id (= study_id),
#' upload_id, spent_eur, note (participant-level quality notes). Returns NULL if absent.
load_experimenter_log <- function(dir = NULL, file = "experimenter_log.csv") {
  p <- file.path(data_dir(dir), file)
  if (!file.exists(p)) return(NULL)
  x <- fread(p, colClasses = list(character = "note")); stopifnot(all(c("id", "upload_id", "spent_eur", "note") %in% names(x)))
  x[is.na(note), note := ""][]
}

#' Participant metadata (<data>/participant_metadata.csv: study_id, spent_eur, hand_span_cm, source_upload_id) merged
#' with the experimenter log when present: the log supplies upload_id (must agree with source_upload_id where both
#' exist) and the paid amount (spent_eur; the log overrides the metadata file), plus `note`. Returns NULL if absent.
load_participant_metadata <- function(dir = NULL, file = "participant_metadata.csv") {
  p <- file.path(data_dir(dir), file)
  if (!file.exists(p)) return(NULL)
  x <- fread(p); stopifnot(all(c("study_id", "source_upload_id") %in% names(x)))
  x[, upload_id := as.integer(source_upload_id)]; x[, mapping := ifelse(is.na(upload_id), NA_character_, "metadata")]
  lg <- load_experimenter_log(dir)
  if (!is.null(lg)) {
    x <- merge(x, lg[, .(study_id = id, log_upload_id = as.integer(upload_id), log_spent = spent_eur, note)], by = "study_id", all.x = TRUE)
    bad <- x[!is.na(upload_id) & !is.na(log_upload_id) & upload_id != log_upload_id]
    if (nrow(bad)) stop("experimenter_log.csv and participant_metadata.csv disagree on upload_id for study_id ", paste(bad$study_id, collapse = ", "))
    x[is.na(upload_id) & !is.na(log_upload_id), `:=`(upload_id = log_upload_id, mapping = "experimenter log")]
    x[, spent_eur_metadata := spent_eur]; x[!is.na(log_spent), spent_eur := log_spent]
    x[, c("log_upload_id", "log_spent") := NULL]
  }
  x[]
}

#' Anthropometrics per analysed run (upload_id + measures, currently hand_span_cm). Run links come from
#' source_upload_id and the experimenter log. assume_chronological = TRUE additionally assigns rows still without
#' a link, in study_id order, to unlinked cohort runs in order of run start (only needed without the log).
load_anthropometrics <- function(dir = NULL, assume_chronological = FALSE, measures = "hand_span_cm") {
  m <- load_participant_metadata(dir)
  if (is.null(m)) {
    p <- file.path(data_dir(dir), "anthropometrics.csv"); if (!file.exists(p)) return(NULL)
    x <- fread(p); return(x[upload_id %in% cohort_ids(dir)])
  }
  if (assume_chronological && anyNA(m$upload_id)) {
    co <- load_cohort(dir)[upload_id %in% cohort_ids(dir)][order(started_at)]
    free <- setdiff(co$upload_id, m$upload_id); todo <- m[is.na(upload_id)][order(study_id), study_id]
    if (length(todo) != length(free)) stop("Cannot assign chronologically: ", length(todo), " unlinked rows vs ", length(free), " unlinked runs")
    m[match(todo, study_id), `:=`(upload_id = free, mapping = "chronological (assumed)")]
  }
  m <- m[!is.na(upload_id) & upload_id %in% cohort_ids(dir)]
  m[, c("upload_id", intersect(measures, names(m))), with = FALSE]
}

#' Exclusion sets for sensitivity analyses, as upload_ids (participant notes themselves stay in the git-ignored log):
#' a = 99023; b = calibration-related notes (99002, 99006, 99013, 99023); c = every participant with a
#' non-payment note in the experimenter log.
quality_flag_sets <- function(dir = NULL) {
  lg <- load_experimenter_log(dir); if (is.null(lg)) stop("experimenter_log.csv not found")
  id2u <- function(i) lg[id %in% i, upload_id]
  flagged <- lg[nzchar(note) & !grepl("^paid from external budget$", note), id]
  list(a_99023 = id2u(99023), b_calibration = id2u(c(99002, 99006, 99013, 99023)), c_all_flagged = id2u(flagged))
}
