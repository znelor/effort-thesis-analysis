## Raw run uploads (gzipped JSON, one per run) ---------------------------------------------------

#' Read one raw upload as a nested list
read_upload <- function(upload_id, dir = NULL) {
  f <- upload_files(dir)[as.character(upload_id)]
  if (is.na(f)) stop("No raw upload file for upload_id ", upload_id)
  jsonlite::fromJSON(paste(readLines(gzfile(f), warn = FALSE, encoding = "UTF-8"), collapse = "\n"), simplifyVector = FALSE)
}

#' The study run of an upload (list with counterbalance, trials, ...); accepts an upload_id or a read_upload() result
upload_run <- function(u, dir = NULL) {
  if (is.numeric(u)) u <- read_upload(u, dir)
  u$payload$participants[[1]]$study_runs[[1]]
}

#' Force samples of one raw trial; dedup = keep the first sample per sensor sequence number (duplicates are re-sent packets)
force_samples <- function(trial, dedup = TRUE) {
  fs <- trial$force_samples
  if (!length(fs)) return(data.table())
  g <- function(k) vapply(fs, function(s) if (is.null(s[[k]])) NA_real_ else as.numeric(s[[k]]), 0)
  x <- data.table(t_ms = g("t_ms"), force = g("measured_force"), holding = g("holding") == 1,
                  seq = g("sensor_seq"), device_time_us = g("sensor_device_time_us"), rate_hz = g("sensor_sample_rate_hz"))
  if (dedup) x <- x[is.na(seq) | !duplicated(seq)]
  x
}

.nz <- function(x) if (is.null(x)) NA else x

#' Per-trial presentation and execution features from the raw uploads (analysis cohort). Cached in cache/;
#' use refresh = TRUE after changing the data folder. Grip ratios use all stored samples (as in the thesis).
raw_trial_features <- function(refresh = FALSE, dir = NULL) {
  cf <- cache_path("raw_trial_features.csv")
  if (file.exists(cf) && !refresh) return(fread(cf))
  rows <- list()
  for (uid in cohort_ids(dir)) {
    run <- upload_run(uid, dir); cb <- run$counterbalance
    for (i in seq_along(run$trials)) {
      t <- run$trials[[i]]; tgt <- .nz(t$target_value); ok <- !is.na(tgt) && tgt != 0
      r <- list(upload_id = uid, overall_ordinal = i, modality = t$modality, trial_kind = t$trial_kind, trial_index = t$trial_index,
                display_first = if (length(t$display_order)) t$display_order[[1]] else NA,
                mirror = .nz(cb$choice_offer_mirror), fam_list = .nz(cb$familiarization_list_id),
                target_value = tgt, success = .nz(t$success), effort_pct = .nz(t$selected_option$effort_percent))
      if (length(t$force_samples)) {
        fs <- force_samples(t, dedup = FALSE); f <- fs$force; f[is.na(f)] <- 0; h <- f[fs$holding %in% TRUE]
        above <- if (ok) f[f >= tgt] else numeric()
        r <- c(r, list(n_force = length(f), peak_ratio = if (ok) max(f) / tgt else NA, hold_n = length(h),
                       hold_mean_ratio = if (length(h) && ok) mean(h) / tgt else NA,
                       hold_median_ratio = if (length(h) && ok) stats::median(h) / tgt else NA,
                       above_mean_ratio = if (length(above)) mean(above) / tgt else NA,
                       frac_samples_above = length(above) / length(f), exec_ms = fs$t_ms[nrow(fs)]))
      }
      if (t$modality == "tap") r$n_tap_events <- length(t$tap_events)
      rows[[length(rows) + 1]] <- as.data.table(lapply(r, function(v) if (is.null(v)) NA else v))
    }
  }
  x <- rbindlist(rows, fill = TRUE); fwrite(x, cf); x
}

#' Per tap trial: n tap events, first/last tap time (s from execution start), required taps, success. Cached.
tap_trial_timing <- function(refresh = FALSE, dir = NULL) {
  cf <- cache_path("tap_trial_timing.csv")
  if (file.exists(cf) && !refresh) return(fread(cf))
  rows <- list()
  for (uid in cohort_ids(dir)) for (t in upload_run(uid, dir)$trials) if (t$modality == "tap") {
    ev <- t$tap_events; n <- length(ev)
    rows[[length(rows) + 1]] <- data.table(upload_id = uid, trial_kind = t$trial_kind, trial_index = t$trial_index,
      target = t$selected_option$effort_percent, n_ev = n, t_first = if (n) ev[[1]]$t_ms / 1000 else NA_real_,
      t_last = if (n) ev[[n]]$t_ms / 1000 else NA_real_, target_taps = if (n) .nz(ev[[n]]$target_taps) else NA, success = .nz(t$success))
  }
  x <- rbindlist(rows); fwrite(x, cf); x
}
