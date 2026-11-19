# A fresh copy of the photo fixtures (inst/testdata/photos/, made by
# data-raw/fixtures_make-photos.R) in a temporary directory outside the working directory,
# removed when the calling test ends. Returns the copy's `photos` directory.
photos_copy <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  src <- system.file("testdata", "photos", package = "flick")
  stopifnot(nzchar(src))
  stopifnot(file.copy(src, dir, recursive = TRUE))
  file.path(dir, "photos")
}

# The row of `x` whose path ends with `suffix`, which must match exactly one.
row_of <- function(x, suffix) {
  i <- which(endsWith(x$path, suffix))
  stopifnot(length(i) == 1L)
  x[i, ]
}

exiftool_here <- function() {
  requireNamespace("exiftoolr", quietly = TRUE) && nzchar(Sys.which("exiftool"))
}

# Edit a copy of a fixture with ExifTool. Tests that call it skip without ExifTool.
exiftool_edit <- function(file, args) {
  res <- suppressWarnings(system2(
    Sys.which("exiftool"), shQuote(c("-overwrite_original", "-q", "-q", args, file)),
    stdout = TRUE, stderr = TRUE
  ))
  if (!is.null(attr(res, "status")) && attr(res, "status") != 0) stop(paste(res, collapse = "\n"))
  invisible(file)
}

# Index rows for a copy of the fixtures, and links from a table rule placing the files whose
# paths end with `placed$file` at `placed$site` and `placed$view`.
views_setup <- function(placed, photos = NULL, env = parent.frame()) {
  if (is.null(photos)) photos <- photos_copy(env) # removed when the calling test ends
  x <- flk_index_read(photos)
  rule <- data.frame(
    path = vapply(placed$file, function(f) row_of(x, f)$path, character(1)),
    site = placed$site,
    view = placed$view
  )
  links <- suppressWarnings(flk_index_link(x, "example", rule))
  list(x = x, links = links, photos = photos)
}

# A non-ASCII letter, written as an escape so the test sources stay ASCII.
e_acute <- "\u00e9"

# A string marked as base R's readers mark a non-ASCII string they read (`list.files()`,
# `read.csv()`, `commandArgs()`): encoding "unknown". `sort()` and `order()` with
# `method = "radix"` refuse such a string when it is the first non-missing one in the vector,
# or in `order()`'s first key (R 4.5.2), so a test of that puts it first.
as_unknown <- function(x) {
  Encoding(x) <- "unknown"
  x
}

# Tests that make a non-ASCII file name need a UTF-8 locale, where `list.files()` gives the
# name back as written.
skip_if_not_utf8 <- function() {
  testthat::skip_if_not(isTRUE(l10n_info()[["UTF-8"]]), "the locale is not UTF-8")
}

# A copy of the photo fixtures under a folder with a non-ASCII name, so every path in it is
# non-ASCII. Returns the folder.
photos_copy_non_ascii <- function(env = parent.frame()) {
  photos <- photos_copy(env)
  to <- file.path(dirname(photos), paste0(e_acute, "photos"))
  stopifnot(file.rename(photos, to))
  to
}

# Rows written to a CSV and read back as base R reads them, so a non-ASCII text value comes
# back marked "unknown".
csv_round_trip <- function(x, cols = c("path", "checksum", "size", "media_type", "symlink", "problem")) {
  f <- withr::local_tempfile(fileext = ".csv")
  utils::write.csv(x[cols], f, row.names = FALSE)
  utils::read.csv(f)
}
