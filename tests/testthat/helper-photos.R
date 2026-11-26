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

# A FIFO at `path`, with a writer that holds it open for `seconds` and then closes, so a read
# that wrongly opens it ends at EOF rather than blocking the test run. Skips where a FIFO
# cannot be made.
fifo_make <- function(path, seconds = 3, env = parent.frame()) {
  mkfifo <- Sys.which("mkfifo")
  testthat::skip_if_not(nzchar(mkfifo), "mkfifo is not available")
  # Made under an ASCII name and renamed: `system2()` cannot pass a non-ASCII argument in a
  # session started in a C locale, and `file.rename()` passes the bytes. The writer opens it
  # through an ASCII-named symbolic link (not a hard link: macOS's realpath can answer with
  # another hard link's name).
  ascii <- withr::local_tempfile(.local_envir = env)
  system2(mkfifo, shQuote(ascii))
  testthat::skip_if_not(file.exists(ascii) && file.rename(ascii, path), "could not make a FIFO")
  stopifnot(file.symlink(path, ascii))
  # Opened read-write, so the writer does not wait for a reader; it exits after `seconds`.
  system2("sh", c("-c", shQuote(sprintf("exec 3<>%s; sleep %d", shQuote(ascii), seconds))), wait = FALSE)
  invisible(path)
}

# Run the rest of the calling test in a C locale, as a job started with no `LANG` runs.
local_c_locale <- function(env = parent.frame()) {
  withr::local_locale(c(LC_CTYPE = "C"), .local_envir = env)
  # The process's locale does not reach a child process (ExifTool), which reads the variables.
  withr::local_envvar(c(LC_ALL = "C"), .local_envir = env)
}

# A name whose bytes are not valid UTF-8 (`f`, 0xff, `.jpg`), as Linux file systems hold.
# macOS's file system refuses one, so a test that makes such a file skips there.
name_not_utf8 <- function() as_unknown(rawToChar(as.raw(c(0x66, 0xff, 0x2e, 0x6a, 0x70, 0x67))))

# The same non-ASCII text under two marks: the bytes as base R's readers mark them
# ("unknown"), and marked UTF-8, as fs, jsonlite or a script give them.
two_marks <- function(x) list(unknown = as_unknown(x), utf8 = enc2utf8(x))

# One string in Latin-1, marked so: its bytes differ from UTF-8's, its text does not.
as_latin1 <- function(x) iconv(x, "UTF-8", "latin1")

# A Unix socket at `dir/name`, made by python3 and left on disk after it exits. Bound by a
# relative name from inside `dir`, since macOS caps a socket's path near 104 bytes and a
# temporary folder's path can be longer. Skips where it cannot be made.
socket_make <- function(dir, name = "sock") {
  py <- Sys.which("python3")
  testthat::skip_if_not(nzchar(py), "python3 is not available")
  code <- sprintf(
    "import os, socket; os.chdir(%s); socket.socket(socket.AF_UNIX).bind(%s)",
    shQuote(dir, "sh"), shQuote(name, "sh")
  )
  suppressWarnings(system2(py, c("-c", shQuote(code)), stdout = FALSE, stderr = FALSE))
  path <- file.path(dir, name)
  testthat::skip_if_not(identical(as.character(fs::file_info(path)$type), "socket"), "could not make a socket")
  path
}

# A fixture copy, its index rows, and an empty folder to copy into, inside a folder of its own
# so a test can check nothing was written beside it.
rename_setup <- function(env = parent.frame()) {
  photos <- photos_copy(env)
  x <- flk_index_read(photos)
  to <- file.path(withr::local_tempdir(.local_envir = env), "out")
  dir.create(to)
  list(photos = photos, x = x, to = to)
}

# Rows of `x` whose paths end with `suffixes`, in that order, with `cols` added.
rows_of <- function(x, suffixes, ...) {
  out <- do.call(rbind, lapply(suffixes, function(s) row_of(x, s)))
  cols <- list(...)
  for (n in names(cols)) out[[n]] <- rep_len(cols[[n]], nrow(out))
  out
}


# The `derive` family's tests. A fresh copy of the fixtures, an empty folder to write copies
# into, and the fixtures' index rows; skipped where a test needs what is not installed.
derive_setup <- function(env = parent.frame(), magick = FALSE, exiftool = FALSE) {
  if (magick) testthat::skip_if_not_installed("magick")
  if (exiftool) testthat::skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy(env)
  to <- withr::local_tempdir(.local_envir = env)
  list(photos = photos, to = to, x = flk_index_read(photos))
}

# Whether magick can read and write a HEIC: a real round trip of the fixture, since
# magick_config() can say HEIC where the read still fails (GitHub's Ubuntu runner), and a
# resize that keeps a HEIC's format writes one.
magick_heic <- function() {
  f <- system.file("testdata", "photos", "site_c", "photo.heic", package = "flick")
  isTRUE(tryCatch({
    out <- magick::image_write(magick::image_read(f), format = "heic")
    nzchar(f) && length(magick::image_read(out)) > 0
  }, error = function(e) FALSE))
}

# The pixels of an image as a raw array, to compare two images exactly.
pixels <- function(img) magick::image_data(img, channels = "rgb")

# Every tag ExifTool reads in a file, by group and name, as text, but the file system's.
tags_of <- function(path) {
  out <- system2(Sys.which("exiftool"), shQuote(c("-a", "-G1", "-s", "-n", path)), stdout = TRUE)
  out[!grepl("^\\[(System|File|ExifTool)\\]", out)]
}

# The `sheet` family's tests. Four photos of site_a: a portrait (stored on its side, EXIF
# orientation 6), a landscape, a portrait stored upright, and a PNG.
sheet_files <- c(
  "/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "site_b/no_offset.jpg", "site_c/photo.png"
)
sheet_views <- c("upstream", "downstream", "inlet", "outlet")

sheet_setup <- function(files = sheet_files, site = "site_a", view = sheet_views, env = parent.frame()) {
  testthat::skip_if_not_installed("magick")
  s <- views_setup(data.frame(file = files, site = site, view = view), env = env)
  s$to <- withr::local_tempdir(.local_envir = env)
  s
}

# The RGB pixels of an image file as an array [channel, x, y] of integers.
rgb_of <- function(path) {
  a <- magick::image_data(magick::image_read(path), channels = "rgb")
  # unclass(): magick's own as.integer() of a bitmap reorders it to [y, x, channel].
  array(as.integer(unclass(a)), dim(a))
}

# Whether every pixel in columns `cols` (1-based) of the image is `col`.
all_colour <- function(a, cols, col) {
  all(a[1, cols, ] == col[1] & a[2, cols, ] == col[2] & a[3, cols, ] == col[3])
}
