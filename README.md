# Effort valuation in gripping and tapping: thesis analysis code

Hypotheses: larger rewards increase (H1) and larger efforts decrease (H2) choices of the harder option; the cost of effort (k, the coins that outweigh 10 points of effort) is higher for gripping than for tapping (H3).

This repository holds the analyses of the thesis and the code of its figures, with figure and section numbers as in the thesis. It contains no participant data and not the study app.

Everything is in [`notebooks/`](notebooks/README.md):

| | For |
|---|---|
| [`notebooks/analysis.ipynb`](notebooks/analysis.ipynb) | the analyses of the thesis on **your own data** (JSON uploads of the app or CSV tables), section by section, with the thesis figures under their numbers |
| [`notebooks/thesis/`](notebooks/thesis/README.md) | one notebook per section of the thesis with the reported values, each next to the computed one (needs the files of the thesis project) |
| `notebooks/population_comparison.py` | Figure 2.1, sample against a reference population |
| `notebooks/sampling_rate.py` | sampling rate of the gripper (Section 2.3.1) |
| `notebooks/hewitt_reanalysis.py` | reanalysis of the published data of Hewitt et al. (Appendix A.1) |

Setup and the data format: [`notebooks/README.md`](notebooks/README.md).

The design files and firmware of the gripper are at [github.com/znelor/forcegripper](https://github.com/znelor/forcegripper).
