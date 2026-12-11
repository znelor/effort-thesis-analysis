## Robustness table: ratio k_grip/k_tap per variant (and at level 1 / +1 SD of moderators) with moderator tests (thesis Section 3.4, Appendix B.3)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))  # effortlib, theme, out/

r <- fread(file.path(out, "robustness_ratio.csv"))
tab <- r[, .(base, check, ratio = round(ratio, 2), CI = sprintf("[%.2f, %.2f]", lo, hi), p = signif(p_ratio, 2),
             ratio_level1_or_plus1SD = round(ratio_at1, 2), CI1 = ifelse(is.na(lo_at1), "", sprintf("[%.2f, %.2f]", lo_at1, hi_at1)),
             mod_log_ratio = round(mod_logratio, 3), p_mod_ratio = signif(p_mod_ratio, 2), mod_EG = round(mod_EG, 3), p_mod_EG = signif(p_mod_EG, 2),
             cov_effects, singular, AIC = round(AIC, 1))]
fwrite(tab, file.path(out, "robustness_table.csv"))
print(tab[check %in% c("order_mod","sex_mod","rewardtop_mod","hardright_mod"), .(base, check, ratio, CI, ratio_level1_or_plus1SD, CI1, p_mod_ratio, mod_EG, p_mod_EG)])
