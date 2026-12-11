# flick

> Photos and their metadata, offline: organise, clean, check

Photos arrive from camera traps, phones and online camera-trap
databases, each with its own metadata in its own shape. flick reads a
folder of them into one row per file, identifies each by the SHA-256 of
its bytes rather than its name, and says when, where and with what
camera it was taken. A resized copy that kept its original’s name is
still told apart, and a file that cannot be read is a row that says why,
not a gap.

## Installation

``` r

pak::pak("NewGraphEnvironment/flick")
```

Reading HEIC, PNG and other formats needs
[ExifTool](https://exiftool.org/) and the exiftoolr package; JPEG needs
neither. flick is under active development, and its functions change
between releases (see
[NEWS](https://github.com/NewGraphEnvironment/flick/blob/main/NEWS.md)).
Pin a release for reproducible work:
`pak::pak("NewGraphEnvironment/flick@vX.Y.Z")`.

## Example

``` r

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

The two `IMG_0001.JPG` share a name and a time; their checksums and
sizes differ. `time` is the instant in UTC, so it is empty where the
camera wrote no offset (`no_offset.jpg`) rather than guessed. JPEG is
read by flick itself; the HEIC and PNG rows are read through
[ExifTool](https://exiftool.org/) when it and the exiftoolr package are
installed. The rows are crate’s `photo_files` table, and
[`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)
turns them into `photo_links` rows from a rule that names each photo’s
site and view.

The `check` functions read those rows and say what is wrong, one row per
problem, with the files it concerns:

``` r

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
#> 6 same_name   resized/site_a/IMG_0001.JPG, site_a/IMG_0001.JPG 2 paths are named img_0001.jpg, with…
```

Duplicates are judged by their bytes, so two different photos taken in
the same second are not duplicates, and a resized copy that kept its
original’s name is reported as a name two paths share.
[`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md)
reports, for each site, the views the caller names that are missing or
shown by more than one photo. Nothing is deleted or moved: what to do
about each row is the caller’s decision.

The `organise` functions put photos where they belong.
[`flk_organise_visit()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_visit.md)
links each photo to the site of the visit it was taken during, from a
table of visits, and reports any photo taken in no visit, in visits at
two sites, or with no known time.
[`flk_organise_rename()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_rename.md)
copies photos to folders and names built from columns (the site, the
view, the file’s own name), keeping each file’s extension. It overwrites
nothing unless asked, never gives two photos one name, checks every copy
against its checksum, and returns a row per file saying where it went or
why it did not.

The `derive` functions write a changed copy of each photo into a folder
the caller names:
[`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md)
a smaller or converted copy that keeps the photo’s shape,
[`flk_derive_rotate()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_rotate.md)
a turned one, and
[`flk_derive_strip()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_strip.md)
one with its metadata, or only its location, removed. Each copy’s row
carries the checksum of the photo it was made from, so a copy is told
from its original without reading names.

The `sheet` function,
[`flk_sheet_tile()`](https://newgraphenvironment.github.io/flick/reference/flk_sheet_tile.md),
makes one image of each site from its photos, in the views, order and
columns the caller gives, each photo keeping its shape. A site missing a
view, or showing one twice, is reported and gets no image; a blank panel
can be asked for in place of a missing view.

## Learn more

The [function
reference](https://www.newgraphenvironment.com/flick/reference/) groups
the functions by what happens to a set of photos: the `index` functions
read files on disk into rows, the `check` functions report what is wrong
with those rows, the `organise` functions sort photos into visits and
copy them into folders, the `derive` functions write resized, turned and
metadata-free copies, and the `sheet` function tiles a site’s photos
into one image.

## Ecosystem

| Package | Role |
|----|----|
| [link](https://www.newgraphenvironment.com/link/) | Build, compare and test fish habitat and access models, every fish habitat definition editable |
| [fresh](https://www.newgraphenvironment.com/fresh/) | Splits streams at barriers, classifies habitat by species, traces what’s upstream |
| [wet](https://www.newgraphenvironment.com/wet/) | Typical flow in nearly every stream, tested against gauges; station flow and temperature |
| [flooded](https://www.newgraphenvironment.com/flooded/) | Maps floodplains from terrain: the valley floor a river can spread across |
| [drift](https://www.newgraphenvironment.com/drift/) | Maps what changed in land cover, where and when, in a floodplain or any area, from free satellite maps or your own |
| [fly](https://www.newgraphenvironment.com/fly/) | Puts BC’s historic airphotos back on the map from free thumbnails |
| [cd](https://www.newgraphenvironment.com/cd/) | How far any BC watershed’s climate has shifted from your chosen baseline |
| [knowledge](https://www.newgraphenvironment.com/knowledge/) | Starts from each species’ life history and tunes its fish habitat definitions from where sampling did and did not catch it |
| [floodplains](https://www.newgraphenvironment.com/floodplains/) | Maps BC’s floodplains and how the land in them changed, one watershed group at a time |
| [crate](https://www.newgraphenvironment.com/crate/) | Canonical schemas for data that changes shape, and provenance receipts for outputs |
| [peek](https://www.newgraphenvironment.com/peek/) | Turns detection records from any survey into what was there and how often it was missed |
| [stac_floodplains_bc](https://www.newgraphenvironment.com/stac_floodplains_bc/) | Floodplains and land-cover change, a screen for where to look; by watershed group |

## Data and methods it builds on

- [crate](https://www.newgraphenvironment.com/crate/) defines the
  `photo_files` and `photo_links` tables that flick’s rows are checked
  against.
- [ExifTool](https://exiftool.org/), by Phil Harvey, reads the metadata
  of formats other than JPEG, through the
  [exiftoolr](https://github.com/JoshOBrien/exiftoolr) package. flick
  reads JPEG itself, and its reader is checked against files ExifTool
  wrote.
- Each file is identified by the SHA-256 of its bytes, computed with the
  [digest](https://github.com/eddelbuettel/digest) package.

## Citation

``` r

citation("flick")
```

The same entry is in
[CITATION.cff](https://github.com/NewGraphEnvironment/flick/blob/main/CITATION.cff),
which GitHub renders as “Cite this repository”.

## License

MIT © New Graph Environment Ltd. See
[LICENSE.md](https://github.com/NewGraphEnvironment/flick/blob/main/LICENSE.md).
