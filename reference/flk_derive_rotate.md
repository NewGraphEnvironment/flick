# Write a turned copy of each photo

Writes a copy of each photo turned clockwise by a multiple of 90 degrees
into the folder `to`, under the photo's own name. The photo is the one
its row's path names, never one found by a piece of its name, and every
photo is a row in the result.

## Usage

``` r
flk_derive_rotate(
  x,
  to,
  angle,
  format = NULL,
  quality = NULL,
  overwrite = FALSE
)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`. A row with no checksum, or, where
  the column exists, no media type or one that is not an image, is not
  copied.

- to:

  A string: an existing folder to write the copies into. Required: there
  is no default.

- angle:

  A whole multiple of 90: degrees to turn each photo clockwise.

- format:

  `NULL` to keep each photo's own format, or one of `"jpeg"` (or
  `"jpg"`), `"png"`, `"tiff"` (or `"tif"`) and `"webp"`. A converted
  copy's extension is `jpg`, `png`, `tif` or `webp`.

- quality:

  `NULL` for the encoder's default, or a whole number from 1 to 100: the
  quality of a lossy format.

- overwrite:

  Logical. Replace another file at the target. A photo in `x` is never
  replaced.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per row of `x`, as
[`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md)
returns.

## Details

- **The turn is from the photo as it is viewed.** A photo whose EXIF
  orientation says to turn it is turned that way first, then by `angle`,
  and the copy's orientation set to 1, so the copy is upright in its
  pixels, in any format.

- **Only multiples of 90 degrees.** Another angle would grow the canvas
  and fill its corners with pixels the photo does not have. A negative
  angle turns anticlockwise: `-90` is `270`.

- **Turning re-encodes the image**, through the magick package, which
  must be installed: a JPEG loses a little quality each time. The copy
  keeps the photo's metadata, carried with ExifTool where a conversion
  drops it, as
  [`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md)
  does.

- **The copy keeps the photo's name**, nothing is overwritten unless
  asked, a photo in `x` is never replaced, and each copy is read back
  and checked before it is placed, as in
  [`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md).

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(file.path(photos, "site_a", "IMG_0002.JPG"))
x[c("width", "height")]
#> # A tibble: 1 × 2
#>   width height
#>   <int>  <int>
#> 1    24     18

to <- file.path(tempdir(), "flick-rotated")
dir.create(to, showWarnings = FALSE)
y <- flk_derive_rotate(x, to, angle = 90)
y[c("width", "height", "status")]
#> # A tibble: 1 × 3
#>   width height status
#>   <int>  <int> <chr> 
#> 1    18     24 copied
unlink(to, recursive = TRUE)
```
