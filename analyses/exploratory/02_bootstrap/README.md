# 02_bootstrap: Participant cluster bootstrap of the exchange-rate ratio

**Question.** How stable are k and the grip/tap ratio when participants are resampled?

**Thesis.** Section 4.6; Appendix A Table A3 (bootstrap distributions in Fig. 4.6B)

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `bootstrap_ratio.R` - `Rscript bootstrap_ratio.R RV2 1000` and `Rscript bootstrap_ratio.R RV4 400` (parallel)
  `Rscript analyses/exploratory/02_bootstrap/bootstrap_ratio.R RV2 1000`

**Inputs.** effortlib::core_trials()

**Outputs.** `bootstrap_RV2.csv`, `bootstrap_RV4.csv`
