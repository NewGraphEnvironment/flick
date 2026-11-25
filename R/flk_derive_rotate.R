#' Write a turned copy of each photo
#'
#' Writes a copy of each photo turned clockwise by a multiple of 90 degrees into the folder `to`,
#' under the photo's own name. The photo is the one its row's path names, never one found by a
#' piece of its name, and every photo is a row in the result.
#'
#' - **The turn is from the photo as it is viewed.** A photo whose EXIF orientation says to turn
#'   it is turned that way first, then by `angle`, and the copy's orientation set to 1, so the
#'   copy is upright in its pixels, in any format.
#' - **Only multiples of 90 degrees.** Another angle would grow the canvas and fill its corners
#'   with pixels the photo does not have. A negative angle turns anticlockwise: `-90` is `270`.
#' - **Turning re-encodes the image**, through the magick package, which must be installed: a
#'   JPEG loses a little quality each time. The copy keeps the photo's metadata, carried with
#'   ExifTool where a conversion drops it, as [flk_derive_resize()] does.
#' - **The copy keeps the photo's name**, nothing is overwritten unless asked, a photo in `x` is
#'   never replaced, and each copy is read back and checked before it is placed, as in
#'   [flk_derive_resize()].
#'
#' @inheritParams flk_derive_resize
#' @param angle A whole multiple of 90: degrees to turn each photo clockwise.
#'
#' @return A [tibble::tibble] with one row per row of `x`, as [flk_derive_resize()] returns.
#' @export
#'
#' @examplesIf requireNamespace("magick", quietly = TRUE)
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(file.path(photos, "site_a", "IMG_0002.JPG"))
#' x[c("width", "height")]
#'
#' to <- file.path(tempdir(), "flick-rotated")
#' dir.create(to, showWarnings = FALSE)
#' y <- flk_derive_rotate(x, to, angle = 90)
#' y[c("width", "height", "status")]
#' unlink(to, recursive = TRUE)
flk_derive_rotate <- function(x, to, angle, format = NULL, quality = NULL, overwrite = FALSE) {
  to <- derive_to(if (missing(to)) NULL else to, !missing(to))
  if (!is.numeric(angle) || length(angle) != 1L || !is.finite(angle) || angle %% 90 != 0) {
    cli::cli_abort(
      "{.arg angle} must be one whole multiple of 90 degrees.",
      class = c("flick_error_angle", "flick_error")
    )
  }
  angle <- as.integer(angle %% 360)
  format <- derive_format(format)
  quality <- derive_quality(quality)
  derive_need("magick", "Turning a photo")

  make <- function(bytes, k) {
    img <- derive_upright(derive_image(bytes))
    info <- magick::image_info(img)[1, ]
    dims <- if (angle %in% c(90L, 270L)) c(info$height, info$width) else c(info$width, info$height)
    if (angle != 0L) img <- magick::image_rotate(img, angle)
    out <- derive_encode(img, if (is.null(format)) info$format else format, quality)
    list(bytes = out, verify = function(back) derive_verify(out, back, dims, format))
  }
  derive_rows(x, to, overwrite, make, ext = if (is.null(format)) NULL else derive_ext(format), carry = TRUE)
}
