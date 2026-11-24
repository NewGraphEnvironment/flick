# Link photos to the site of the visit they were taken during

Assigns each photo to a site from a table of visits, by when it was
taken, and returns crate's `photo_links` rows, as
[`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)
does, so the result can be checked with
[`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md)
and placed with
[`flk_organise_rename()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_rename.md)
before or instead of anything else. Nothing is guessed: a photo outside
every visit is not given to the nearest, a photo in visits at two sites
is given to neither, and a photo whose instant is not known is not given
one. Each is reported by path.

## Usage

``` r
flk_organise_visit(x, visits, project, tz = NULL)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path`, `checksum` and `time` (`POSIXct`), and optionally
  `time_local` and `media_type`. Rows with no checksum, or where the
  column exists no media type, are not a readable photo and are not
  linked.

- visits:

  A data frame with one row per visit: `site`, and `start` and `end` as
  `POSIXct`.

- project:

  A string: the dataset the photos belong to.

- tz:

  A string, or `NULL`: the time zone (an Olson name such as
  `"America/Vancouver"`) the camera's clock was set to, used only for
  rows with no `time`.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
conformed to crate's `photo_links` table: one row per photo and the site
of the visits it falls in, `view` `NA`, ordered by `checksum` and
`site`. A photo in two visits of one site is linked to it once.

Classed warnings report what is not linked, each carrying the paths in
its `paths` field: `flick_unlinkable` for rows that are not a readable
photo, `flick_untimed` for photos with no instant (its `why` field says
why for each path), `flick_unassigned` for photos in no visit, and
`flick_ambiguous` for photos in visits at more than one site.

## Details

The function reads the rows it is given and never the disk, so its
answer is the same wherever and whenever it runs.

## Time

A visit runs from `start` to `end`, both included, and each must be an
instant (`POSIXct`), in any zone. Text and dates are refused rather than
read in the machine's zone. A visit with no start or no end is refused:
no end is supplied.

A photo's instant is its `time`, which
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
gives only where the file says its offset from UTC. Many cameras write
no offset; for those rows, `tz` names the zone the camera's clock was
set to, and `time_local` is read in it. A clock time that zone skips
(when clocks go forward) or passes twice (when they go back) gives no
single instant, so that photo is reported, not placed, unless both
readings of a time passed twice fall in the same one site. With no `tz`,
a photo with no offset is reported.

Instants are compared as instants, so visits and photos may be in
different zones. A `POSIXct` with no zone (as
`as.POSIXct("2024-06-01 09:00")` makes) is refused, since R made it in
this machine's zone.
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
reads no time from most videos (it reads no QuickTime `CreateDate`), so
those rows are reported as untimed.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos, ext = c("jpg", "png"))
x[!is.na(x$time_local), c("time", "time_local", "time_offset")]
#> # A tibble: 5 × 3
#>   time                time_local          time_offset
#>   <dttm>              <chr>               <chr>      
#> 1 2024-07-14 17:32:05 2024-07-14T10:32:05 -07:00     
#> 2 2024-07-14 17:32:05 2024-07-14T10:32:05 -07:00     
#> 3 2024-07-14 17:40:00 2024-07-14T10:40:00 -07:00     
#> 4 NA                  2023-01-02T03:04:05 NA         
#> 5 2022-12-31 23:59:59 2022-12-31T23:59:59 +00:00     

# Visits written in the zone they were recorded in. The two overlap from 10:38 to 10:42,
# so a photo taken then could be from either site.
visits <- data.frame(
  site = c("upper", "lower"),
  start = as.POSIXct(c("2024-07-14 10:30", "2024-07-14 10:38"), tz = "America/Vancouver"),
  end = as.POSIXct(c("2024-07-14 10:42", "2024-07-14 10:50"), tz = "America/Vancouver")
)
report <- function(w) {
  message(class(w)[1], ": ", paste(basename(w$paths), collapse = ", "))
  invokeRestart("muffleWarning")
}
links <- withCallingHandlers(
  flk_organise_visit(x, visits, project = "example"),
  flick_unlinkable = report,
  flick_untimed = report,
  flick_unassigned = report,
  flick_ambiguous = report
)
#> flick_unlinkable: empty.jpg, not_an_image.jpg
#> flick_untimed: no_exif.jpg, no_offset.jpg, png_named.jpg, truncated.jpg, photo.png
#> flick_unassigned: site_1(2).v2.JPG
#> flick_ambiguous: IMG_0002.JPG
links[c("checksum", "site")]
#> # A tibble: 2 × 2
#>   checksum                                                         site 
#>   <chr>                                                            <chr>
#> 1 325d5db381cb4371a116f16927264b77eb7a247715c80341312ec5a3cd5c6920 upper
#> 2 9c99e4a78d8338d68b257f43c4cc2005c0609cd7c160363309848bae0c2fae6d upper
basename(x$path[match(links$checksum, x$checksum)])
#> [1] "IMG_0001.JPG" "IMG_0001.JPG"
```
