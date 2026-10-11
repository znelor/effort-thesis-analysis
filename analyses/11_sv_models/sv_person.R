## Refactored from analysis/17b_sv_person.R
## v5 item 4 follow-up: person-level parameters of the SV models, link to GLMM exchange rate; figure
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressPackageStartupMessages(library(lmerTest)); sink(file.path(out, "17b_sv_person.txt"), split = TRUE)
fz <- fread(file.path(out, "sv_fits.csv")); mc <- fread(file.path(out, "sv_model_comparison.csv"))
mc[, dIBIC := iBIC - min(iBIC), by = modality][, dCV := cvLL - max(cvLL), by = modality]
cat("Model comparison (iBIC lower = better; CV-LL higher = better):\n"); print(mc[order(modality, iBIC), .(modality, model, iBIC = round(iBIC, 1), dIBIC = round(dIBIC, 1), sumLL = round(sumLL, 1), cvLL = round(cvLL, 1), dCV = round(dCV, 1))])
cat("\nSum over modalities:\n"); print(mc[, .(iBIC = sum(iBIC), cvLL = sum(cvLL)), by = model][order(iBIC)][, `:=`(dIBIC = iBIC - min(iBIC))][])
## per-person best by Laplace log evidence
best <- fz[, .SD[which.max(logev)], by = .(id, modality)]
cat("\nPer participant x task, model with highest Laplace evidence:\n"); print(dcast(best[, .N, by = .(modality, model)], model ~ modality, value.var = "N", fill = 0))
best2 <- fz[!grepl("bias", model), .SD[which.max(logev)], by = .(id, modality)]
cat("Without bias variants:\n"); print(dcast(best2[, .N, by = .(modality, model)], model ~ modality, value.var = "N", fill = 0))
## exchange-rate link: linear+bias k per 10 pp; parabolic+bias marginal cost
for (m in c("linear+bias", "parabolic+bias", "linear")) {
  w <- dcast(fz[model == m], id ~ modality, value.var = "logk"); w[, r := grip - tap]
  wt <- wilcox.test(w$grip, w$tap, paired = TRUE, exact = FALSE); tt <- t.test(w$grip, w$tap, paired = TRUE)
  cat(sprintf("\n%s: median k tap %.2f, grip %.2f (coins per unit effort fraction); population exp(mu) tap %.2f grip %.2f; grip > tap in %d/31; median ratio %.2f; mean log ratio %.2f [%.2f, %.2f] -> ratio %.2f [%.2f, %.2f], p = %.3g; Wilcoxon p = %.3g\n",
              m, exp(median(w$tap)), exp(median(w$grip)), exp(mc[model == m & modality == "tap", mu_logk]), exp(mc[model == m & modality == "grip", mu_logk]),
              sum(w$r > 0), exp(median(w$r)), tt$estimate, tt$conf.int[1], tt$conf.int[2], exp(tt$estimate), exp(tt$conf.int[1]), exp(tt$conf.int[2]), tt$p.value, wt$p.value))
}
cat("\nlinear+bias, k per 10 pp (exp(mu)/10): tap", round(exp(mc[model == "linear+bias" & modality == "tap", mu_logk]) / 10, 3), " grip", round(exp(mc[model == "linear+bias" & modality == "grip", mu_logk]) / 10, 3), "\n")
## parabolic+bias: marginal cost per 10 pp at effort e = 2 k e * 0.1 coins; at 20%, 50%, 80%
pk <- exp(mc[model == "parabolic+bias", setNames(mu_logk, modality)])
for (e in c(.2, .5, .8)) cat(sprintf("parabolic+bias population marginal cost of +10 pp at %d%%: tap %.2f, grip %.2f coins\n", 100 * e, 2 * pk["tap"] * e * .1, 2 * pk["grip"] * e * .1))
cat("parabolic+bias population bias (log-odds toward higher-demand option): tap", round(mc[model == "parabolic+bias" & modality == "tap", mu_bias], 2), "grip", round(mc[model == "parabolic+bias" & modality == "grip", mu_bias], 2), "\n")
## correlation of per-person linear+bias log k with GLMM conditional log k
ppk <- fread(analysis_output("05_per_person", "per_person_glmm_conditional.csv"))
w <- dcast(fz[model == "linear+bias"], id ~ modality, value.var = "logk"); w <- merge(w, ppk, by = "id")
ok <- w$k_tap > 0 & w$k_grip > 0
cat("\nSpearman: linear+bias log k vs GLMM conditional k: tap", round(cor(w$tap[ok], log(w$k_tap[ok]), method = "spearman"), 2), " grip", round(cor(w$grip[ok], log(w$k_grip[ok]), method = "spearman"), 2), " (n =", sum(ok), ")\n")
## recovery summaries
pr <- fread(file.path(out, "sv_param_recovery.csv"))
cat("\nParameter recovery (Pearson r, true vs recovered, 3 simulated data sets x 31):\n")
print(pr[, .(r_logk = round(cor(true_logk, rec_logk), 2), r_logbeta = round(cor(true_logbeta, rec_logbeta), 2), r_bias = if (all(is.na(true_bias))) NA_real_ else round(cor(true_bias, rec_bias), 2)), by = .(modality, model)][order(modality, model)])
## grip-vs-tap difference recovered? recompute ratio in each simulated rep for parabolic+bias
rr <- pr[model == "parabolic+bias", .(true = mean(true_logk), rec = mean(rec_logk)), by = .(modality, rep)]
print(dcast(rr, rep ~ modality, value.var = c("true", "rec")))
if (file.exists(file.path(out, "sv_model_recovery.csv"))) { mr <- fread(file.path(out, "sv_model_recovery.csv"))
  cat("\nModel recovery (rows: generating model; columns: winning model by iBIC):\n"); print(dcast(mr[, .N, by = .(modality, gen, winner)], modality + gen ~ winner, value.var = "N", fill = 0)) }
fwrite(fz, file.path(out, "sv_fits_copy.csv"))
sink()
