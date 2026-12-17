# Check the direct dependencies used to validate the example pipeline.
.libPaths(c(file.path(Sys.getenv("USERPROFILE"), "R", "lib"), .libPaths()))
expected <- c(lme4="2.1-0", lmerTest="3.2-1", jsonlite="2.0.0")
for (p in names(expected)) {
    if (!requireNamespace(p, quietly=TRUE)) stop(p, " is missing")
    version <- as.character(getNamespaceVersion(p))
    message(p, " ", version)
    if (compareVersion(version, expected[[p]]) != 0) stop(p, " expected ", expected[[p]])
}
