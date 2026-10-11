## Common set-up sourced by every R analysis script:
##   source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "..", "..", "setup.R"))
## Loads effortlib from <repo>/effortlib (pkgload; falls back to an installed copy), the modelling/plotting
## packages, sets the thesis figure theme, and defines `out` (= <analysis folder>/out, tables/fits, git-ignored)
## and `figs` (= <repo>/output/<base|exploratory>/<analysis>, figures, tracked).
local({
  here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
  lib <- here; while (!file.exists(file.path(lib, "effortlib", "DESCRIPTION")) && dirname(lib) != lib) lib <- dirname(lib)
  lib <- file.path(lib, "effortlib")
  if (requireNamespace("pkgload", quietly = TRUE) && file.exists(file.path(lib, "DESCRIPTION"))) {
    suppressPackageStartupMessages(pkgload::load_all(lib, quiet = TRUE, export_all = FALSE, helpers = FALSE))
  } else suppressPackageStartupMessages(library(effortlib))
})
suppressPackageStartupMessages({library(data.table); library(ggplot2); library(patchwork); library(lme4); library(scales)})
use_effort_style()
out <- out_dir()
figs <- fig_dir()
cols <- mod_cols; labsM <- mod_labels                                # short names used throughout the figure code
save2 <- function(p, name, w, h) save_fig(p, name, w, h, dir = figs)  # PDF + 300-dpi PNG into output/<analysis>/
