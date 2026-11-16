#' Read photos on disk and their metadata into rows
#'
#' Lists every file under the paths given and returns one row per file: where it is, the
#' SHA-256 of its bytes, its size, and what its metadata says about when, where and with
#' what camera it was taken. The rows are crate's `photo_files` table, so every family in
#' flick, and any package that reads that table, takes them as they are.
#'
#' A photo is identified by its bytes, not its name. A resized copy that keeps its
#' original's file name has its own checksum, and its own pixel size, read from the image
#' frame rather than from metadata a resize leaves unchanged.
#'
#' Nothing is guessed, and no file stops the rest. A file that cannot be opened, is not an
#' image, has no metadata or has metadata flick cannot read is still a row, and its
#' `problem` says what was not read and why. A directory that cannot be opened is reported
#' in a warning of class `flick_unlisted`, which carries the directories in its `paths` field,
#' since the files in it cannot be listed.
#'
#' @section Time:
#' A camera writes the time a photo was taken in its own local time, often with no offset
#' from UTC. `time_local` is that wall clock and `time_offset` the offset when the file gives
#' one. `time`, the instant in UTC, is filled only when the offset is known: a time with no
#' offset names no instant, and is never presented as UTC.
#'
#' @section Readers:
#' JPEG metadata is read by flick itself. Other formats (PNG, TIFF, HEIC, AVIF, video) are
#' read through ExifTool, by way of the exiftoolr package, when both are installed. Without
#' them those rows keep their path, checksum, size and media type (and, for a PNG, its pixel
#' size), and `problem` says what to install.
#'
#' @param path Character. Directories to list, or files to read. A file given by path is read
#'   whatever its extension. Listing skips hidden files (names starting with `.`).
#' @param ext Character. The extensions that count as photos when a directory is listed,
#'   matched in any case. `NULL` lists every file.
#' @param contains A string, or `NULL`. Keep only files whose name contains this text, read as
#'   fixed text, not a regular expression, so `.` and `(` mean themselves.
#' @param recurse Logical. List the directories' subdirectories too.
#'
#' @return A [tibble::tibble] conformed to crate's `photo_files` table, one row per file,
#'   ordered by `path`:
#'
#'   - `path`: as listed from the path given, not normalised, so a relative path stays
#'     relative.
#'   - `checksum`: SHA-256 of the file's bytes, 64 lowercase hex characters; `NA` if the file
#'     could not be read.
#'   - `size`: bytes.
#'   - `time`, `time_local`, `time_offset`: see the Time section.
#'   - `gps_lon`, `gps_lat`: the camera's position in degrees, signed by hemisphere.
#'   - `width`, `height`: pixels of the stored image, before any rotation `orientation` asks
#'     for.
#'   - `media_type`: the IANA media type, from the file's bytes, not its extension.
#'   - `camera`: make and model.
#'   - `derived_from`: always `NA` here; a copy flick makes records its original.
#'   - `orientation`: the EXIF orientation, 1 to 8, which says how to rotate the stored image
#'     to view it.
#'   - `problem`: what was not read and why, or `NA`.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos)
#' # Paths are as listed from `photos`; shown here below it.
#' x$path <- sub(paste0(photos, "/"), "", x$path, fixed = TRUE)
#' x[, c("path", "time_local", "time_offset", "camera", "problem")]
#'
#' # The original and its resized copy share a name, not a checksum or a size.
#' x[basename(x$path) == "IMG_0001.JPG", c("path", "checksum", "width", "height")]
#'
#' # Text is matched as written: "(2)." is not a pattern.
#' flk_index_read(photos, contains = "(2).")$path
flk_index_read <- function(path, ext = c("jpg", "jpeg", "png", "tif", "tiff", "heic", "heif"),
                           contains = NULL, recurse = TRUE) {
  chk::chk_character(path)
  chk::chk_not_empty(path)
  chk::chk_not_any_na(path)
  if (!is.null(ext)) {
    chk::chk_character(ext)
    chk::chk_not_any_na(ext)
  }
  if (!is.null(contains)) chk::chk_string(contains)
  chk::chk_flag(recurse)

  missing <- path[!file.exists(path)]
  if (length(missing)) {
    cli::cli_abort(
      c("Can't find {length(missing)} of the paths given.", x = "{.path {missing}}"),
      class = c("flick_error_path", "flick_error")
    )
  }

  files <- index_list(path, ext, recurse)
  if (!is.null(contains)) files <- files[grepl(contains, basename(files), fixed = TRUE)]

  x <- flk_proto_files(length(files))
  x$path <- files
  if (length(files)) x <- index_fill(x)
  flk_conform(x, "photo_files")
}

