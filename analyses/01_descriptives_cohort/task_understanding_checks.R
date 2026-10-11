## Refactored from analysis/09_checks.R
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "setup.R"))  # effortlib, theme, out/
suppressMessages(library(data.table)); d<-prepare_trials()
print(d[, .N, by=.(trial_kind, offer_category)])
cat("\nCatch trials: dominant chosen by modality\n")
print(d[offer_category %like% "catch", .(n=.N, dom=mean(dominant_chosen, na.rm=TRUE)), by=modality])
pp <- d[offer_category %like% "catch", .(dom=mean(dominant_chosen,na.rm=TRUE)), by=.(id)]
cat("participants with all catch correct:", sum(pp$dom==1), "of", nrow(pp), "; min", min(pp$dom), "\n")
cat("\nReward anchors (equal effort): higher reward chosen\n")
print(d[offer_category %like% "reward", .(n=.N, hi=mean(selected_reward_coins==pmax(left_reward_coins,right_reward_coins))), by=modality])
cat("\nEffort anchors (equal reward): lower effort chosen\n")
print(d[offer_category %like% "effort", .(n=.N, lo=mean(selected_effort_pct==pmin(left_effort_pct,right_effort_pct))), by=modality])
