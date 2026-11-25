#' Write a resized copy of each photo, in its own format or another
#'
#' Writes a smaller copy of each photo into the folder `to`, under the photo's own name, keeping
#' its shape: a portrait stays a portrait. Every photo is a row in the result, saying where its
#' copy went or why there is none, so one photo that cannot be read stops nothing.
#'
#' - **The photo is turned upright first.** A camera often stores a portrait photo on its side
#'   and records, in its EXIF orientation, how to turn it. The copy is turned as the orientation
#'   says and its orientation set to 1, so it is upright in its pixels, in any format.
#' - **`size` is the longest side, or a box.** One number is the longest side of the copy; two
#'   are a box, width then height, that the copy fits inside. Either way the shape is kept,
#'   unless `keep_shape = FALSE` stretches the copy to exactly the box. A photo already smaller
#'   is copied at its own size unless `enlarge = TRUE`.
#' - **The copy keeps the photo's metadata** (when and where it was taken, the camera), so it
#'   indexes as the same moment. magick keeps it in some conversions and drops it in others (a
#'   HEIC made a JPEG keeps none), so where the copy read back lacks what the photo's row has,
#'   it is copied in with ExifTool, every tag but the orientation. Without ExifTool the copy is
#'   made anyway and its `detail` says what it does not carry, or, for a format flick reads only
#'   through ExifTool, what could not be checked. [flk_derive_strip()] removes it.
#' - **The copy keeps the photo's name** in `to`, its extension changed only when `format`
#'   converts it. Its row's `derived_from`, the checksum of the photo it was made from, is what
#'   tells it from its original; [flk_organise_rename()] gives it another name.
#' - **Nothing is overwritten unless asked**, and a copy never replaces a photo in `x`, so `to`
#'   can be the photos' own folder only when a conversion changes the name. A copy the same as
#'   one already at its target is `present`: a second run writes nothing.
#' - **Each copy is checked before it is placed:** read back with [flk_index_read()], its
#'   checksum and size compared with what was made, then copied beside its target under a
#'   temporary name and renamed into place. A copy that fails leaves nothing behind. A photo
#'   that changed since it was indexed is not copied.
#'
#' Resizing decodes and encodes the image, through the magick package, which must be installed.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`. A row with
#'   no checksum, or, where the column exists, no media type or one that is not an image, is not
#'   copied.
#' @param to A string: an existing folder to write the copies into. Required: there is no default.
#' @param size One or two whole numbers of pixels: the longest side, or a box `c(width, height)`.
#'   Required: the size to keep is the caller's, not flick's.
#' @param keep_shape Logical. `FALSE` stretches each copy to exactly the box `size` gives, which
#'   must then be two numbers.
#' @param enlarge Logical. Enlarge a photo smaller than `size`. Ignored when `keep_shape = FALSE`.
#' @param format `NULL` to keep each photo's own format, or one of `"jpeg"` (or `"jpg"`), `"png"`,
#'   `"tiff"` (or `"tif"`) and `"webp"`. A converted copy's extension is `jpg`, `png`, `tif` or
#'   `webp`.
#' @param quality `NULL` for the encoder's default, or a whole number from 1 to 100: the quality
#'   of a lossy format.
#' @param overwrite Logical. Replace another file at the target. A photo in `x` is never replaced.
#'
#' @return A [tibble::tibble] with one row per row of `x`, in its order: crate's `photo_files` row
#'   of each copy, as read back from the copy (see [flk_index_read()] for the columns), and three
#'   more:
#'
#'   - `path`: where the copy is, or would have gone; `NA` for a photo not copied at all.
#'   - `checksum` and the other `photo_files` columns: the copy's, or `NA` where there is none.
#'   - `derived_from`: the checksum of the photo the copy was made from.
#'   - `from`: the path of that photo.
#'   - `status`: one of
#'     - `"copied"`, or `"overwritten"` where `overwrite = TRUE` replaced another file;
#'     - `"present"`: the target already holds this copy;
#'     - `"exists"`: something else is at the target, or the target is a photo in `x`;
#'     - `"name_clash"`: different photos would be given this name, so none is;
#'     - `"same_bytes"`: this photo's bytes, at another path, were copied by an earlier row;
#'     - `"unreadable"`: the row is not a readable image, or magick could not read it;
#'     - `"failed"`: the photo changed since it was indexed, or the copy was not made or not
#'       what was asked.
#'   - `detail`: one sentence, or `NA` for a copy.
#' @export
#'
#' @examplesIf requireNamespace("magick", quietly = TRUE)
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(file.path(photos, "site_a"))
#'
#' # IMG_0001.JPG is stored 32 x 24 on its side; viewed, it is a portrait.
#' data.frame(file = basename(x$path), x[c("width", "height", "orientation")])
#'
#' to <- file.path(tempdir(), "flick-resized")
#' dir.create(to, showWarnings = FALSE)
#' y <- flk_derive_resize(x, to, size = 16)
#' data.frame(file = basename(y$path), y[c("width", "height", "orientation", "status")])
#'
#' # Each copy names the photo it came from by its checksum.
#' identical(y$derived_from, x$checksum)
#'
#' # A second run writes nothing.
#' flk_derive_resize(x, to, size = 16)$status
#' unlink(to, recursive = TRUE)
flk_derive_resize <- function(x, to, size, keep_shape = TRUE, enlarge = FALSE, format = NULL,
                              quality = NULL, overwrite = FALSE) {
  to <- derive_to(if (missing(to)) NULL else to, !missing(to))
  size <- derive_size(size)
  chk::chk_flag(keep_shape)
  chk::chk_flag(enlarge)
  if (!keep_shape && length(size) != 2L) {
    cli::cli_abort(
      "{.code keep_shape = FALSE} needs {.arg size} to be a box, {.code c(width, height)}.",
      class = c("flick_error_size", "flick_error")
    )
  }
  format <- derive_format(format)
  quality <- derive_quality(quality)
  derive_need("magick", "Resizing a photo")

  make <- function(bytes, k) {
    img <- derive_upright(derive_image(bytes))
    info <- magick::image_info(img)[1, ]
    dims <- resize_dims(info$width, info$height, size, keep_shape, enlarge)
    img <- magick::image_resize(img, sprintf("%dx%d!", dims[1], dims[2]))
    out <- derive_encode(img, if (is.null(format)) info$format else format, quality)
    list(bytes = out, verify = function(back) derive_verify(out, back, dims, format))
  }
  derive_rows(x, to, overwrite, make, ext = if (is.null(format)) NULL else derive_ext(format), carry = TRUE)
}

