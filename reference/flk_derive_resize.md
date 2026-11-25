# Write a resized copy of each photo, in its own format or another

Writes a smaller copy of each photo into the folder `to`, under the
photo's own name, keeping its shape: a portrait stays a portrait. Every
photo is a row in the result, saying where its copy went or why there is
none, so one photo that cannot be read stops nothing.

## Usage

``` r
flk_derive_resize(
  x,
  to,
  size,
  keep_shape = TRUE,
  enlarge = FALSE,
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

- size:

  One or two whole numbers of pixels: the longest side, or a box
  `c(width, height)`. Required: the size to keep is the caller's, not
  flick's.

- keep_shape:

  Logical. `FALSE` stretches each copy to exactly the box `size` gives,
  which must then be two numbers.

- enlarge:

  Logical. Enlarge a photo smaller than `size`. Ignored when
  `keep_shape = FALSE`.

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
with one row per row of `x`, in its order: crate's `photo_files` row of
each copy, as read back from the copy (see
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
for the columns), and three more:

- `path`: where the copy is, or would have gone; `NA` for a photo not
  copied at all.

- `checksum` and the other `photo_files` columns: the copy's, or `NA`
  where there is none.

- `derived_from`: the checksum of the photo the copy was made from.

- `from`: the path of that photo.

- `status`: one of

  - `"copied"`, or `"overwritten"` where `overwrite = TRUE` replaced
    another file;

  - `"present"`: the target already holds this copy;

  - `"exists"`: something else is at the target, or the target is a
    photo in `x`;

  - `"name_clash"`: different photos would be given this name, so none
    is;

  - `"same_bytes"`: this photo's bytes, at another path, were copied by
    an earlier row;

  - `"unreadable"`: the row is not a readable image, or magick could not
    read it;

  - `"failed"`: the photo changed since it was indexed, or the copy was
    not made or not what was asked.

- `detail`: one sentence, or `NA` for a copy.

## Details

- **The photo is turned upright first.** A camera often stores a
  portrait photo on its side and records, in its EXIF orientation, how
  to turn it. The copy is turned as the orientation says and its
  orientation set to 1, so it is upright in its pixels, in any format.

- **`size` is the longest side, or a box.** One number is the longest
  side of the copy; two are a box, width then height, that the copy fits
  inside. Either way the shape is kept, unless `keep_shape = FALSE`
  stretches the copy to exactly the box. A photo already smaller is
  copied at its own size unless `enlarge = TRUE`.

- **The copy keeps the photo's metadata** (when and where it was taken,
  the camera), so it indexes as the same moment. magick keeps it in some
  conversions and drops it in others (a HEIC made a JPEG keeps none), so
  where the copy read back lacks what the photo's row has, it is copied
  in with ExifTool, every tag but the orientation. Without ExifTool the
  copy is made anyway and its `detail` says what it does not carry, or,
  for a format flick reads only through ExifTool, what could not be
  checked.
  [`flk_derive_strip()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_strip.md)
  removes it.

- **The copy keeps the photo's name** in `to`, its extension changed
  only when `format` converts it. Its row's `derived_from`, the checksum
  of the photo it was made from, is what tells it from its original;
  [`flk_organise_rename()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_rename.md)
  gives it another name.

- **Nothing is overwritten unless asked**, and a copy never replaces a
  photo in `x`, so `to` can be the photos' own folder only when a
  conversion changes the name. A copy the same as one already at its
  target is `present`: a second run writes nothing.

- **Each copy is checked before it is placed:** read back with
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  its checksum and size compared with what was made, then copied beside
  its target under a temporary name and renamed into place. A copy that
  fails leaves nothing behind. A photo that changed since it was indexed
  is not copied.

Resizing decodes and encodes the image, through the magick package,
which must be installed.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(file.path(photos, "site_a"))

# IMG_0001.JPG is stored 32 x 24 on its side; viewed, it is a portrait.
data.frame(file = basename(x$path), x[c("width", "height", "orientation")])
#>           file width height orientation
#> 1 IMG_0001.JPG    32     24           6
#> 2 IMG_0002.JPG    24     18          NA

to <- file.path(tempdir(), "flick-resized")
dir.create(to, showWarnings = FALSE)
y <- flk_derive_resize(x, to, size = 16)
data.frame(file = basename(y$path), y[c("width", "height", "orientation", "status")])
#>           file width height orientation status
#> 1 IMG_0001.JPG    12     16           1 copied
#> 2 IMG_0002.JPG    16     12          NA copied

# Each copy names the photo it came from by its checksum.
identical(y$derived_from, x$checksum)
#> [1] TRUE

# A second run writes nothing.
flk_derive_resize(x, to, size = 16)$status
#> [1] "present" "present"
unlink(to, recursive = TRUE)
```