# The files to read: those under each directory given, filtered by extension, and each file
# given by path. Each listed path is the directory exactly as given joined to the file's path
# below it, so nothing in what the caller wrote is tidied away. Sorted with
# `method = "radix"`, so the order does not depend on the locale.
#
# `list.files()` passes over a directory it cannot open without a word, so the files under
# it would be neither rows nor problems. Every directory that would be listed is checked
# first, and those that cannot be opened are reported in a classed warning.
index_list <- function(path, ext, recurse) {
  is_dir <- dir.exists(path)
  join <- function(p, rel) if (endsWith(p, "/")) paste0(p, rel) else file.path(p, rel)
  dirs <- unlist(lapply(path[is_dir], function(p) {
    # The directory given is always checked: `list.dirs()` on one it cannot open returns nothing.
    rel <- if (recurse) unique(c("", list.dirs(p, full.names = FALSE, recursive = TRUE))) else ""
    rel <- rel[!grepl("(^|/)[.]", rel)] # hidden directories are not listed anyway
    ifelse(nzchar(rel), join(p, rel), p)
  }), use.names = FALSE)
  dirs <- as.character(dirs)
  closed <- dirs[file.access(dirs, 4L) != 0L | file.access(dirs, 1L) != 0L]
  if (length(closed)) {
    cli::cli_warn(
      c(
        "{length(closed)} director{?y/ies} could not be opened, so the files in {?it/them} are not listed.",
        i = "The paths are in the warning's {.field paths} field."
      ),
      class = "flick_unlisted", paths = sort(closed, method = "radix")
    )
  }
  listed <- unlist(lapply(path[is_dir], function(p) {
    rel <- list.files(p, recursive = recurse, all.files = FALSE, no.. = TRUE)
    full <- join(p, rel)
    full[!dir.exists(full)]
  }), use.names = FALSE)
  listed <- as.character(listed)
  if (!is.null(ext)) {
    listed <- listed[tolower(as.character(fs::path_ext(listed))) %in% tolower(ext)]
  }
  files <- unique(c(path[!is_dir], listed))
  sort(files, method = "radix")
}

# Read each file in `x$path` into its row.
index_fill <- function(x) {
  n <- nrow(x)
  problems <- vector("list", n)
  na_chr <- rep(NA_character_, n)
  raw <- data.frame(
    datetime = na_chr, offset = na_chr, make = na_chr, model = na_chr, stringsAsFactors = FALSE
  )
  backend <- logical(n)

  for (k in seq_len(n)) {
    f <- x$path[k]
    x$size[k] <- as.double(file.size(f))
    x$checksum[k] <- tryCatch(
      digest::digest(f, algo = "sha256", file = TRUE),
      error = function(e) NA_character_
    )
    if (is.na(x$checksum[k])) {
      problems[[k]] <- "cannot read the file"
      next
    }
    if (identical(x$size[k], 0)) {
      problems[[k]] <- "the file is empty"
      next
    }
    head <- readBin(f, "raw", 64L)
    sniff <- media_sniff(head)
    x$media_type[k] <- sniff$type
    x$width[k] <- sniff$width
    x$height[k] <- sniff$height
    if (is.na(sniff$type)) {
      problems[[k]] <- "not a recognised image or video"
    } else if (sniff$type == "image/jpeg") {
      meta <- jpeg_meta(readBin(f, "raw", x$size[k]))
      x$width[k] <- meta$width
      x$height[k] <- meta$height
      x$gps_lat[k] <- meta$gps_lat
      x$gps_lon[k] <- meta$gps_lon
      x$orientation[k] <- meta$orientation
      raw[k, ] <- list(meta$datetime, meta$offset, meta$make, meta$model)
      problems[[k]] <- meta$problems
    } else {
      backend[k] <- TRUE
    }
  }

  if (any(backend)) {
    if (exiftool_available()) {
      meta <- exiftool_meta(x$path[backend])
      b <- which(backend)
      x$gps_lat[b] <- meta$gps_lat
      x$gps_lon[b] <- meta$gps_lon
      x$orientation[b] <- meta$orientation
      x$width[b] <- ifelse(is.na(x$width[b]), meta$width, x$width[b])
      x$height[b] <- ifelse(is.na(x$height[b]), meta$height, x$height[b])
      raw[b, ] <- meta[c("datetime", "offset", "make", "model")]
      nothing <- is.na(meta$datetime) & is.na(meta$make) & is.na(meta$model) & is.na(meta$gps_lat)
      for (j in seq_along(b)) {
        problems[[b[j]]] <- c(
          problems[[b[j]]], if (nothing[j] && is.na(meta$problem[j])) "no EXIF metadata",
          meta$problem[j][!is.na(meta$problem[j])]
        )
      }
    } else {
      for (k in which(backend)) problems[[k]] <- exiftool_missing(x$media_type[k])
    }
  }

  local <- exif_time_local(raw$datetime)
  offset <- exif_time_offset(raw$offset)
  # The offset is OffsetTimeOriginal, else one written in the time itself. Where both are
  # given and differ, the instant is not known, and neither is used.
  own <- exif_time_offset(local$offset)$value
  clash <- !is.na(offset$value) & !is.na(own) & offset$value != own
  offset$value <- ifelse(is.na(offset$value), own, offset$value)
  offset$value[clash] <- NA_character_
  offset$problem[clash] <- paste0(
    "the time's own offset (", own[clash], ") and OffsetTimeOriginal (",
    raw$offset[clash], ") differ, so no instant is given"
  )
  x$time_local <- local$value
  x$time_offset <- offset$value
  x$time <- exif_time_utc(x$time_local, x$time_offset)
  x$camera <- exif_camera(raw$make, raw$model)
  for (k in seq_len(n)) {
    p <- c(problems[[k]], local$problem[k], offset$problem[k])
    p <- p[!is.na(p)]
    x$problem[k] <- if (length(p)) paste(p, collapse = "; ") else NA_character_
  }
  x
}
