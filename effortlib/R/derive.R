## Derived variables ------------------------------------------------------------------------

#' All trials of the cohort merged with raw presentation/execution features and run-level variables.
#' Adds: id (factor), G (1 = grip), period (1 = second task block), order_gf (1 = grip first).
prepare_trials <- function(dir = NULL) {
  key <- data_dir(dir)
  if (!is.null(.memo[[key]])) return(copy(.memo[[key]]))
  tr <- load_trials(dir = dir); rs <- load_run_summary(dir = dir)
  stopifnot(length(unique(tr$upload_id)) == length(cohort_ids(dir)))
  raw <- raw_trial_features(dir = dir)
  tr <- merge(tr, raw[, .(upload_id, overall_ordinal, display_first, mirror, fam_list,
                          hold_mean_ratio, hold_median_ratio, peak_ratio, frac_samples_above,
                          exec_ms, n_tap_events, raw_modality = modality, raw_effort = effort_pct)],
              by = c("upload_id", "overall_ordinal"), all.x = TRUE)
  stopifnot(all(tr$modality == tr$raw_modality))
  tr <- merge(tr, rs[, .(upload_id, task_order, completion_metadata_complete)], by = "upload_id")
  tr[, id := factor(upload_id)]
  tr[, G := as.numeric(modality == "grip")]
  tr[, period := as.numeric((modality == "grip") == (task_order == "tap_first"))]   # 1 = second block
  tr[, order_gf := as.numeric(task_order == "grip_first")]
  .memo[[key]] <- copy(tr)
  tr[]
}
.memo <- new.env()

#' Core choice trials (offer_category == "core"; check/anchor trials excluded) with model variables:
#' y (hard option chosen), R/E = extra reward (coins) and extra effort (per 10 pp), E0/R0 = lower-demand option,
#' hard_right, reward_top, prog (within-block progression), tap, and task-specific slopes R_t, R_g, E_t, E_g.
core_trials <- function(trials = NULL, dir = NULL) {
  tr <- if (is.null(trials)) prepare_trials(dir) else trials
  d <- copy(tr[offer_category == "core"])
  d[, y := as.integer(as.logical(hard_chosen))]
  d[, R := extra_reward]; d[, E := extra_effort_pct / 10]
  d[, E0 := easy_effort_pct / 10]; d[, R0 := easy_reward_coins]
  d[, hard_right := as.numeric(hard_side == "right")]
  d[, reward_top := as.numeric(display_first == "reward")]
  d[, prog := (trial_index - 38.5) / 76]
  d[, tap := 1 - G]
  d[, `:=`(R_t = R * tap, R_g = R * G, E_t = E * tap, E_g = E * G)]
  if (nrow(d) != 60 * 2 * length(unique(d$upload_id))) warning("Unexpected number of core trials: ", nrow(d))
  d[]
}

#' Input for the subjective-value models: one row per core choice (id, modality, y, Eh, Ee, Rh, Re, prog, period)
core_for_models <- function(core = NULL, dir = NULL) {
  d <- if (is.null(core)) core_trials(dir = dir) else core
  d[, .(id = upload_id, modality, y, Eh = hard_effort_pct, Ee = easy_effort_pct, Rh = hard_reward_coins, Re = easy_reward_coins, prog, period)]
}

#' Fatigue reports with task order, baseline fatigue, report counters, period and phase.
#' as_factors = FALSE returns id as integer and task_order/modality/period as character
#' (identical to reading the former fatigue_prepared.csv).
prepare_fatigue <- function(as_factors = TRUE, dir = NULL) {
  f <- load_fatigue(dir = dir); rs <- load_run_summary(dir = dir); q <- load_questionnaire(dir = dir)
  base <- q[section == "baseline" & item == "state_fatigue", .(upload_id, base_fatigue = as.numeric(value))]
  f <- merge(f, rs[, .(upload_id, task_order)], by = "upload_id"); f <- merge(f, base, by = "upload_id")
  setorder(f, upload_id, minutes_from_run_start)
  f[, prompt_all := seq_len(.N), by = upload_id]                  # 1..22
  f[, prompt_block := seq_len(.N), by = .(upload_id, modality)]   # 1..11
  f[, G := as.numeric(modality == "grip")]
  f[, period := factor(ifelse((modality == "grip") == (task_order == "grip_first"), "first", "second"), c("first", "second"))]
  f[, phase := ifelse(grepl("Familiarization", top_level_phase), "familiarisation", "choice")]
  f[, id := factor(upload_id)]; f[, task_order := factor(task_order, c("tap_first", "grip_first"))]
  f[, modality := factor(modality, c("tap", "grip"))]
  if (!as_factors) f[, `:=`(id = as.integer(as.character(id)), task_order = as.character(task_order),
                             modality = as.character(modality), period = as.character(period))]
  f[]
}
