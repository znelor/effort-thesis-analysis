## Refactored from analysis/15_fatigue_v5.R
## v5 item 2: fatigue absolute vs relative-to-minimum; familiarisation vs choice split; order; timing from timestamps
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); suppressPackageStartupMessages({library(emmeans)})
emm_options(lmer.df = "satterthwaite", lmerTest.limit = 5000)

sink(file.path(out, "15_fatigue_v5.txt"), split = TRUE)
f <- prepare_fatigue(as_factors = FALSE)
rs <- load_table("run_summary")
tr <- prepare_trials()
f[, task_order := factor(task_order, c("tap_first", "grip_first"))][, modality := factor(modality, c("tap", "grip"))][, id := factor(id)]
f[, phase := factor(phase, c("familiarisation", "choice"))]
## relative fatigue: minus each person's lowest of the 22 in-task reports
f[, fmin := min(fatigue), by = id][, rel := fatigue - fmin]
cat("Person minimum (22 reports): mean", round(mean(unique(f[, .(id, fmin)])$fmin), 1), "SD", round(sd(unique(f[, .(id, fmin)])$fmin), 1),
    "; position of minimum (report index) median:", median(f[, .(pos = prompt_all[which.min(fatigue)]), by = id]$pos), "\n")
print(f[, .(pos = prompt_all[which.min(fatigue)]), by = .(id, task_order)][, .(n_min_in_first3 = sum(pos <= 3), n_min_block2 = sum(pos >= 12), n = .N), by = task_order])
## time variables
f[, t_rec := as.POSIXct(recorded_at)]
setorder(f, id, prompt_all); f[, gap_min := c(NA, diff(as.numeric(t_rec)) / 60), by = id]
f[, elapsed := minutes_from_run_start]
cat("\nMinutes between consecutive reports (10 trials): median", round(median(f$gap_min, na.rm = TRUE), 2), "IQR", paste(round(quantile(f$gap_min, c(.25, .75), na.rm = TRUE), 2), collapse = "-"), "\n")
print(f[!is.na(gap_min), .(median_gap = round(median(gap_min), 2)), by = .(modality, phase)])
## breaks from trial timestamps
tr[, t0 := as.POSIXct(started_at)][, t1 := as.POSIXct(completed_at)]
setorder(tr, upload_id, overall_ordinal)
tr[, blk := ifelse(period == 0, 1, 2)]
br <- tr[, .(fam_end1 = max(t1[blk == 1 & trial_kind == "familiarization"]), ch_start1 = min(t0[blk == 1 & trial_kind == "choice"]),
             end1 = max(t1[blk == 1]), start2 = min(t0[blk == 2]),
             fam_end2 = max(t1[blk == 2 & trial_kind == "familiarization"]), ch_start2 = min(t0[blk == 2 & trial_kind == "choice"]),
             first = min(t0), last = max(t1), task_order = task_order[1]), by = upload_id]
br[, `:=`(break_switch = as.numeric(difftime(start2, end1, units = "mins")),
          gap_fc1 = as.numeric(difftime(ch_start1, fam_end1, units = "mins")), gap_fc2 = as.numeric(difftime(ch_start2, fam_end2, units = "mins")),
          task_min = as.numeric(difftime(last, first, units = "mins")))]
br <- merge(br, rs[, .(upload_id, duration_min)], by = "upload_id")
cat("\nBreak at task switch (last trial block 1 -> first trial block 2, min; includes calibration? see note):\n"); print(summary(br$break_switch))
cat("Gap familiarisation -> choice (min), block 1 / block 2:\n"); print(summary(br$gap_fc1)); print(summary(br$gap_fc2))
cat("Time from first to last motor trial (min):\n"); print(summary(br$task_min))
cat("Run duration (run_summary, min):\n"); print(summary(br$duration_min))
print(br[, .(n = .N, switch_break = round(mean(break_switch), 2), task_min = round(mean(task_min), 1), sd_task = round(sd(task_min), 1), dur = round(mean(duration_min), 1)), by = task_order])
print(t.test(task_min ~ task_order, br)); print(t.test(break_switch ~ task_order, br))
## block durations
bd <- tr[, .(dur = as.numeric(difftime(max(t1), min(t0), units = "mins"))), by = .(upload_id, modality)]
cat("Block duration (min) by task:\n"); print(bd[, .(mean = round(mean(dur), 2), sd = round(sd(dur), 2)), by = modality]); bdw <- dcast(bd, upload_id ~ modality, value.var = "dur"); print(t.test(bdw$grip, bdw$tap, paired = TRUE))
fwrite(br, file.path(out, "session_timing.csv"))

ci <- function(m, keep) { s <- summary(m)$coefficients[keep, , drop = FALSE]
  data.table(term = keep, est = s[, 1], lo = s[, 1] - qt(.975, s[, 3]) * s[, 2], hi = s[, 1] + qt(.975, s[, 3]) * s[, 2], p = s[, 5]) }
