# The `derive` family's shared harness: one photo's row in, one changed copy out, written into
# the folder the caller names under the photo's own name, and read back before it is placed.
#
# A copy is made from the photo's bytes, never its path: the file is read once, its SHA-256
# checked against the row, and the bytes handed to magick or, for ExifTool, written to a temporary
# file with an ASCII name, so no relative or non-ASCII path reaches either library
# (research/exiftool.md, research/encoding.md). The copy is staged in the session's temporary
# folder, read back with `flk_index_read()` and checked, then placed by the `organise` family's
# harness (`organise_place()`, `organise_existing()`): copied beside its target under a temporary
# name, its checksum checked, renamed into place, nothing overwritten unless asked and never a
# photo in `x`.

# The rows every `derive` function returns: crate's `photo_files` row of each copy, as read back
# from the copy, with `derived_from` the checksum of the photo it was made from, and three columns
# of flick's own: `from`, the photo's path; `status`; `detail`.
flk_proto_derive <- function(n = 0L) {
  out <- flk_proto_files(n)
  out$from <- character(n)
  out$status <- character(n)
  out$detail <- rep(NA_character_, n)
  out
}

# Whether a package is installed, alone, so a test can stand in for it.
pkg_available <- function(pkg) requireNamespace(pkg, quietly = TRUE)

# Refuse a call whose package is not installed, naming what to install.
derive_need <- function(pkg, why) {
  if (!pkg_available(pkg)) {
    cli::cli_abort(
      c(
        "{why} needs the {.pkg {pkg}} package.",
        i = "Install it with {.code install.packages(\"{pkg}\")}."
      ),
      class = c("flick_error_missing", "flick_error"), package = pkg
    )
  }
  invisible(TRUE)
}

# Refuse a missing or unusable `to`, which the old resize would have written to the root of the
# disk. Returns `to` held as its bytes, any trailing `/` removed.
derive_to <- function(to, given) {
  if (!given) {
    cli::cli_abort(
      c(
        "{.arg to} is missing: a copy is written only into a folder the caller names.",
        i = "Give an existing folder."
      ),
      class = c("flick_error_to", "flick_error")
    )
  }
  chk::chk_string(to)
  chk::chk_not_any_na(to)
  to <- text_native(to)
  if (!path_type_resolved(to) %in% "directory") {
    cli::cli_abort(
      c("{.arg to} must be an existing folder.", x = "{.path {path_show(to)}}"),
      class = c("flick_error_to", "flick_error"), paths = to
    )
  }
  if (nchar(to, type = "bytes") > 1L) to <- sub("/+$", "", to, useBytes = TRUE)
  to
}

# A photo magick or ExifTool could not read: the row is `unreadable`, not `failed`.
derive_unreadable <- function(why) {
  stop(structure(
    class = c("flick_derive_unreadable", "error", "condition"), list(message = why, call = NULL)
  ))
}

# A copy that would be the photo's own bytes: the row is `unchanged`, and nothing is written.
derive_unchanged <- function(why) {
  stop(structure(
    class = c("flick_derive_unchanged", "error", "condition"), list(message = why, call = NULL)
  ))
}

# ExifTool's arguments to carry a photo's metadata into a copy: every tag into its own group, but
# the orientation (the copy is upright in its pixels); then when, where and with what camera it
# was taken written into EXIF as well, which flick's JPEG reader reads, since XMP stays XMP. A
# position goes in from the signed XMP value, then from ExifTool's signed Composite of EXIF's,
# where there is one, each setting its hemisphere. EXIF's offset is written from the row (`NULL`
# where the rows have no `time_offset`), since XMP holds it inside its time.
carry_args <- function(src, offset = NULL) {
  gps <- unlist(lapply(c("XMP-exif", "Composite"), function(from) {
    unlist(lapply(c("GPSLatitude", "GPSLongitude"), function(tag) {
      c(paste0("-EXIF:", tag, "<", from, ":", tag), paste0("-EXIF:", tag, "Ref<", from, ":", tag))
    }))
  }))
  c(
    "-tagsfromfile", src, "-all:all", "--Orientation",
    "-tagsfromfile", src, "-EXIF:DateTimeOriginal<DateTimeOriginal",
    gps, "-IFD0:Make<Make", "-IFD0:Model<Model",
    # The offset is the row's, deleted where the row has none, so a copy never gains an instant
    # its photo's row does not give; where rows carry no offset at all, the photo's own stays.
    if (!is.null(offset)) paste0("-EXIF:OffsetTimeOriginal=", if (is.na(offset)) "" else offset)
  )
}

# The media type of a file's bytes, from their head.
bytes_type <- function(bytes) media_sniff(bytes[seq_len(min(64L, length(bytes)))])$type

