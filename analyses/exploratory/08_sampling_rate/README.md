# 08_sampling_rate: Grip sensor sampling rate and packet loss

**Question.** What was the effective device sampling rate, packet loss, and duplicate rate (deduplication by sensor sequence number), and do per-trial transport diagnostics show connection changes?

**Thesis.** Section 3.2; Appendix B Table B1

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `sampling_rate.py` - sampling rate, loss, duplicates per trial and participant
  `python analyses/exploratory/08_sampling_rate/sampling_rate.py`
- `connection_check.py` - per-trial transport diagnostics (duplicates, loss, arrival intervals, gaps) for one run; there is no connection-type field in the raw data
  `python analyses/exploratory/08_sampling_rate/connection_check.py <upload_id>`

**Inputs.** raw uploads via effortlib (Python)

**Outputs.** `grip_sampling_rate.csv` (summary printed to the console), `connection_check_<id>.csv`
