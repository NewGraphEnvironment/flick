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
#' `problem` says what was not read and why. A directory that cannot be opened, and a
#' symbolic link to a directory, which is not followed, are reported in a warning of class
#' `flick_unlisted` that carries the directories in its `paths` field.
#'
#' A symbolic link to a file is read through: its row has its target's bytes, and its
#' `symlink` says where it leads. It holds no bytes of its own, so [flk_check_duplicates()]
#' does not count it as a copy. A link that cannot be followed to a file (its target gone or
#' unreachable, or a FIFO, socket or device) is a row with no checksum, and its `problem` says
#' why; so is a FIFO, socket or device given by path. One met while listing a folder is not a
#' photo and is passed over. Only the file itself is asked: a file under a folder given as a
#' link has no `symlink`.
#'
#' @section Time:
#' A camera writes the time a photo was taken in its own local time, often with no offset
#' from UTC. `time_local` is that wall clock and `time_offset` the offset when the file gives
#' one. `time`, the instant in UTC, is filled only when the offset is known: a time with no
#' offset names no instant, and is never presented as UTC.
#'
#' The time is EXIF's DateTimeOriginal with its OffsetTimeOriginal, else XMP's
#' DateTimeOriginal or a video's CreationDate with any offset written in it. A video's
#' QuickTime CreateDate is not read: the standard says UTC, and many cameras write local time.
#'
#' @section Readers:
#' JPEG metadata is read by flick itself. Other formats (PNG, TIFF, HEIC, AVIF, video) are
#' read through ExifTool, by way of the exiftoolr package, when both are installed. Without
#' them those rows keep their path, checksum, size and media type (and, for a PNG, its pixel
#' size), and `problem` says what to install.
#'
#' @param path Character. Directories to list, or files to read. A file given by path is read
#'   whatever its extension. Listing skips hidden files (names starting with `.`). A path that
#'   does not exist is refused with an error of class `flick_error_path`, whose `paths` field
#'   holds the paths.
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
#'     relative. A non-ASCII path keeps its bytes and is read the same in every locale, a C
#'     or POSIX one (a job started with no `LANG`) included.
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
#'   - `symlink`: where a symbolic link at `path` leads, as the link holds it, not resolved
#'     (so a relative target is relative to the link's folder); `NA` when `path` is not a
#'     link.
#'   - `orientation`: the EXIF orientation, 1 to 8, which says how to rotate the stored image
#'     to view it. `NA` for HEIF and AVIF, whose decoders apply the container's own rotation.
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
  # Held as bytes, so base R reads a non-ASCII path the same in every locale.
  path <- text_native(path)

  # A symbolic link that leads to no file is there, and is read into a row that says so.
  missing <- path[!file.exists(path) & !index_is_link(path)]
  if (length(missing)) {
    cli::cli_abort(
      c(
        "Can't find {length(missing)} of the paths given.", x = "{.path {path_show(missing)}}",
        i = "The paths are in the error's {.field paths} field."
      ),
      class = c("flick_error_path", "flick_error"), paths = missing
    )
  }

  files <- index_list(path, ext, recurse)
  # Compared as bytes, so a `contains` written in UTF-8 matches a name listed in any locale.
  if (!is.null(contains)) {
    files <- files[grepl(text_native(contains), basename(files), fixed = TRUE, useBytes = TRUE)]
  }

  x <- flk_proto_files(length(files))
  x$path <- files
  if (length(files)) x <- index_fill(x)
  flk_conform(x, "photo_files")
}

