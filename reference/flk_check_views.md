# Report the views each site is missing or has more than once

For each site, compares the views its photos are linked to with the
views the caller names, and reports a site with no photos, a view with
no photo, and a view shown by more than one photo. Which views a site
should have is always the caller's: there is no default list. A site is
reported by its id as written, so `"07a"` and `"007"` stay themselves.

## Usage

``` r
flk_check_views(x, links, views, sites = NULL)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`: where the linked photos are.

- links:

  A data frame from
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md),
  or any with `checksum`, `site` and `view` (and optionally `project`).
  Every checksum in it must be in `x`.

- views:

  Character. The views every site should have, matched as written, case
  included. No default.

- sites:

  Character, or `NULL`. Sites that should have photos, so a site with
  none is reported. Only for links from one project, or none.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per problem, in the shape every `flk_check_*()` function
returns, so their results bind with
[`rbind()`](https://rdrr.io/r/base/cbind.html):

- `check`: `"views"`.

- `problem`: one of

  - `"site_empty"`: a site in `sites` with no linked photo (one row, not
    one per view);

  - `"view_missing"`: a site with photos and none of this view;

  - `"view_repeated"`: more than one photo (different bytes) at one site
    and view;

  - `"view_unnamed"`: a linked view not in `views`, a misspelling say;

  - `"no_site"`: photos linked to a view and no site;

  - `"no_view"`: photos linked to a site and no view.

- `project`, `site`, `view`: where the problem is. `project` is `NA` for
  a `site_empty` row when `links` is empty.

- `key`: `NA` for this check.

- `paths`: a list column. The paths of every file in `x` holding the
  photos concerned, a copy of the same bytes somewhere else included,
  since links name bytes, not paths. Empty for `site_empty` and
  `view_missing`.

- `detail`: one sentence.

## Details

The sites checked are those named in `sites` and every site in `links`.
Links are checked within each `project`.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos, ext = "jpg")

# A table names each photo's site and view; here two photos show one view at site_a.
rule <- data.frame(
  path = file.path(photos, c("site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG")),
  site = "site_a",
  view = "upstream"
)
links <- suppressWarnings(flk_index_link(x, "example", rule))

y <- flk_check_views(x, links, views = c("upstream", "downstream"), sites = c("site_a", "007"))
y[c("problem", "site", "view", "detail")]
#> # A tibble: 3 × 4
#>   problem       site   view       detail                               
#>   <chr>         <chr>  <chr>      <chr>                                
#> 1 site_empty    007    NA         no photo is linked to this site      
#> 2 view_missing  site_a downstream no photo shows view downstream       
#> 3 view_repeated site_a upstream   2 different photos show view upstream
```
