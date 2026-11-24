# Copy photos to folders and names built from columns

Copies each photo to a folder and a name the caller builds from columns:
the site, the view, the date, anything the rows carry, and `stem`, the
file's own name without its extension. Every file is a row in the
result, saying where it went or why it did not go: nothing fails
silently, and nothing is guessed.

## Usage

``` r
flk_organise_rename(
  x,
  to,
  folder = "site",
  name = c("stem", "view"),
  links = NULL,
  sep = "_",
  ext_case = c("asis", "lower", "upper"),
  overwrite = FALSE
)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`, and the columns `folder` and `name`
  use unless `links` brings them. Rows with no checksum, or where the
  column exists no media type, are not a readable photo and are not
  copied.

- to:

  A string: an existing folder to copy into.

- folder:

  Character, or `NULL`. Columns whose values are the folders under `to`,
  one level each, in order. `NULL` copies into `to` itself.

- name:

  Character. Columns whose values, joined by `sep`, make the file's
  name, before its extension. `"stem"` is the file's own name without
  its extension.

- links:

  A data frame from
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)
  or
  [`flk_organise_visit()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_visit.md),
  or any with `checksum`, or `NULL`. When given, each link is a file to
  place, joined to `x` on `checksum`, and its columns can be named in
  `folder` and `name`. Bytes found at two paths are copied from the
  first by bytes. A checksum not in `x`, and a column in both, are
  refused.

- sep:

  A string joining the parts of a name.

- ext_case:

  One of `"asis"`, `"lower"` or `"upper"`: the case of the extension.
  Only ASCII letters change.

- overwrite:

  Logical. Replace another file at the target.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per file asked for (the rows of `x`, or of `links`), in
their order:

- `from`: the path copied from.

- `checksum`: its SHA-256.

- `to`: the path it was given, or `NA` where no name could be built.

- `status`: one of

  - `"copied"`, or `"overwritten"` where `overwrite = TRUE` replaced
    another file;

  - `"present"`: the target already holds these bytes;

  - `"exists"`: something else is at the target, or where a folder would
    go;

  - `"name_clash"`: different photos would be given this name, so none
    is;

  - `"same_bytes"`: these bytes, at another path, were placed by an
    earlier row;

  - `"no_name"`: a column used for the name or folder is missing;

  - `"bad_name"`: a value would reach another folder or is not portable
    in a file name (`/`, `\`, `:*?"<>|`, a control character, `.` or
    `..`, or a leading or trailing space). It is refused, not changed;

  - `"unreadable"`: the row is not a readable photo;

  - `"failed"`: the copy was not made, or did not match the checksum.

- `detail`: one sentence, or `NA` for a copy.

## Details

- **The extension is the file's own**, as its name has it: a png stays
  `.png`. `ext_case` changes its case and nothing else; a file whose
  bytes are not what its extension says is left so, since renaming does
  not convert.

- **Nothing is overwritten unless asked.** A target that already holds
  the same bytes is `present`, so a second run copies nothing. Another
  file there is `exists`, and is replaced only with `overwrite = TRUE`,
  and never when it is one of the photos in `x`, so reorganising photos
  in place cannot destroy one. A folder, a symbolic link or anything
  else at the target, or where a folder would go, is never written to or
  through.

- **Two photos never share a name.** Different photos given one name are
  all refused, as are names that differ only in case, which many file
  systems take as one; a name the file system takes to be one already
  placed in this run (by Unicode normalisation, say) is refused when it
  is reached, or is `same_bytes` when its bytes are the same. Bytes
  found at two paths and given one name are copied once: each path is
  tried in turn until one is placed.

- **Each copy is checked.** A file is copied to a temporary name beside
  its target, its SHA-256 compared with the row's checksum, and only
  then renamed into place, so a failed or changed copy leaves nothing
  behind. A source that changed since it was indexed fails.

- **Folders are made only for files copied into them.** A folder this
  call made is removed again if it is left empty. That, and its own
  temporary file, are the only things it ever removes: it copies, and
  never moves or deletes a photo.

Unlike the `check` family, this reads the disk: it copies the files
`path` names and checks each copy against the checksum in its row.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos, ext = c("jpg", "png"))

# A table names each photo's site and view. The original IMG_0001.JPG and its resized
# copy are both named for one view, so neither is given the name.
rule <- data.frame(
  path = file.path(photos, c(
    "site_a/IMG_0001.JPG", "resized/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "site_c/photo.png"
  )),
  site = "125000",
  view = c("upstream", "upstream", "downstream", "outlet")
)
links <- suppressWarnings(flk_index_link(x, "example", rule))

to <- file.path(tempdir(), "flick-organised")
dir.create(to, showWarnings = FALSE)
y <- flk_organise_rename(x, to, links = links, name = c("site", "view"))
y$from <- basename(y$from)
y$to <- sub(paste0(to, "/"), "", y$to, fixed = TRUE)
y[c("from", "to", "status")]
#> # A tibble: 4 × 3
#>   from         to                           status    
#>   <chr>        <chr>                        <chr>     
#> 1 IMG_0002.JPG 125000/125000_downstream.JPG copied    
#> 2 IMG_0001.JPG 125000/125000_upstream.JPG   name_clash
#> 3 photo.png    125000/125000_outlet.png     copied    
#> 4 IMG_0001.JPG 125000/125000_upstream.JPG   name_clash

# A second run copies nothing.
flk_organise_rename(x, to, links = links, name = c("site", "view"))$status
#> [1] "present"    "name_clash" "present"    "name_clash"
unlink(to, recursive = TRUE)
```
