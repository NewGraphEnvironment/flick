# Report paths with the same bytes, and paths with the same name

Two files are duplicates when their bytes are the same, which their
SHA-256 checksums say, whatever their names, folders or the times their
metadata gives. Two photos taken in the same second by the same camera
are different photos when their bytes differ, so a burst keeps every
frame.

## Usage

``` r
flk_check_duplicates(x, ignore_case = TRUE)
```

## Arguments

- x:

  A data frame from
  [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  or any with `path` and `checksum`. A row with no checksum, or (where
  `x` has `size`) an empty file, is left out, since every empty file has
  the same checksum;
  [`flk_check_read()`](https://newgraphenvironment.github.io/flick/reference/flk_check_read.md)
  reports both. Every other row is compared, a file that is not a photo
  included. Where `x` has `symlink`, a row with one is a link, not a
  copy.

- ignore_case:

  Logical. Compare names ignoring case, so `IMG_0001.JPG` and
  `img_0001.jpg` are one name. Case is folded the same in every locale;
  a name whose bytes are not valid UTF-8 has only its ASCII letters
  folded.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
with one row per group of paths, in the shape every `flk_check_*()`
function returns, so their results bind with
[`rbind()`](https://rdrr.io/r/base/cbind.html):

- `check`: `"duplicates"`.

- `problem`: `"same_bytes"`, two or more paths that are not links with
  one checksum; `"same_path"`, one path written two or more ways; or
  `"same_name"`, two or more paths with one file name and more than one
  checksum.

- `key`: the checksum (`same_bytes`, `same_path`), or the name
  (`same_name`; lower case when `ignore_case`).

- `paths`: a list column, every path in the group, as written in `x`. A
  path written two ways is in its `same_path` row and, under each
  spelling, in any other row it belongs to.

- `project`, `site`, `view`: `NA` for this check.

- `detail`: one sentence saying what the paths share. Its counts are of
  paths, one path written two ways counted once.

A group of paths with one name and one checksum is never a `same_name`
row; it is a `same_bytes` row when two of its paths are files, not
links. A `same_name` group lists every path with that name, so two of
them may share bytes and also be a `same_bytes` row. Rows are ordered by
`problem`, then `key`.

## Details

Files that share a name and differ in bytes are reported separately: an
original and a resized copy that kept its name, say. Nothing is wrong
with either file, but anything that finds a photo by its name cannot
tell them apart.

The check reads only the rows, never the disk, so it gives the same
answer wherever and whenever it runs. It counts paths. One path written
two ways, such as a folder listed both as `photos/site_a` and
`photos/site_a/.`, is joined from its text and reported as `same_path`,
not as a copy: only `.` segments and repeated `/` are removed. What the
text cannot show is not joined: a path through `..` (which leads
elsewhere when the folder before it is a link), the same file written
once as a relative and once as an absolute path, and a file reached
through a folder that is itself a link (one given to
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
as a link, say) are each a second path with the same bytes. Before
deleting a path as a duplicate, check it is not the one kept under
another name.

A symbolic link to a file, whose row
[`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
marks with the link's `symlink`, holds no bytes of its own, so it is not
a copy: it is left out of `same_bytes`, and a link and its target alone
give no row. It is still a path, so it can be written two ways
(`same_path`) and share a name (`same_name`). A link may lead to one of
a `same_bytes` row's paths, and deleting that path leaves the link
leading to nothing, so the row's `detail` counts the links with its
bytes; their rows' `symlink` say where each leads. Rows from elsewhere
with no `symlink` column are all read as files.

Nothing is deleted or moved: what to do with a duplicate is the caller's
decision.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos)

# The original IMG_0001.JPG and its resized copy share a name, not their bytes.
y <- flk_check_duplicates(x)
y[c("problem", "key", "detail")]
#> # A tibble: 1 × 3
#>   problem   key          detail                                                 
#>   <chr>     <chr>        <chr>                                                  
#> 1 same_name img_0001.jpg 2 paths are named img_0001.jpg, with 2 different check…
sub(paste0(photos, "/"), "", y$paths[[1]], fixed = TRUE)
#> [1] "resized/site_a/IMG_0001.JPG" "site_a/IMG_0001.JPG"        

# A copy under another name has the same bytes.
dir <- file.path(tempdir(), "flick-example")
dir.create(dir, showWarnings = FALSE)
file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(dir, "renamed.jpg"))
#> [1] TRUE
x2 <- flk_index_read(c(file.path(photos, "site_a"), dir))
flk_check_duplicates(x2)[c("problem", "detail")]
#> # A tibble: 1 × 2
#>   problem    detail                     
#>   <chr>      <chr>                      
#> 1 same_bytes 2 paths have the same bytes
unlink(dir, recursive = TRUE)
```