f[, pb_c := prompt_block - mean(prompt_block)]
## (1) no split, absolute vs relative
for (v in c("fatigue", "rel")) {
  m0 <- lmer(as.formula(paste(v, "~ modality * task_order + pb_c + (1 + G | id)")), f)
  cat("\n=== No split,", v, "===\n"); print(ci(m0, rownames(summary(m0)$coefficients)), digits = 3)
  print(as.data.frame(summary(contrast(emmeans(m0, ~ modality | task_order, data = as.data.frame(f)), "revpairwise"), infer = TRUE, adjust = "holm")))
}
## (2) split familiarisation vs choice: phase main effect and interactions, with position within phase
f[, pos_phase := seq_len(.N), by = .(id, modality, phase)]; f[, pp_c := pos_phase - mean(pos_phase), by = phase]
m_ns <- lmer(fatigue ~ modality * task_order + pb_c + (1 + G | id), f, REML = FALSE)
m_sp <- lmer(fatigue ~ modality * task_order * phase + phase:pp_c + (1 + G | id), f, REML = FALSE)
cat("\n=== Split model (ML): fatigue ~ modality*order*phase + phase:position-in-phase ===\n"); print(ci(m_sp, rownames(summary(m_sp)$coefficients)), digits = 3)
cat("AIC no split", round(AIC(m_ns), 1), "split", round(AIC(m_sp), 1), "; BIC", round(BIC(m_ns), 1), round(BIC(m_sp), 1), "\n"); print(anova(m_ns, m_sp))
m_spr <- lmer(rel ~ modality * task_order * phase + phase:pp_c + (1 + G | id), f)
cat("\nSplit model, relative fatigue:\n"); print(ci(m_spr, rownames(summary(m_spr)$coefficients)), digits = 3)
em <- emmeans(m_sp, ~ modality | task_order * phase, data = as.data.frame(f))
cat("\nGrip - tap by order x phase (Holm over 4):\n"); print(as.data.frame(summary(contrast(em, "revpairwise", by = c("task_order", "phase")), infer = TRUE, adjust = "none")) |> within(p_holm <- p.adjust(p.value, "holm")))
## (3) changes at transitions: familiarisation -> choice (reports 3->4, 14->15) and task switch (11->12)
w <- dcast(f, id + task_order ~ prompt_all, value.var = "fatigue")
tr_ch <- rbind(w[, .(id, task_order, transition = "fam->choice, block 1", change = `4` - `3`)], w[, .(id, task_order, transition = "task switch", change = `12` - `11`)],
               w[, .(id, task_order, transition = "fam->choice, block 2", change = `15` - `14`)])
tc <- tr_ch[, .(n = .N, mean = mean(change), lo = t.test(change)$conf.int[1], hi = t.test(change)$conf.int[2], p = t.test(change)$p.value), by = .(transition, task_order)]
tc[, p_holm := p.adjust(p, "holm")]; cat("\nChange in fatigue at transitions (Holm over 6):\n"); print(tc, digits = 3)
## typical change between consecutive reports within phases, for comparison
f[, d_prev := c(NA, diff(fatigue)), by = id]
cat("Mean change between consecutive reports within the same phase (excluding transitions):", round(mean(f[!prompt_all %in% c(1, 4, 12, 15), d_prev], na.rm = TRUE), 2), "\n")
## recovery at switch vs break duration
sw <- merge(tr_ch[transition == "task switch"], br[, .(id = factor(upload_id), break_switch)], by = "id")
cat("\nSwitch break duration vs fatigue change (Spearman):\n"); print(cor.test(sw$break_switch, sw$change, method = "spearman", exact = FALSE))
sm <- lm(change ~ break_switch + task_order, sw); print(round(summary(sm)$coefficients, 3))
fwrite(tr_ch, file.path(out, "fatigue_transitions.csv"))
## (4) elapsed time instead of report index
f[, el10 := (elapsed - mean(elapsed)) / 10]
m_el <- lmer(fatigue ~ modality * task_order + el10 + (1 + G | id), f, REML = FALSE)
m_el2 <- lmer(fatigue ~ modality * task_order + el10 + pb_c + (1 + G | id), f, REML = FALSE)
cat("\n=== Elapsed time (per 10 min) ===\n"); print(ci(m_el, rownames(summary(m_el)$coefficients)), digits = 3)
cat("AIC: report-in-block", round(AIC(m_ns), 1), " elapsed", round(AIC(m_el), 1), " both", round(AIC(m_el2), 1), "\n"); print(ci(m_el2, c("el10", "pb_c")), digits = 3)
## within-block time (minutes since block start) and gap since previous report
f[, blk_start := min(elapsed), by = .(id, modality)][, in_blk := elapsed - blk_start]
m_gap <- lmer(fatigue ~ modality * task_order + pb_c + scale(gap_min) + (1 + G | id), f[!is.na(gap_min)])
cat("Gap since previous report (z) effect:\n"); print(ci(m_gap, "scale(gap_min)"), digits = 3)
## session duration and fatigue
pm <- f[, .(mean_f = mean(fatigue), last = fatigue[prompt_all == 22]), by = .(id, task_order)]
pm <- merge(pm, br[, .(id = factor(upload_id), task_min, duration_min)], by = "id")
cat("\nSession (first-last trial) duration vs mean fatigue, Spearman:\n"); print(cor.test(pm$task_min, pm$mean_f, method = "spearman", exact = FALSE)$estimate); print(cor.test(pm$task_min, pm$mean_f, method = "spearman", exact = FALSE)$p.value)
cat("vs final report:\n"); ct2 <- cor.test(pm$task_min, pm$last, method = "spearman", exact = FALSE); print(c(ct2$estimate, p = ct2$p.value))
fwrite(f, file.path(out, "fatigue_v5.csv"))
saveRDS(list(m_sp = m_sp, m_ns = m_ns, m_spr = m_spr, m_el = m_el), file.path(out, "fatigue_models.rds"))
sink()
