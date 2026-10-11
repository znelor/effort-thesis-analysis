.datatable.aware <- TRUE
utils::globalVariables(c(".", ".N", ".SD", ":="))
.onLoad <- function(libname, pkgname) {
  if (requireNamespace("systemfonts", quietly = TRUE)) {
    fams <- systemfonts::system_fonts()$family
    if (!"Open Sans" %in% fams) packageStartupMessage("effortlib: font 'Open Sans' not found; figures fall back to the default sans font.")
  }
}
