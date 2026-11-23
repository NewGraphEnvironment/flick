# Report the files that were not fully read

Turns the rows of
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
into one problem row for each listed file whose bytes or metadata were
not read: a file that could not be opened, an empty file, a file that is
not an image or video, and a photo whose metadata is missing or could
not be read. Every such file is a row, so a file is never left out of a
report because it failed.

## Usage

``` r
flk_check_read(x)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`. Its `size`, `media_type` and
  `problem` columns are used where it has them.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per row of `x` not fully read, in the shape every
`flk_check_*()` function returns, so their results bind with
[`rbind()`](https://rdrr.io/r/base/cbind.html):

- `check`: `"read"`.

- `problem`: `"unreadable"` (no checksum: the bytes could not be read),
  `"empty"` (no bytes), `"not_a_photo"` (no media type: not a recognised
  image or video), or `"metadata"` (a photo whose `problem` says what
  was not read).

- `project`, `site`, `view`, `key`: `NA` for this check.

- `paths`: a list column, the file's path.

- `detail`: the `problem` text from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or a sentence where `x` has none.

A row of `x` is reported once, under the first of those codes that
applies, so one file listed under two paths (a link, or a folder listed
twice) is two rows. Rows are ordered by `problem`, then path. Nothing is
printed, moved or deleted.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos)
y <- flk_check_read(x)
y$file <- basename(unlist(y$paths))
y[c("problem", "file", "detail")]
#> # A tibble: 7 × 3
#>   problem     file             detail                                           
#>   <chr>       <chr>            <chr>                                            
#> 1 empty       empty.jpg        the file is empty                                
#> 2 metadata    no_exif.jpg      no EXIF block                                    
#> 3 metadata    png_named.jpg    metadata not read: image/png is read through Exi…
#> 4 metadata    truncated.jpg    the file ends before its image frame; it may be …
#> 5 metadata    photo.heic       metadata not read: image/heic is read through Ex…
#> 6 metadata    photo.png        metadata not read: image/png is read through Exi…
#> 7 not_a_photo not_an_image.jpg not a recognised image or video                  
```
