# Effort valuation in gripping and tapping: thesis analysis code

Hypotheses: larger rewards increase (H1) and larger efforts decrease (H2) choices of the harder option; the cost of effort (k, the coins that outweigh 10 points of effort) is higher for gripping than for tapping (H3).

This repository holds the analyses of the thesis and the code of its figures, with figure and section numbers as in the thesis. It contains no participant data and not the study app.

## Reproduce the figures

Run the following commands from the repository root with Python 3.13. The tested versions of the direct dependencies are recorded separately from the minimum installation instructions.

```sh
cd notebooks
python -m pip install -r requirements-tested.txt
python reproduce.py
```

This checks all **23 analytical figure numbers** and writes PNGs to `out/saved/`. Figures 2.1, 3.1–3.7, A.1–A.13 and C.1 come from outputs embedded in the December 9 notebooks. Figure A.14 is drawn from saved posterior summaries. These are archived results. Running the command does not fit models or require participant data.

| Goal | Command from notebooks/ | Inputs and scope |
|---|---|---|
| Run the examples | `python reproduce.py --example` | 21 plots from 24 simulated participants, 2.1 from a fictional comparison sample and A.14 from thesis summaries. Requires R. |
| Analyse a new sample | `python analyse.py PATH_TO_DATA` | See the [data format](notebooks/README.md). Provide movement measurements for 3.3 and C.1. The default run includes A.12. |
| Refit the study comparison | [Notebook 17](notebooks/thesis/17_hewitt_effort_sensitivity.ipynb) | Set REFIT and supply both studies’ input files. Separate fits produce A.14. Section 3.4 uses paired fits. |
| Retrieve the actual 33 figures in the manuscript | `python extract_thesis_figures.py PATH_TO_THESIS.pdf` | Reads the Google Docs PDF with this layout, including the ten design and app illustrations (2.2–2.11). Extracts rendered images without rebuilding the app or CAD model. |

The example run was tested with R 4.6.2, lme4 2.1-0, lmerTest 3.2-1 and jsonlite 2.0.0. Run `Rscript check_versions.R` to check the direct R dependencies. These are validation versions. The original thesis software versions are listed in Section 2.6.6. For interactive notebooks install Jupyter separately. The optional slow analyses require `--full`.

A fresh fit to the original sample requires the private study files, the external reference data for 2.1 and the [Hewitt data](https://osf.io/3mhqb/) for A.14. The archived notebooks also rely on external scripts and model outputs listed in their [README](notebooks/thesis/README.md). The public example data cannot reproduce the original sample estimates. Do not commit raw uploads, personal data or local model outputs.

## Contents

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
