# flick <img src="man/figures/logo.png" align="right" height="139" alt="flick hex sticker" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/NewGraphEnvironment/flick/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/NewGraphEnvironment/flick/actions/workflows/R-CMD-check.yaml)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

> Photos and their metadata, offline: organise, clean, check

Photos arrive from camera traps, phones and online camera-trap databases, each with its own
metadata in its own shape. flick reads a folder of them into one row per file, identifies each
by the SHA-256 of its bytes rather than its name, and says when, where and with what camera it
was taken. A resized copy that kept its original's name is still told apart, and a file that
cannot be read is a row that says why, not a gap.

## Installation

```r
pak::pak("NewGraphEnvironment/flick")
```

The repository is private until flick is proven reliable, abstract and robust, so installing
needs a GitHub token with access to it (`GITHUB_PAT`). flick is under active development, and
its functions change between releases (see [NEWS](https://github.com/NewGraphEnvironment/flick/blob/main/NEWS.md)). Pin a release for reproducible work:
`pak::pak("NewGraphEnvironment/flick@vX.Y.Z")`.

## Example

```r
library(flick)
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos)
x$path <- sub(paste0(photos, "/"), "", x$path, fixed = TRUE)
x[c("path", "time_local", "time_offset", "time", "width", "height")]
#> # A tibble: 12 × 6
#>    path                        time_local          time_offset time                width height
#>    <chr>                       <chr>               <chr>       <dttm>              <int>  <int>
#>  1 resized/site_a/IMG_0001.JPG 2024-07-14T10:32:05 -07:00      2024-07-14 17:32:05    16     12
#>  2 site_a/IMG_0001.JPG         2024-07-14T10:32:05 -07:00      2024-07-14 17:32:05    32     24
#>  3 site_a/IMG_0002.JPG         2024-07-14T10:40:00 -07:00      2024-07-14 17:40:00    24     18
#>  4 site_b/empty.jpg            <NA>                <NA>        NA                     NA     NA
#>  5 site_b/no_exif.jpg          <NA>                <NA>        NA                     20     10
#>  6 site_b/no_offset.jpg        2023-01-02T03:04:05 <NA>        NA                     24     32
#>  7 site_b/not_an_image.jpg     <NA>                <NA>        NA                     NA     NA
#>  8 site_b/png_named.jpg        <NA>                <NA>        NA                     12      8
#>  9 site_b/site_1(2).v2.JPG     2022-12-31T23:59:59 +00:00      2022-12-31 23:59:59    16     16
#> 10 site_b/truncated.jpg        <NA>                <NA>        NA                     NA     NA
#> 11 site_c/photo.heic           2025-03-04T05:06:07 -08:00      2025-03-04 13:06:07    64     48
#> 12 site_c/photo.png            2021-06-07T08:09:10 +05:30      2021-06-07 02:39:10    30     20
```

The two `IMG_0001.JPG` share a name and a time; their checksums and sizes differ. `time` is
the instant in UTC, so it is empty where the camera wrote no offset (`no_offset.jpg`) rather
than guessed. JPEG is read by flick itself; the HEIC and PNG rows are read through
[ExifTool](https://exiftool.org/) when it and the exiftoolr package are installed. The rows
are crate's `photo_files` table, and `flk_index_link()` turns them into `photo_links` rows
from a rule that names each photo's site and view.

The `check` functions read those rows and say what is wrong, one row per problem, with the
files it concerns. Duplicates are checked from the paths as read, since whether two paths
reach one file is asked of the file system:

```r
x <- flk_index_read(photos)
problems <- rbind(flk_check_read(x), flk_check_duplicates(x))
short <- function(p) paste(sub(paste0(photos, "/"), "", p, fixed = TRUE), collapse = ", ")
problems$files <- vapply(problems$paths, short, character(1))
problems[c("problem", "files", "detail")]
#> # A tibble: 6 × 3
#>   problem     files                                            detail
#>   <chr>       <chr>                                            <chr>
#> 1 empty       site_b/empty.jpg                                 the file is empty
#> 2 metadata    site_b/no_exif.jpg                               no EXIF block
#> 3 metadata    site_b/png_named.jpg                             no EXIF metadata
#> 4 metadata    site_b/truncated.jpg                             the file ends before its image frame…
#> 5 not_a_photo site_b/not_an_image.jpg                          not a recognised image or video
#> 6 same_name   resized/site_a/IMG_0001.JPG, site_a/IMG_0001.JPG 2 files are named img_0001.jpg, with…
```

Duplicates are judged by their bytes, so two different photos taken in the same second are
not duplicates, and a resized copy that kept its original's name is reported as a name two
files share. `flk_check_views()` reports, for each site, the views the caller names that are
missing or shown by more than one photo. Nothing is deleted or moved: what to do about each
row is the caller's decision.

## Citation

```r
citation("flick")
```

The same entry is in [CITATION.cff](https://github.com/NewGraphEnvironment/flick/blob/main/CITATION.cff), which GitHub renders as "Cite this repository".

## License

MIT © New Graph Environment Ltd. See [LICENSE.md](https://github.com/NewGraphEnvironment/flick/blob/main/LICENSE.md).
