#' @keywords internal
"_PACKAGE"

## usethis namespace: start
## usethis namespace: end
NULL

# The function families, in the order photos pass through them. Every exported function is
# named `flk_<family>_<detail>`, and `tests/testthat/test-names.R` holds exports to this
# vector. Each stem is also a `reference:` section in `_pkgdown.yml`.
flk_families <- c("index", "check", "organise", "derive", "sheet")
