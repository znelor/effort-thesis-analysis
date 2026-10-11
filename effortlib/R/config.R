## Configuration and paths -----------------------------------------------------------------
## Data folder precedence: `dir` argument of a loader > R option effortlib.data_dir > env EFFORT_DATA_DIR
##   > config.yml (repo root) > default "data". Relative paths resolve against the repository root,
##   i.e. the folder containing effortlib/ (the library location), not the working directory.

.read_yml <- function(f) {
  if (!file.exists(f)) return(list())
  l <- readLines(f, warn = FALSE, encoding = "UTF-8"); l <- sub("\\s+#.*$", "", l); l <- l[grepl("^[A-Za-z_]+\\s*:", l)]
  k <- trimws(sub(":.*$", "", l)); v <- trimws(sub("^[^:]+:", "", l)); v <- gsub('^"|"$', "", v)
  stats::setNames(as.list(v), k)
}

#' Repository root = parent of the effortlib package source folder (env EFFORT_REPO overrides).
repo_root <- function() {
  e <- Sys.getenv("EFFORT_REPO"); if (nzchar(e)) return(normalizePath(e))
  lib <- dirname(normalizePath(system.file(package = "effortlib"), mustWork = FALSE))
  if (file.exists(file.path(lib, "effortlib", "DESCRIPTION")) && file.exists(file.path(lib, "config.yml"))) return(lib)
  ## installed copy: fall back to the running script's location
  d <- script_dir()
  repeat {
    if (file.exists(file.path(d, "effortlib", "DESCRIPTION"))) return(normalizePath(d))
    p <- dirname(d); if (p == d) break; d <- p
  }
  stop("Cannot locate the repository root. Load the library with pkgload::load_all('<repo>/effortlib') or set EFFORT_REPO.")
}

#' Directory of the running script (Rscript --file=...), else the working directory
script_dir <- function() {
  a <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(a)) return(dirname(normalizePath(sub("^--file=", "", a[1]))))
  getwd()
}

.defaults <- list(data_dir = "data", tables_subdir = "thesis_data_main/31-participants-2026-09-06/tables",
                  export_subdir = "thesis_data_main/vps-export-2026-09-28",
                  uploads_glob = "thesis_data_uploads*/upload-*.json.gz", cache_dir = "cache")

#' Configuration as a named list (config.yml with environment and option overrides)
effort_config <- function() {
  root <- repo_root()
  cfg <- utils::modifyList(.defaults, .read_yml(file.path(root, "config.yml")))
  for (k in names(cfg)) {
    ev <- Sys.getenv(paste0("EFFORT_", toupper(k))); if (nzchar(ev)) cfg[[k]] <- ev
    op <- getOption(paste0("effortlib.", k)); if (!is.null(op)) cfg[[k]] <- op
  }
  cfg$root <- root
  cfg
}

.abs <- function(p, root) if (grepl("^(/|~|[A-Za-z]:)", p)) path.expand(p) else file.path(root, p)

#' Data folder (default <repo>/data). `dir` overrides everything.
data_dir <- function(dir = NULL) {
  cfg <- effort_config(); d <- .abs(if (is.null(dir)) cfg$data_dir else dir, cfg$root)
  if (!dir.exists(d)) stop("Data folder not found: ", d, "\nCopy the study data into <repo>/data/ (layout: data/README.md), ",
                           "or set EFFORT_DATA_DIR, config.yml, or the `dir` argument.")
  normalizePath(d)
}
data_path <- function(..., dir = NULL) file.path(data_dir(dir), ...)
tables_dir <- function(dir = NULL) { p <- data_path(effort_config()$tables_subdir, dir = dir); if (!dir.exists(p)) stop("Tables folder not found: ", p, " (see data/README.md)"); p }
export_dir <- function(dir = NULL) { p <- data_path(effort_config()$export_subdir, dir = dir); if (!dir.exists(p)) stop("Export folder not found: ", p, " (see data/README.md)"); p }

#' Named vector of raw upload files (names = upload_id)
upload_files <- function(dir = NULL) {
  f <- Sys.glob(data_path(effort_config()$uploads_glob, dir = dir))
  if (!length(f)) stop("No raw uploads matching ", effort_config()$uploads_glob, " in ", data_dir(dir), " (see data/README.md)")
  stats::setNames(f, as.integer(sub("^upload-0*([0-9]+)\\.json\\.gz$", "\\1", basename(f))))
}

cache_path <- function(name) {
  cfg <- effort_config(); d <- .abs(cfg$cache_dir, cfg$root); dir.create(d, FALSE, TRUE); file.path(d, name)
}

#' Output folder of the running analysis (<analysis folder>/out[/sub]), created if needed
out_dir <- function(sub = NULL) {
  d <- file.path(script_dir(), "out"); if (!is.null(sub)) d <- file.path(d, sub)
  dir.create(d, FALSE, TRUE); d
}

#' Figure folder of the running analysis: <repo>/output/<same path as below analyses/>[/sub], created if needed.
#' Figures (PDF/PNG/SVG) go here and are tracked in git; tables and model fits stay in the git-ignored out/.
fig_dir <- function(sub = NULL) {
  root <- normalizePath(repo_root()); here <- normalizePath(script_dir())
  base <- file.path(root, "analyses")
  rel <- if (startsWith(here, paste0(base, "/"))) substring(here, nchar(base) + 2) else basename(here)
  d <- file.path(root, "output", rel); if (!is.null(sub)) d <- file.path(d, sub)
  dir.create(d, FALSE, TRUE); d
}

#' Path to an output of another analysis; stops with a hint if that analysis has not been run
analysis_output <- function(analysis, file, must_exist = TRUE) {
  p <- file.path(repo_root(), "analyses", analysis, "out", file)
  if (must_exist && !file.exists(p)) stop("Missing ", p, "\nRun analyses/", analysis, " first.")
  p
}
