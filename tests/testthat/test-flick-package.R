# The tagline is written in several places that change together ([private repo] conventions/readme.md;
# CLAUDE.md lists them by name). This holds the installed Description to it, so an edit to
# one is noticed.
test_that("Description opens with the tagline", {
  tagline <- "Photos and their metadata, offline: organise, clean, check."
  desc <- gsub("\\s+", " ", utils::packageDescription("flick")$Description)
  expect_true(startsWith(desc, tagline))
})
