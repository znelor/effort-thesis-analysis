#!/usr/bin/env bash
# Run all analyses in dependency order: base 01-06, exploratory 01-08, then the figures (base/07_figures, earlier draft;
# which also plot exploratory outputs). Python: set PYTHON (default: python3). Takes several hours (bootstrap and
# SV model recovery dominate). Stops at the first error.
set -euo pipefail
cd "$(dirname "$0")"
PY=${PYTHON:-python3}
R() { echo ">> Rscript $*"; Rscript "$@"; }
P() { echo ">> $PY $*"; "$PY" "$@"; }
B=analyses/base; X=analyses/exploratory

# ---- base ----
R $B/01_cohort_data_quality/cohort_and_core.R
R $B/01_cohort_data_quality/task_understanding_checks.R
R $B/02_familiarisation/ratings_execution.R
R $B/02_familiarisation/subjective_objective.R
R $B/02_familiarisation/success_sensitivity.R
R $B/03_choice_models/choice_models_rv1_rv7.R
R $B/04_choice_behaviour/choice_behaviour.R
R $B/05_effort_slope_difference/effort_slope_difference.R
R $B/06_fatigue/fatigue_order.R
R $B/06_fatigue/fatigue_relative_timing.R

# ---- exploratory ----
R $X/01_robustness/robustness.R
R $X/01_robustness/order_slopes.R
R $X/01_robustness/robustness_table.R
R $X/02_bootstrap/bootstrap_ratio.R RV2 1000
R $X/02_bootstrap/bootstrap_ratio.R RV4 400
R $X/03_per_person/per_person.R
P $X/04_sv_models/sv_models.py 5
P $X/04_sv_models/sv_common_prior.py
R $X/04_sv_models/sv_person.R
R $X/05_execution/tap_execution.R
R $X/05_execution/execution_by_phase.R
R $X/06_capacity_anthropometrics/capacity_anthro.R
R $X/07_sensitivity_exclusions/sensitivity_flags.R
P $X/08_sampling_rate/sampling_rate.py

# ---- figures of an earlier draft (the current thesis figures: notebooks/analysis.ipynb) ----
for f in $B/07_figures/*.R; do [ "$(basename "$f")" = fig_helpers.R ] || R "$f"; done
