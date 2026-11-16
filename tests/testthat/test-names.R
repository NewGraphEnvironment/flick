# Every exported function is named `flk_<family>_<detail>`, where the family is one of the
# stems in `flk_families` (R/flick-package.R). The rule is in CLAUDE.md, "Names and families".
names_off_scheme <- function(exports, stems) {
  pattern <- paste0("^flk_(", paste(stems, collapse = "|"), ")_[a-z0-9]+(_[a-z0-9]+)*$")
  exports[!grepl(pattern, exports)]
}

test_that("the name check tells a name on the scheme from one off it", {
  stems <- flick:::flk_families
  expect_gt(length(stems), 0)
  on_scheme <- c(
    "flk_index_read", "flk_check_views", "flk_organise_rename", "flk_derive_resize",
    "flk_sheet_tile", "flk_check_dupes_by_checksum"
  )
  off_scheme <- c(
    "flk_bogus_x", "index_read", "flk_index", "flk_index_", "flick_index_read",
    "flk_index_Read", "flk_indexes_x"
  )
  expect_identical(names_off_scheme(on_scheme, stems), character(0))
  expect_identical(names_off_scheme(off_scheme, stems), off_scheme)
})

test_that("every exported function is named flk_<family>_<detail>", {
  expect_identical(
    names_off_scheme(getNamespaceExports("flick"), flick:::flk_families),
    character(0)
  )
})

test_that("the pkgdown reference sections are the families", {
  # `_pkgdown.yml` is not in the built package, so this runs from the source tree only.
  path <- testthat::test_path("..", "..", "_pkgdown.yml")
  skip_if_not(file.exists(path), "_pkgdown.yml is not in the built package")
  lines <- readLines(path)
  selectors <- regmatches(lines, regexpr('starts_with\\("[^"]*"\\)', lines))
  expect_identical(selectors, sprintf('starts_with("flk_%s_")', flick:::flk_families))
})
