#' Write a copy of each photo with its metadata, or only its position, removed
#'
#' Writes a copy of each photo into the folder `to`, under the photo's own name, with all its
#' metadata removed, or only where it was taken. The photo itself is never changed. Every photo
#' is a row in the result.
#'
#' - **`what = "all"` removes everything but how to show the pixels:** when and where the photo
#'   was taken, the camera, captions, thumbnails, every EXIF, XMP, IPTC and PNG text tag. The
#'   orientation and the colour profile stay, since they say how the pixels are shown, not
#'   anything about the photo: without its orientation a portrait shows on its side.
#' - **`what = "position"` removes only the position**: EXIF's GPS group and every tag, in any
#'   group, that holds a position, by its name (XMP's, the IPTC location fields', Darwin Core's,
#'   a drone's), and keeps the rest, a place's name included.
#' - **The pixels are not touched.** Only the metadata is rewritten, through ExifTool, so a JPEG
#'   loses no quality.
#' - **Each copy is checked by reading it back with ExifTool**, for every group the removed tags
#'   can be held in, before it is placed. A copy that still holds what was to be removed is
#'   `failed`, and nothing is written.
#' - **A copy that would be the photo's own bytes is not written:** a photo with no position, say,
#'   is `unchanged`.
#' - **The copy keeps the photo's name**, nothing is overwritten unless asked, and a photo in `x`
#'   is never replaced, as in [flk_derive_resize()].
#'
#' ExifTool edits only a copy flick stages in the session's temporary folder, under a name it
#' chose, so no path a caller gave is passed to it. It and the exiftoolr package must be
#' installed.
#'
#' @inheritParams flk_derive_resize
#' @param what One of `"all"` or `"position"`: what to remove.
#'
#' @return A [tibble::tibble] with one row per row of `x`, as [flk_derive_resize()] returns, with
#'   one more `status`: `"unchanged"`, the photo holds nothing to remove, so no copy is written.
#' @export
#'
#' @examplesIf flick:::exiftool_available()
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(file.path(photos, "site_a"))
#' data.frame(file = basename(x$path), x[c("time_local", "gps_lat", "camera")])
#'
#' to <- file.path(tempdir(), "flick-stripped")
#' dir.create(to, showWarnings = FALSE)
#' y <- flk_derive_strip(x, to, what = "position")
#' # IMG_0002.JPG holds no position, so no copy of it is written.
#' data.frame(file = basename(y$from), y[c("time_local", "gps_lat", "camera", "status")])
#' unlink(to, recursive = TRUE)
flk_derive_strip <- function(x, to, what = c("all", "position"), overwrite = FALSE) {
  to <- derive_to(if (missing(to)) NULL else to, !missing(to))
  what <- match.arg(what)
  derive_need("exiftoolr", "Removing a photo's metadata")
  if (!exiftool_available()) {
    cli::cli_abort(
      c(
        "Removing a photo's metadata needs ExifTool.",
        i = "Install it from {.url https://exiftool.org}, or with {.code exiftoolr::install_exiftool()}."
      ),
      class = c("flick_error_missing", "flick_error"), package = "ExifTool"
    )
  }

  make <- function(bytes, k) {
    file <- tempfile("flick-strip-", fileext = paste0(".", media_ext(bytes_type(bytes))))
    on.exit(unlink(file), add = TRUE)
    writeBin(bytes, file)
    why <- exiftool_write(file, strip_args(what))
    if (!is.null(why)) stop(why, call. = FALSE)
    # Checked before anything else, so a photo whose position ExifTool missed is never called
    # unchanged.
    why <- strip_verify(file, what)
    if (!is.null(why)) stop(why, call. = FALSE)
    out <- readBin(file, "raw", file.size(file))
    if (identical(out, bytes)) {
      derive_unchanged(paste0("the photo holds no ", if (what == "all") "metadata" else "position", " to remove"))
    }
    list(bytes = out, verify = function(back) NULL)
  }
  derive_rows(x, to, overwrite, make)
}

# What a position is, by the names of the tags that hold one. Every tag ExifTool can write whose
# name holds one of these words holds a position or a part of one (an altitude, a datum, the
# GPS block's version), but the three named in `strip_not_position` (an autofocus flag and an
# ISO speed). The deletion is `-gps:all=`, every tag whose name holds "GPS", and the named tags
# without it (`strip_position_named`); the check reads every tag holding any of the words, a
# wider question than the deletion, so a position held under a name it does not list is seen.
# A test walks ExifTool's own table of writable tags (`exiftool -listw`) and fails on any name
# the words reach that the deletion does not.
strip_position_words <- "gps|latitude|longitude|coordinat"
strip_not_position <- c("AFCoordinatesAvailable", "ISOSpeedLatitudeyyy", "ISOSpeedLatitudezzz")
strip_position_named <- c(
  "DCCoordinatePrecision", "DCCoordinateUncertaintyInMeters", "DCDecimalLatitude", "DCDecimalLongitude",
  "DCVerbatimCoordinates", "DCVerbatimCoordinateSystem", "DCVerbatimLatitude", "DCVerbatimLongitude",
  "EarthPosLatitude", "EarthPosLongitude", "Latitude", "Longitude"
)

# ExifTool's arguments for each `what`. Every tag is deleted, then the orientation and colour
# profile copied back from the file itself; ExifTool keeps a JPEG's Adobe segment, which CMYK
# colours depend on, under `-all=` (measured, 13.55). A position is deleted as above; a place's
# name (`LocationCreatedCity`) is not a position, and stays.
strip_args <- function(what) {
  switch(what,
    all = c("-all=", "-tagsfromfile", "@", "-Orientation", "-ICC_Profile"),
    position = c("-gps:all=", "-*gps*=", paste0("-", strip_position_named, "="))
  )
}

# Why a stripped file is not what was asked, or NULL, from ExifTool's own read of it: flick's JPEG
# reader reads no XMP, so it cannot see a position held there. It reads every tag holding a
# position word, wider than the deletion (above).
strip_verify <- function(path, what) {
  words <- c("*GPS*", "*Latitude*", "*Longitude*", "*Coordinat*")
  tags <- if (what == "all") {
    c(words, "DateTimeOriginal", "CreateDate", "ModifyDate", "CreationDate", "Make", "Model")
  } else {
    words
  }
  res <- tryCatch(exiftool_run(path, tags), error = function(e) e)
  if (inherits(res, "error")) return(paste0("the copy could not be read back by ExifTool: ", conditionMessage(res)))
  held <- setdiff(names(res), "SourceFile")
  held <- held[!sub("^[^:]*:", "", held) %in% strip_not_position]
  held <- held[vapply(held, function(col) any(!is.na(res[[col]]) & nzchar(as.character(res[[col]]))), logical(1))]
  if (length(held)) {
    return(paste0(
      "the copy still holds ", if (what == "all") "metadata" else "a position", ": ",
      paste(sort_bytes(held), collapse = ", ")
    ))
  }
  NULL
}
