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
