#' Write a copy of each photo with its metadata, or only its location, removed
#'
#' Writes a copy of each photo into the folder `to`, under the photo's own name, with all its
#' metadata removed, or only where it was taken. The photo itself is never changed. Every photo
#' is a row in the result.
#'
#' - **`what = "all"` removes everything but how to show the pixels:** when and where the photo
#'   was taken, the camera, captions, thumbnails, every EXIF, XMP, IPTC and PNG text tag. The
#'   orientation and the colour profile stay, since they say how the pixels are shown, not
#'   anything about the photo: without its orientation a portrait shows on its side.
#' - **`what = "location"` removes only where it was taken**: every tag ExifTool counts as a
#'   location, in any group -- coordinates and altitude (EXIF's GPS, XMP's, the IPTC location
#'   fields', Darwin Core's, a drone's, GeoTIFF's tie points), place names (city, country,
#'   sublocation), a mobile cell's identity, a drone's or camera's pose -- and keeps the rest:
#'   when it was taken, the camera, captions. A location held in a camera's maker notes, which
#'   ExifTool does not write, is reported, not removed: the row is `failed` and names it.
#' - **A TIFF's own tags cannot be removed:** ExifTool will not delete a TIFF's first IFD, which
#'   holds its camera, artist and copyright, so `what = "all"` on a TIFF is `failed`, with
#'   nothing written; `what = "location"` works on a TIFF.
#' - **The pixels are not touched.** Only the metadata is rewritten, through ExifTool, so a JPEG
#'   loses no quality.
#' - **Each copy is checked by reading it back with ExifTool**, for every group the removed tags
#'   can be held in, before it is placed. A copy that still holds what was to be removed is
#'   `failed`, and nothing is written.
#' - **A copy that would be the photo's own bytes is not written:** a photo with no location, say,
#'   is `unchanged`.
#' - **The copy keeps the photo's name**, nothing is overwritten unless asked, and a photo in `x`
#'   is never replaced, as in [flk_derive_resize()].
#'
#' ExifTool edits only a copy flick stages in the session's temporary folder, under a name it
#' chose, so no path a caller gave is passed to it. It and the exiftoolr package must be
#' installed.
#'
#' @inheritParams flk_derive_resize
#' @param what One of `"all"` or `"location"`: what to remove.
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
#' y <- flk_derive_strip(x, to, what = "location")
#' # IMG_0002.JPG holds no location, so no copy of it is written.
#' data.frame(file = basename(y$from), y[c("time_local", "gps_lat", "camera", "status")])
#' unlink(to, recursive = TRUE)
flk_derive_strip <- function(x, to, what = c("all", "location"), overwrite = FALSE) {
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
    if (what == "all" && identical(bytes_type(bytes), "image/tiff")) {
      stop(
        "ExifTool cannot remove a TIFF's own tags (its first IFD: the camera, artist, copyright); ",
        "convert it with flk_derive_resize(format = ) first, or remove only its location",
        call. = FALSE
      )
    }
    file <- tempfile("flick-strip-", fileext = paste0(".", media_ext(bytes_type(bytes))))
    on.exit(unlink(file), add = TRUE)
    writeBin(bytes, file)
    why <- exiftool_write(file, strip_args(what))
    if (!is.null(why)) stop(why, call. = FALSE)
    # Checked before anything else, so a photo whose location ExifTool missed is never called
    # unchanged.
    why <- strip_verify(file, what)
    if (!is.null(why)) stop(why, call. = FALSE)
    out <- readBin(file, "raw", file.size(file))
    if (identical(out, bytes)) {
      derive_unchanged(paste0("the photo holds no ", if (what == "all") "metadata" else "location", " to remove"))
    }
    list(bytes = out, verify = function(back) NULL)
  }
  derive_rows(x, to, overwrite, make)
}

# What a location is: every tag ExifTool itself puts in its `Location` group (family 2) --
# coordinates, altitude, place names, a mobile cell's identity, a drone's or camera's pose,
# GeoTIFF's tie points -- and EXIF's GPS block. flick keeps no list of its own, since every list
# so far missed a name (#7's review rounds 3 to 5). The check reads that group and, wider, every
# tag whose name holds one of `strip_position_words`, but those that hold no location
# (`strip_not_location`: an autofocus flag, an ISO speed, a Kodak region of interest, and the GPS
# times, which are when, not where), and any in the colour profile, which both modes keep (its
# colorant table's `Colorant1Coordinates`); a test compares ExifTool's own lists of writable tags
# and fails on one those words reach outside the group, so the check never flags a tag the
# deletion was not meant to remove. Of the read-only tags the words or the group reach (walked in
# ExifTool's table for #7's review round 6), the rest are derived (`Composite`), extracted only on
# request (`Extra`'s geolocation, macOS Spotlight's), held in maker notes ExifTool does not write
# (a FLIR camera's GPS, which leaves the row `failed`), or in files flick does not take as photos
# (video streams, DICOM, MXF). A GeoTIFF's keys are decoded from IFD0's GeoTIFF directory tags,
# which sit outside the group, so those are deleted by name.
strip_position_words <- "gps|latitude|longitude|coordinat"
strip_not_location <- c(
  "AFCoordinatesAvailable", "ISOSpeedLatitudeyyy", "ISOSpeedLatitudezzz", "GPSDateStamp", "GPSDateTime", "GPSTimeStamp",
  "OmenROICoordinates"
)

# ExifTool's arguments for each `what`. Every tag is deleted, then the orientation and colour
# profile copied back from the file itself; ExifTool keeps a JPEG's Adobe segment, which CMYK
# colours depend on, under `-all=` (measured, 13.55).
strip_args <- function(what) {
  switch(what,
    all = c("-all=", "-tagsfromfile", "@", "-Orientation", "-ICC_Profile"),
    location = c(
      "-gps:all=", "-Location:all=", "-GeoTiffDirectory=", "-GeoTiffDoubleParams=", "-GeoTiffAsciiParams=",
      "-PixelScale=", "-ModelTransform="
    )
  )
}

# Why a stripped file is not what was asked, or NULL, from ExifTool's own read of it: flick's JPEG
# reader reads no XMP, so it cannot see a location held there.
strip_verify <- function(path, what) {
  tags <- c("Location:all", "*GPS*", "*Latitude*", "*Longitude*", "*Coordinat*")
  if (what == "all") tags <- c(tags, "DateTimeOriginal", "CreateDate", "ModifyDate", "CreationDate", "Make", "Model")
  res <- tryCatch(exiftool_run(path, tags), error = function(e) e)
  if (inherits(res, "error")) return(paste0("the copy could not be read back by ExifTool: ", conditionMessage(res)))
  held <- setdiff(names(res), "SourceFile")
  held <- held[!sub("^[^:]*:", "", held) %in% strip_not_location & !grepl("^ICC", held)]
  held <- held[vapply(held, function(col) any(!is.na(res[[col]]) & nzchar(as.character(res[[col]]))), logical(1))]
  if (length(held)) {
    return(paste0(
      "the copy still holds ", if (what == "all") "metadata" else "a location", ": ",
      paste(sort_bytes(held), collapse = ", ")
    ))
  }
  NULL
}
