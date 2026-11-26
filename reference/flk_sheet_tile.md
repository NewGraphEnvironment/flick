# Tile the photos of each site into one image

Writes one image for each site in `links`: a grid of panels, one per
view the caller names, in that order, each showing the photo linked to
that view. Every site is a row in the result, saying where its image
went or why there is none, so one site that cannot be tiled stops
nothing.

## Usage

``` r
flk_sheet_tile(
  x,
  links,
  views,
  to,
  ncol = 2,
  by_row = TRUE,
  panel = c(560, 420),
  blank = FALSE,
  name = "site",
  format = "jpeg",
  quality = NULL,
  background = "white",
  overwrite = FALSE
)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`: where the linked photos are. Where
  it has `media_type`, a photo whose type is missing or not an image is
  not shown.

- links:

  A data frame from
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md),
  or any with `checksum`, `site` and `view` (and optionally `project`).
  One image is made for each site, within each `project`; a link with no
  site is not tiled
  ([`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md)
  reports it). Every checksum in it must be in `x`. A photo whose bytes
  are at several paths in `x` is read from the first, by its bytes.

- views:

  Character. The views each image shows, in panel order, matched as
  written. No default.

- to:

  A string: an existing folder to write the images into. Required: there
  is no default.

- ncol:

  A whole number: the columns of the grid.

- by_row:

  Logical. Fill the grid row by row; `FALSE` fills it column by column.

- panel:

  Two whole numbers of pixels, `c(width, height)`: the box each photo is
  fitted into. The image is `ncol` panels wide.

- blank:

  Logical. Make the image of a site that lacks a view, leaving that
  view's panel as background.

- name:

  Character: the columns of `links` whose values, joined by `_`, name
  each image, from `"project"` and `"site"`.

- format:

  The image's format: `"jpeg"` (or `"jpg"`), `"png"`, `"tiff"` (or
  `"tif"`) or `"webp"`. Its extension is `jpg`, `png`, `tif` or `webp`.

- quality:

  `NULL` for the encoder's default, or a whole number from 1 to 100: the
  quality of a lossy format.

- background:

  A colour, by name or as hex: what fills the panels around each photo,
  blank panels and empty cells.

- overwrite:

  Logical. Replace another file at the target. A photo in `x` is never
  replaced.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per site in `links`, ordered by project and site:

- `project`, `site`: the site, as `links` gives it; `project` is `NA`
  where `links` has no such column.

- `path`: where the image is, or would have gone; `NA` where it has no
  name.

- `checksum`, `width`, `height`, `media_type`: the image's, as read
  back; `NA` where there is none.

- `sources`: a list column. For each view, in panel order and named by
  view, the checksum of the photo shown; `NA` for a view with no photo,
  or more than one.

- `status`: one of

  - `"written"`, or `"overwritten"` where `overwrite = TRUE` replaced
    another file;

  - `"present"`: the target already holds this image;

  - `"exists"`: something else is at the target, or the target is a
    photo in `x`;

  - `"view_repeated"`: a view is shown by more than one photo, so no
    image is made;

  - `"view_missing"`: a view has no photo and `blank = FALSE`, so no
    image is made;

  - `"no_name"`: a column `name` uses is missing for this site;

  - `"bad_name"`: a value would reach another folder or is not portable
    in a file name (`/`, `\`, `:*?"<>|`, a control character, `.` or
    `..`, or a leading or trailing space). It is refused, not changed;

  - `"name_clash"`: different sites would be given this name, so none
    is; or, where the names differ only in a way the file system ignores
    (two spellings of an accented letter, say), an earlier site's image
    was written under it, which stands;

  - `"unreadable"`: a photo is not a readable image, or magick could not
    read it;

  - `"failed"`: a photo changed since it was indexed, or the image was
    not made or not what was asked.

- `detail`: one sentence, or `NA` for an image written with nothing to
  say.

## Details

- **The views, their order and the layout are the caller's.** There is
  no default list of views. Panels fill `ncol` columns, row by row, or
  column by column with `by_row = FALSE`; a cell past the last view is
  left as background.

- **A missing or repeated view is reported, not hidden.** The views are
  checked with
  [`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md):
  a site with a view no photo shows gets no image, unless
  `blank = TRUE`, which leaves that view's panel as background and says
  so in `detail`; a site that none of the views has a photo for gets no
  image either way. A view more than one photo shows always stops the
  site's image: which photo to show is the caller's to settle. A linked
  view not in `views` is not tiled.

- **Each photo keeps its shape.** It is turned upright by its EXIF
  orientation, scaled to fit inside `panel`, larger or smaller, and
  centred on a `background` panel, so a portrait stays a portrait beside
  a landscape.

- **The image holds no metadata** from the photos: it shows several
  moments and places, so it is written without the first photo's time,
  position or camera. Its row's `sources` names the photos it was made
  from, by checksum.

- **What stops a site is checked in order:** its views first, before any
  photo is read; then its name; then whether another site would be given
  that name. A site stopped by its views takes no name, so it clashes
  with none.

- **Nothing is overwritten unless asked**, and an image never replaces a
  photo in `x`. An image the same as one already at its target is
  `present`: a second run writes nothing. Each image is read back with
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
  and checked before it is placed, and a photo that changed since it was
  indexed is not shown.

Tiling decodes and encodes the photos, through the magick package, which
must be installed.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos)

# Four photos of one site, each linked to a view.
rule <- data.frame(
  path = file.path(photos, c(
    "site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "site_b/no_offset.jpg", "site_c/photo.png"
  )),
  site = "site_a",
  view = c("upstream", "downstream", "inlet", "outlet")
)
# The rule places four of the fixtures' files; the link warns about the rest.
links <- suppressWarnings(flk_index_link(x, "example", rule))

to <- file.path(tempdir(), "flick-sheets")
dir.create(to, showWarnings = FALSE)
views <- c("upstream", "downstream", "inlet", "outlet")
y <- flk_sheet_tile(x, links, views, to, panel = c(40, 30))
y[c("site", "width", "height", "status")]
#> # A tibble: 1 × 4
#>   site   width height status 
#>   <chr>  <int>  <int> <chr>  
#> 1 site_a    80     60 written

# The image names the photos it shows, panel by panel.
y$sources[[1]]
#>                                                           upstream 
#> "325d5db381cb4371a116f16927264b77eb7a247715c80341312ec5a3cd5c6920" 
#>                                                         downstream 
#> "0fd1654dd8d17b0aa635418cc98784600ded42c8aca20d385ead0381f1c94a8b" 
#>                                                              inlet 
#> "5ce1bf684dad02590cb11a8b3307c3895a91a5d3eda1e247e6d30bd75189867e" 
#>                                                             outlet 
#> "48fb4964ffb43fc7feb1c94373b56507d325156ca30dbb5ae0c27cd4f5ea96f7" 

# A view no photo shows is reported, and no image is made unless a blank panel is asked for.
y <- flk_sheet_tile(x, links, c(views, "road"), to, panel = c(40, 30))
y[c("site", "status", "detail")]
#> # A tibble: 1 × 3
#>   site   status       detail                  
#>   <chr>  <chr>        <chr>                   
#> 1 site_a view_missing no photo shows view road
unlink(to, recursive = TRUE)
```