# The photo's bytes as magick holds them, or `unreadable` with magick's reason.
derive_image <- function(bytes) {
  tryCatch(
    magick::image_read(bytes),
    error = function(e) derive_unreadable(paste0("magick could not read it: ", conditionMessage(e)))
  )
}

# The image as it is meant to be viewed: rotated as its EXIF orientation asks, the tag then 1, so
# a copy stays upright in any format, one that holds no orientation included.
derive_upright <- function(img) magick::image_orient(img)

# The image encoded in `format`. ImageMagick writes a PNG of a changed image with a `tIME` chunk
# holding the moment of writing, so two runs would make different bytes and a second run could
# not find its copy `present`; the chunk is left out (measured: TIFF, WebP, JPEG and HEIC
# output is the same from run to run without it).
derive_encode <- function(img, format, quality) {
  if (identical(tolower(format), "png")) magick::image_set_defines(img, c("png:exclude-chunk" = "tIME"))
  magick::image_write(img, format = format, quality = quality)
}

# magick's name for an output format, checked; `NULL` keeps each photo's own.
derive_format <- function(format) {
  if (is.null(format)) return(NULL)
  chk::chk_string(format)
  f <- tolower(format)
  if (f == "jpg") f <- "jpeg"
  if (f == "tif") f <- "tiff"
  if (!f %in% c("jpeg", "png", "tiff", "webp")) {
    cli::cli_abort(
      "{.arg format} must be one of {.val {c('jpeg', 'png', 'tiff', 'webp')}}, not {.val {format}}.",
      class = c("flick_error_format", "flick_error")
    )
  }
  f
}

# The extension a copy in `format` is given.
derive_ext <- function(format) {
  switch(format, jpeg = "jpg", tiff = "tif", format)
}

derive_quality <- function(quality) {
  if (is.null(quality)) return(NULL)
  chk::chk_whole_number(quality)
  chk::chk_range(quality, c(1, 100))
  as.integer(round(quality))
}

# The media type a copy in `format` reads back as.
derive_media_type <- function(format) {
  switch(format, jpeg = "image/jpeg", png = "image/png", tiff = "image/tiff", webp = "image/webp", NA_character_)
}

