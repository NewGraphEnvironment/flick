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