# `size` checked: one or two positive whole numbers.
derive_size <- function(size) {
  ok <- is.numeric(size) && length(size) %in% 1:2 && all(is.finite(size)) &&
    all(size >= 1) && all(size == round(size))
  if (!ok) {
    cli::cli_abort(
      "{.arg size} must be one or two whole numbers of pixels, at least 1.",
      class = c("flick_error_size", "flick_error")
    )
  }
  as.integer(size)
}

# The copy's width and height, from the upright photo's: scaled to fit the longest side or the
# box, never enlarged unless asked, or stretched to the box.
resize_dims <- function(w, h, size, keep_shape, enlarge) {
  if (!keep_shape) return(size)
  s <- if (length(size) == 1L) size / max(w, h) else min(size[1] / w, size[2] / h)
  if (!enlarge) s <- min(s, 1)
  pmax(1L, as.integer(round(c(w, h) * s)))
}

# Why a copy is not what was asked, or NULL: its size, as magick reads the bytes made back (the
# index reader gives a HEIC's coded size, not its picture's), and its media type, as the reader
# gives it, where a format was asked for.
derive_verify <- function(out, back, dims, format) {
  got <- magick::image_info(magick::image_read(out))[1, ]
  if (!identical(c(got$width, got$height), as.integer(dims))) {
    return(sprintf(
      "the copy read back is %d x %d, not the %d x %d made", got$width, got$height, dims[1], dims[2]
    ))
  }
  if (!is.null(format) && !identical(back$media_type, derive_media_type(format))) {
    return(paste0("the copy read back is ", back$media_type, ", not ", derive_media_type(format)))
  }
  NULL
}
