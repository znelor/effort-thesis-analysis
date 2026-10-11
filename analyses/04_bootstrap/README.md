# 04_bootstrap: Participant cluster bootstrap of the exchange-rate ratio

**Question.** How stable is the grip/tap ratio when participants are resampled?

**Thesis.** Section 4.6; Figure 4.6; Table A3

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `bootstrap_ratio.R` - `Rscript bootstrap_ratio.R RV2 1000` and `Rscript bootstrap_ratio.R RV4 400` (analysis/05_bootstrap_ratio.R; 6 cores)
  `Rscript analyses/04_bootstrap/bootstrap_ratio.R`

**Inputs.** effortlib::core_trials()

**Outputs.** out/bootstrap_RV2.csv, out/bootstrap_RV4.csv
