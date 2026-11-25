# Write a copy of each photo with its metadata, or only its location, removed

Writes a copy of each photo into the folder `to`, under the photo's own
name, with all its metadata removed, or only where it was taken. The
photo itself is never changed. Every photo is a row in the result.

## Usage

``` r
flk_derive_strip(x, to, what = c("all", "location"), overwrite = FALSE)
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

- what:

  One of `"all"` or `"location"`: what to remove.

- overwrite:

  Logical. Replace another file at the target. A photo in `x` is never
  replaced.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per row of `x`, as
[`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md)
returns, with one more `status`: `"unchanged"`, the photo holds nothing
to remove, so no copy is written.

## Details

- **`what = "all"` removes everything but how to show the pixels:** when
  and where the photo was taken, the camera, captions, thumbnails, every
  EXIF, XMP, IPTC and PNG text tag. The orientation and the colour
  profile stay, since they say how the pixels are shown, not anything
  about the photo: without its orientation a portrait shows on its side.

- **`what = "location"` removes only where it was taken**: every tag
  ExifTool counts as a location, in any group – coordinates and altitude
  (EXIF's GPS, XMP's, the IPTC location fields', Darwin Core's, a
  drone's, GeoTIFF's tie points), place names (city, country,
  sublocation), a mobile cell's identity, a drone's or camera's pose –
  and keeps the rest: when it was taken, the camera, captions. A
  location held in a camera's maker notes, which ExifTool does not
  write, is reported, not removed: the row is `failed` and names it.

- **A TIFF's own tags cannot be removed:** ExifTool will not delete a
  TIFF's first IFD, which holds its camera, artist and copyright, so
  `what = "all"` on a TIFF is `failed`, with nothing written;
  `what = "location"` works on a TIFF.

- **The pixels are not touched.** Only the metadata is rewritten,
  through ExifTool, so a JPEG loses no quality.

- **Each copy is checked by reading it back with ExifTool**, for every
  group the removed tags can be held in, before it is placed. A copy
  that still holds what was to be removed is `failed`, and nothing is
  written.

- **A copy that would be the photo's own bytes is not written:** a photo
  with no location, say, is `unchanged`.

- **The copy keeps the photo's name**, nothing is overwritten unless
  asked, and a photo in `x` is never replaced, as in
  [`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md).

ExifTool edits only a copy flick stages in the session's temporary
folder, under a name it chose, so no path a caller gave is passed to it.
It and the exiftoolr package must be installed.

## Examples

``` r
if (FALSE) { # flick:::exiftool_available()
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(file.path(photos, "site_a"))
data.frame(file = basename(x$path), x[c("time_local", "gps_lat", "camera")])

to <- file.path(tempdir(), "flick-stripped")
dir.create(to, showWarnings = FALSE)
y <- flk_derive_strip(x, to, what = "location")
# IMG_0002.JPG holds no location, so no copy of it is written.
data.frame(file = basename(y$from), y[c("time_local", "gps_lat", "camera", "status")])
unlink(to, recursive = TRUE)
}
```