# Make one copy of each photo in `x` and place it in `to` under the photo's own name.
#
# - `ext`: `NULL` to keep each photo's extension as its name has it, or the extension every copy
#   is given (a format conversion).
# - `make(bytes, k)`: the copy of row `k`'s photo, from its bytes, as a list with `bytes` (raw)
#   and `verify`, a function of the copy's read-back row (whose `path` is the staged copy)
#   returning `NULL` or why the copy is not what was asked. It signals `derive_unreadable()` for
#   a photo it cannot read and `derive_unchanged()` for a copy that would be the photo itself;
#   any other error is a `failed` row with its message.
#
# - `carry`: when the copy read back lacks a time, position or camera the row has, carry the
#   photo's metadata into it with ExifTool (a conversion drops it: HEIC to JPEG keeps no EXIF).
derive_rows <- function(x, to, overwrite, make, ext = NULL, carry = FALSE) {
  check_need(x, c("path", "checksum"))
  chk::chk_flag(overwrite)

  n <- nrow(x)
  out <- flk_proto_derive(n)
  if (!n) return(flk_conform(out, "photo_files"))
  path <- text_native(as.character(x$path))
  checksum <- check_text(x$checksum)
  out$from <- path
  out$derived_from <- checksum
  status <- rep(NA_character_, n)
  detail <- rep(NA_character_, n)
  back <- vector("list", n)

  unreadable <- is.na(path) | is.na(checksum)
  status[unreadable] <- "unreadable"
  detail[unreadable] <- "not a readable photo: it has no path or no checksum"
  if ("media_type" %in% names(x)) {
    type <- check_text(x$media_type)
    hit <- is.na(status) & is.na(type)
    status[hit] <- "unreadable"
    detail[hit] <- "not a readable photo: it has no media type"
    hit <- is.na(status) & !startsWith(type, "image/")
    status[hit] <- "unreadable"
    detail[hit] <- paste0("not an image: ", type[hit])
  }

  # The copy's name is the photo's own, its extension changed only by a conversion.
  base <- basename(path)
  own <- path_ext_bytes(path)
  stem <- ifelse(!is.na(own) & nzchar(own), sub("\\.[^.]+$", "", base, useBytes = TRUE), base)
  file <- if (is.null(ext)) base else paste0(stem, ".", ext)
  target <- rep(NA_character_, n)
  ok <- is.na(status)
  target[ok] <- text_native(file.path(to, file))[ok]

  # One name, by its letters in any case: different photos refused. One photo's bytes at two
  # paths are one group under the first row's name (`lead`): each row is tried in turn until one
  # places a copy, and the rest then name that copy.
  lead <- seq_len(n)
  for (g in group_rows(fold_case(target), which(ok))) {
    if (length(g) < 2L) next
    if (length(unique(checksum[g])) > 1L) {
      status[g] <- "name_clash"
      detail[g] <- sprintf("%d different photos would be given this name", length(unique(checksum[g])))
    } else {
      lead[g[-1]] <- g[1]
      target[g[-1]] <- target[g[1]]
    }
  }

  sources <- organise_id(path)
  sources <- sources[!is.na(sources)]
  stage <- tempfile("flick-derive-")
  if (!dir.create(stage)) {
    cli::cli_abort("A temporary folder to stage the copies in could not be made.", class = "flick_error")
  }
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  # Every copy placed in this call (copied, overwritten or present): the file the disk gives for
  # its target, its checksum, the row that placed it. `maker[k]` is the row whose copy row `k`
  # names, itself where it placed one.
  placed_id <- character()
  placed_sum <- character()
  placed_row <- integer()
  maker <- rep(NA_integer_, n)
  # Row `k` names the copy row `m` placed: its path, in that row's spelling, and its row.
  name_copy <- function(k, m, why) {
    status[k] <<- "same_bytes"
    target[k] <<- target[m]
    back[k] <<- back[m]
    maker[k] <<- m
    detail[k] <<- paste0("the same bytes as ", path[m], ", ", why)
  }

  for (k in which(is.na(status))) {
    grp <- which(lead == lead[k])
    done <- grp[grp < k & !is.na(maker[grp])]
    if (length(done)) {
      name_copy(k, maker[done[1]], "made by that row")
      next
    }
    # Anything that goes wrong in one row is that row's failure, never the call's.
    res <- tryCatch(
      derive_place(path[k], checksum[k], target[k], to, k, make, stage, overwrite, sources,
                   if (carry) derive_had(x, k) else list(), placed_id, placed_sum),
      error = function(e) {
        list(status = "failed", detail = paste0("the copy could not be made: ", conditionMessage(e)))
      }
    )
    # The staged files go with the row, so the temporary folder never holds more than one.
    unlink(list.files(stage, full.names = TRUE, all.files = TRUE, no.. = TRUE))
    if (!is.null(res$seen)) {
      name_copy(k, placed_row[res$seen], "placed by that row under a name the file system takes as this one")
      next
    }
    status[k] <- res$status
    detail[k] <- if (is.null(res$detail)) NA_character_ else res$detail
    if (!is.null(res$clash)) {
      detail[k] <- paste0(
        "the file system takes this name to be the one given to the copy of ", path[placed_row[res$clash]]
      )
    }
    if (res$status %in% c("copied", "overwritten", "present")) {
      if (!is.null(res$note)) detail[k] <- res$note
      back[k] <- list(res$back)
      maker[k] <- k
      placed_id <- c(placed_id, organise_id(target[k]))
      placed_sum <- c(placed_sum, res$sum)
      placed_row <- c(placed_row, k)
    }
  }

  cols <- setdiff(names(flk_proto_files()), c("path", "derived_from"))
  for (k in which(!vapply(back, is.null, logical(1)))) {
    for (col in cols) out[[col]][k] <- back[[k]][[col]]
  }
  out$path <- target
  out$status <- status
  out$detail <- detail
  flk_conform(out, "photo_files")
}

# One row made and placed: `derive_one()`, then, where a regular file is at the target, whether
# it is a copy this call placed under a name the file system takes as this one (`seen`, that
# copy's index in `placed_id`, when the bytes are the same; `clash`, when not), or another file.
# The note of metadata not carried, and the read-back row, ride through every outcome.
derive_place <- function(from, checksum, target, to, k, make, stage, overwrite, sources, had,
                         placed_id, placed_sum) {
  res <- derive_one(from, checksum, target, to, k, make, stage, overwrite, sources, had)
  if (!identical(res$status, "file_seen")) return(res)
  keep <- res[c("sum", "back", "note")]
  seen <- match(organise_id(target), placed_id)
  if (is.na(seen)) return(c(organise_existing(res$staged, res$sum, target, overwrite, sources), keep))
  if (identical(placed_sum[seen], res$sum)) return(list(status = "same_bytes", seen = seen))
  list(status = "name_clash", clash = seen)
}