# The files to read: those under each directory given, filtered by extension, and each file
# given by path. Each listed path is the directory exactly as given joined to the names below
# it, so nothing the caller wrote is tidied away. Sorted by `sort_bytes()`, so the order does
# not depend on the locale and a non-ASCII path is kept as given.
#
# One walk both lists and checks, so what is checked and what is listed cannot differ. A
# directory that cannot be opened, and a symbolic link to a directory (not followed, since
# one pointing above itself would list the same files without end), are reported in a
# classed warning rather than passed over. Hidden files and directories are skipped.
index_list <- function(path, ext, recurse) {
  # A directory by the type of what the path leads to, not `dir.exists()`, which says yes to a
  # socket or a block device too (#14).
  is_dir <- path_type_resolved(path) %in% "directory"
  files <- character()
  closed <- character()
  linked <- character()
  join <- function(d, name) {
    if (!length(name)) return(character()) # `paste0("d/", character())` is "d/", not empty
    if (endsWith(d, "/")) paste0(d, name) else file.path(d, name)
  }
  # `list.files()` returns nothing, without a signal, for a directory it cannot open, and
  # `file.access()` can say yes where opening fails (macOS privacy protection, a network
  # mount), so opening is asked of fs, which raises an error where it cannot open. The names
  # come from `list.files()`, which keeps their bytes in every locale, where fs's listing
  # converts them (research/encoding.md). Each entry's type is its own (lstat): a link is a
  # link, found on Windows as elsewhere. A directory that can be listed but not searched (mode
  # r--) gives names whose types cannot be read, so one where no entry can be typed is closed
  # too; an entry gone between the listing and its type is passed over. Regular files, and
  # links that do not lead to a directory, are files; a link to a directory is reported; a
  # FIFO, socket or device is not a photo and is not read, since reading a FIFO blocks.
  walk <- function(d) {
    opened <- tryCatch({
      fs::dir_ls(path_fs(d), all = FALSE)
      TRUE
    }, error = function(e) FALSE)
    names <- if (opened) list.files(d, all.files = FALSE, no.. = TRUE) else character()
    full <- join(d, names)
    type <- as.character(suppressWarnings(fs::file_info(path_fs(full), fail = FALSE)$type))
    if (!opened || (length(type) && all(is.na(type)))) {
      closed <<- c(closed, d)
      return(invisible())
    }
    full <- full[!is.na(type)]
    type <- type[!is.na(type)]
    link <- type == "symlink"
    link_dir <- link
    link_dir[link] <- path_type_resolved(full[link]) %in% "directory"
    files <<- c(files, full[type == "file" | (link & !link_dir)])
    if (!recurse) return(invisible())
    linked <<- c(linked, full[link_dir])
    for (s in full[type == "directory"]) walk(s)
  }
  for (p in path[is_dir]) walk(p)

  for (what in list(
    list(paths = closed, says = "could not be opened"),
    list(paths = linked, says = "{?is a link/are links} to another directory, not followed")
  )) {
    if (length(what$paths)) {
      paths <- sort_bytes(what$paths)
      cli::cli_warn(
        c(
          paste0("{length(paths)} director{?y/ies} ", what$says, ", so the files in {?it/them} are not listed."),
          i = "The paths are in the warning's {.field paths} field."
        ),
        class = "flick_unlisted", paths = paths
      )
    }
  }

  if (!is.null(ext)) {
    files <- files[fold_case(path_ext_bytes(files)) %in% fold_case(ext)]
  }
  sort_bytes(unique(c(path[!is_dir], files)))
}

# Whether each path is itself a symbolic link (lstat). A path that cannot be stat'ed (gone, or
# in a folder that cannot be searched) is not one, and stops nothing: `fs::is_link()` raises
# there.
index_is_link <- function(path) {
  type <- suppressWarnings(fs::file_info(path_fs(path), fail = FALSE)$type)
  !is.na(type) & type == "symlink"
}

# The type of what each path leads to once every link is followed: `normalizePath()` follows
# the whole chain (realpath) and returns the path unchanged where it cannot (a target gone or
# unreachable, a loop), so the type of what it returns, read without following (lstat), is the
# answer, and `"symlink"` there means a link that cannot be followed. `NA` where nothing can be
# read. Not `fs::file_info(follow = TRUE)`, which loops without end on a link to a link (fs
# 2.1.0, an open fs issue).
path_type_resolved <- function(path) {
  real <- suppressWarnings(normalizePath(path, mustWork = FALSE))
  as.character(suppressWarnings(fs::file_info(path_fs(real), fail = FALSE)$type))
}

# Read each file in `x$path` into its row.
index_fill <- function(x) {
  n <- nrow(x)
  # Whether each path is a symbolic link, read from the path itself (lstat), and where a link
  # leads, as it holds it. Asked of every row, so a file given by path, which no listing
  # walks, is asked too. `Sys.readlink()` returns the text the link holds; `fs::link_path()`
  # tidies it (a repeated `/` collapsed), so it is used only where `Sys.readlink()` gives
  # nothing, as on Windows.
  link <- index_is_link(x$path)
  target <- Sys.readlink(x$path[link])
  blank <- is.na(target) | !nzchar(target)
  target[blank] <- vapply(x$path[link][blank], function(p) {
    tryCatch(as.character(fs::link_path(path_fs(p))), error = function(e) NA_character_)
  }, character(1), USE.NAMES = FALSE)
  x$symlink[link] <- target
  # What each path leads to once every link is followed: only a regular file is read, so a
  # FIFO, which would block the read, or a device is not, whether given by path or reached
  # through a link.
  followed <- path_type_resolved(x$path)
  problems <- vector("list", n)
  na_chr <- rep(NA_character_, n)
  raw <- data.frame(
    datetime = na_chr, offset = na_chr, make = na_chr, model = na_chr, stringsAsFactors = FALSE
  )
  backend <- logical(n)

  for (k in seq_len(n)) {
    f <- x$path[k]
    if (link[k] && (is.na(followed[k]) || followed[k] == "symlink")) {
      problems[[k]] <- "the symbolic link cannot be followed: its target is gone or cannot be reached"
      next
    }
    if (!is.na(followed[k]) && followed[k] != "file") {
      problems[[k]] <- paste0(
        if (link[k]) "the symbolic link leads to a " else "it is a ",
        gsub("_", " ", followed[k], fixed = TRUE), ", not a file"
      )
      next
    }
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
      meta <- exiftool_meta(x$path[backend], x$media_type[backend])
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
  own_offset <- exif_time_offset(local$offset)
  own <- own_offset$value
  offset$problem <- ifelse(is.na(offset$problem), own_offset$problem, offset$problem)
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
    p <- text_native(p[!is.na(p)]) # the problems quote values read from the file, under any mark
    x$problem[k] <- if (length(p)) paste(p, collapse = "; ") else NA_character_
  }
  x
}
