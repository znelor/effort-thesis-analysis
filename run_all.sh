#!/usr/bin/env bash
# Run all analyses in dependency order. Python: set PYTHON (default: python3). Takes several hours
# (bootstrap and SV model recovery dominate). Stops at the first error.
set -euo pipefail
cd "$(dirname "$0")"
PY=${PYTHON:-python3}
R() { echo ">> Rscript $*"; Rscript "$@"; }
P() { echo ">> $PY $*"; "$PY" "$@"; }
R analyses/01_descriptives_cohort/cohort_and_core.R
R analyses/01_descriptives_cohort/task_understanding_checks.R
R analyses/02_table5_reproduction/table5_models.R
R analyses/02_table5_reproduction/m3_m4_covariate_variants.R
R analyses/03_exchange_rate/relative_valuation.R
R analyses/04_bootstrap/bootstrap_ratio.R RV2 1000
R analyses/04_bootstrap/bootstrap_ratio.R RV4 400
R analyses/05_per_person/per_person.R
R analyses/06_robustness/robustness.R
R analyses/06_robustness/order_slopes.R
R analyses/06_robustness/robustness_forest.R
R analyses/07_familiarisation/familiarisation_v4.R
R analyses/07_familiarisation/familiarisation_modality.R
R analyses/07_familiarisation/success_sensitivity.R
R analyses/08_fatigue/fatigue_execution_v2.R
R analyses/08_fatigue/fatigue_v5.R
R analyses/09_choice_behaviour/choice_v5.R
R analyses/10_execution/tap_execution.R
R analyses/10_execution/execution_by_phase.R
P analyses/11_sv_models/sv_models.py 5
P analyses/11_sv_models/sv_common_prior.py
R analyses/11_sv_models/sv_person.R
R analyses/12_capacity_anthropometrics/capacity_anthro.R
P analyses/13_sampling_rate/sampling_rate.py
R analyses/14_sensitivity_exclusions/sensitivity_flags.R
for f in figures_v3 figures_v4_whisker figV1_familiarisation figV2_fatigue figV3_choice figV4_sv_models figV5_capacity; do R analyses/figures/$f.R; done
