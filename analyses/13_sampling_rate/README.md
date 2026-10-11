# 13_sampling_rate: Grip sensor sampling rate and packet loss

**Question.** What was the effective device sampling rate, packet loss, and duplicate rate (dedup by sensor sequence number)?

**Thesis.** Section 3.2

**Scripts** (run from anywhere; outputs go to `out/` in this folder, which is git-ignored):

- `sampling_rate.py` - (analysis/01c_sampling_rate.py)
  `python analyses/13_sampling_rate/sampling_rate.py`

**Inputs.** raw uploads via effortlib (Python) iter_runs()

**Outputs.** out/grip_sampling_rate.csv