# One row: read the photo, check it is the one indexed, make the copy, stage and read it back,
# carry the metadata a conversion dropped, check it, and place it. Returns a status and detail,
# with the staged copy, its checksum, its read-back row and a note of metadata not carried; or
# `"file_seen"` where a regular file is at the target.
derive_one <- function(from, checksum, target, to, k, make, stage, overwrite, sources, had = list()) {
  bytes <- tryCatch(
    readBin(from, "raw", file.size(from)),
    error = function(e) NULL, warning = function(w) NULL
  )
  if (is.null(bytes)) return(list(status = "failed", detail = "the photo could not be read"))
  if (!identical(digest::digest(bytes, algo = "sha256", serialize = FALSE), checksum)) {
    return(list(status = "failed", detail = "the photo changed since it was indexed: its checksum is not the row's"))
  }
  made <- tryCatch(make(bytes, k), error = function(e) e)
  if (inherits(made, "flick_derive_unreadable")) {
    return(list(status = "unreadable", detail = conditionMessage(made)))
  }
  if (inherits(made, "flick_derive_unchanged")) {
    return(list(status = "unchanged", detail = conditionMessage(made)))
  }
  if (inherits(made, "error")) {
    return(list(status = "failed", detail = paste0("the copy could not be made: ", conditionMessage(made))))
  }
  # Named by the row and the format its bytes are, so ExifTool takes it as what it is.
  staged <- file.path(stage, paste0(k, ".", media_ext(bytes_type(made$bytes))))
  writeBin(made$bytes, staged)
  sum <- digest::digest(made$bytes, algo = "sha256", serialize = FALSE)
  back <- suppressWarnings(flk_index_read(staged))
  if (!identical(back$checksum, sum)) {
    return(list(status = "failed", detail = "the copy read back is not the bytes made"))
  }
  why <- made$verify(back)
  if (!is.null(why)) return(list(status = "failed", detail = why))
  note <- NULL
  lost <- derive_lost(had, back)
  if (length(lost)) {
    carried <- derive_carry(bytes, staged, stage, k, lost, back, had[["time_offset"]])
    if (!is.null(carried$failed)) return(list(status = "failed", detail = carried$failed))
    back <- carried$back
    sum <- back$checksum
    note <- carried$note
  }
  res <- organise_place(staged, sum, target, to, list(), overwrite)
  c(res, list(staged = staged, sum = sum, back = back, note = note))
}

# What the photo's row says of when, where and with what camera it was taken, for the fields the
# row has.
derive_had <- function(x, k) {
  cols <- intersect(c("time_local", "time_offset", "gps_lat", "camera"), names(x))
  stats::setNames(lapply(cols, function(col) x[[col]][k]), cols)
}

# The fields the row has and the copy read back lacks, by name: "time", "time offset",
# "position", "camera".
derive_lost <- function(had, back) {
  said <- derive_said
  lost <- names(had)[vapply(names(had), function(col) !is.na(had[[col]]) && is.na(back[[col]]), logical(1))]
  unname(said[lost])
}

# The row's columns for each fact a copy carries, by the name a note gives it.
derive_said <- c(time_local = "time", time_offset = "time offset", gps_lat = "position", camera = "camera")

# Carry the photo's metadata into the staged copy with ExifTool, every tag but Orientation (the
# copy is upright in its pixels), and read it back. Without ExifTool the copy is kept as it is,
# and the note says what it does not carry.
derive_carry <- function(bytes, staged, stage, k, lost, back, had_offset = NULL) {
  what <- paste(lost, collapse = ", ")
  if (!exiftool_available()) {
    # flick reads a JPEG's metadata itself; any other format's only through ExifTool, so there a
    # value missing from the read-back is one not read, not one the copy lacks.
    if (!identical(back$media_type, "image/jpeg")) {
      return(list(back = back, note = paste0(
        "the copy's ", what, " could not be checked: ", back$media_type,
        " is read through ExifTool; install ExifTool and the exiftoolr package"
      )))
    }
    # A JPEG's EXIF flick reads itself; its XMP, where magick may have kept the facts, only
    # through ExifTool.
    return(list(back = back, note = paste0(
      "the copy's EXIF does not hold the photo's ", what, ", and its XMP is read only through ExifTool; ",
      "install ExifTool and the exiftoolr package to carry it there and check it"
    )))
  }
  # The row's offset is written into the copy, so it must be one: a caller's own rows can hold
  # anything.
  if (!is.null(had_offset) && !is.na(had_offset) && is.na(exif_time_offset(had_offset)$value)) {
    return(list(failed = paste0("the row's time_offset (", had_offset, ") is not a UTC offset such as +05:30")))
  }
  src <- file.path(stage, paste0(k, "-source.", media_ext(bytes_type(bytes))))
  writeBin(bytes, src)
  why <- exiftool_write(staged, carry_args(src, had_offset))
  if (!is.null(why)) return(list(failed = paste0("the photo's ", what, " could not be carried into the copy: ", why)))
  back <- suppressWarnings(flk_index_read(staged))
  cols <- stats::setNames(names(derive_said), derive_said)
  left <- lost[vapply(cols[lost], function(col) is.na(back[[col]]), logical(1))]
  list(back = back, note = if (length(left)) {
    paste0(
      "the copy does not carry the photo's ", paste(left, collapse = ", "),
      ": ExifTool could not write it to ", back$media_type
    )
  })
}
