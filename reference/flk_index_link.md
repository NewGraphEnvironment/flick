# Link photos to the site and view a rule names

Turns rows from
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
into crate's `photo_links` table: one row for each photo and the site
and view it shows. Where a photo was taken and what it looks at are
never guessed from its name. The caller gives a rule, and every file the
rule does not place is reported by path.

## Usage

``` r
flk_index_link(x, project, rule)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`. Where it has a `media_type` column,
  rows with none are not linked.

- project:

  A string: the dataset the photos belong to.

- rule:

  Either a regular expression (Perl syntax) matched against `path`, with
  named groups `site` and/or `view` that capture them, or a data frame
  with a `path` column and a `site` and/or `view` column naming them. A
  table is joined on `path` exactly as written, and a pattern reads
  `path` as given, so write either to the paths as
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
  lists them.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
conformed to crate's `photo_links` table: `checksum`, `project`, `form`,
`source_version`, `record_id`, `site`, `view`, one row per photo and
place, ordered by `checksum`, `site` and `view`.

Two classed warnings report what is not linked, each carrying the paths
in its `paths` field: `flick_unplaced` for files the rule gives neither
a site nor a view, and `flick_unlinkable` for rows that are not a
readable photo (no checksum, or no media type).

## Details

A link is to the photo's bytes, its `checksum`, so a file whose bytes
sit at two paths at one site is one link, and a photo placed at two
sites is two. A file that could not be read has no checksum, and an
empty file or one that is not an image or video has no `media_type`:
neither is a photo, so each is reported and not linked. (Every empty
file has the same checksum, so linking them would join every empty file
to every site.)

Linking a photo to a form record (`form`, `source_version`, `record_id`)
is matching a form's photo references to files, which flick leaves to
the package holding the photo store: those columns are `NA` here.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos, ext = "jpg")

# A folder per site: the files outside site_a and site_b are reported, not guessed.
report <- function(w) {
  message(class(w)[1], ": ", paste(basename(w$paths), collapse = ", "))
  invokeRestart("muffleWarning")
}
links <- withCallingHandlers(
  flk_index_link(x, project = "example", rule = "/(?<site>site_[ab])/"),
  flick_unplaced = report,
  flick_unlinkable = report
)
#> flick_unlinkable: empty.jpg, not_an_image.jpg
links[, c("checksum", "site", "view")]
#> # A tibble: 8 × 3
#>   checksum                                                         site   view 
#>   <chr>                                                            <chr>  <chr>
#> 1 0fd1654dd8d17b0aa635418cc98784600ded42c8aca20d385ead0381f1c94a8b site_a NA   
#> 2 2cad4bb5cf66120b55867fc36a55bbd6c68f0df5529144264724a9e211128ad8 site_b NA   
#> 3 325d5db381cb4371a116f16927264b77eb7a247715c80341312ec5a3cd5c6920 site_a NA   
#> 4 5ce1bf684dad02590cb11a8b3307c3895a91a5d3eda1e247e6d30bd75189867e site_b NA   
#> 5 9c99e4a78d8338d68b257f43c4cc2005c0609cd7c160363309848bae0c2fae6d site_a NA   
#> 6 a7fe83fe2b14d7d5875f5d15d8c0d9933e91d13f82da25f05553d6479280fb96 site_b NA   
#> 7 bc20cd604bca9bb65466d20779edde7c08c77cb82a7141d084631e5eb828f912 site_b NA   
#> 8 cebf944b98fa063d36ad4335d99d5992201ff1f6cd5455ffc22c4ea16b69766e site_b NA   

# A table that names each photo's site and view.
rule <- data.frame(
  path = x$path[basename(x$path) == "IMG_0002.JPG"],
  site = "125000",
  view = "upstream"
)
suppressWarnings(flk_index_link(x, "example", rule))
#> # A tibble: 1 × 7
#>   checksum                    project form  source_version record_id site  view 
#>   <chr>                       <chr>   <chr> <chr>              <int> <chr> <chr>
#> 1 0fd1654dd8d17b0aa635418cc9… example NA    NA                    NA 1250… upst…
```
