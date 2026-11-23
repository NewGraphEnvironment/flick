# Read photos on disk and their metadata into rows

Lists every file under the paths given and returns one row per file:
where it is, the SHA-256 of its bytes, its size, and what its metadata
says about when, where and with what camera it was taken. The rows are
crate's `photo_files` table, so every family in flick, and any package
that reads that table, takes them as they are.

## Usage

``` r
flk_index_read(
  path,
  ext = c("jpg", "jpeg", "png", "tif", "tiff", "heic", "heif"),
  contains = NULL,
  recurse = TRUE
)
```

## Arguments

- path:

  Character. Directories to list, or files to read. A file given by path
  is read whatever its extension. Listing skips hidden files (names
  starting with `.`). A path that does not exist is refused with an
  error of class `flick_error_path`, whose `paths` field holds the
  paths.

- ext:

  Character. The extensions that count as photos when a directory is
  listed, matched in any case. `NULL` lists every file.

- contains:

  A string, or `NULL`. Keep only files whose name contains this text,
  read as fixed text, not a regular expression, so `.` and `(` mean
  themselves.

- recurse:

  Logical. List the directories' subdirectories too.

## Value

A [tibble::tibble](https://tibble.tidyverse.org/reference/tibble.html)
conformed to crate's `photo_files` table, one row per file, ordered by
`path`:

- `path`: as listed from the path given, not normalised, so a relative
  path stays relative. A non-ASCII path keeps its bytes and is read the
  same in every locale, a C or POSIX one (a job started with no `LANG`)
  included.

- `checksum`: SHA-256 of the file's bytes, 64 lowercase hex characters;
  `NA` if the file could not be read.

- `size`: bytes.

- `time`, `time_local`, `time_offset`: see the Time section.

- `gps_lon`, `gps_lat`: the camera's position in degrees, signed by
  hemisphere.

- `width`, `height`: pixels of the stored image, before any rotation
  `orientation` asks for.

- `media_type`: the IANA media type, from the file's bytes, not its
  extension.

- `camera`: make and model.

- `derived_from`: always `NA` here; a copy flick makes records its
  original.

- `symlink`: where a symbolic link at `path` leads, as the link holds
  it, not resolved (so a relative target is relative to the link's
  folder); `NA` when `path` is not a link.

- `orientation`: the EXIF orientation, 1 to 8, which says how to rotate
  the stored image to view it. `NA` for HEIF and AVIF, whose decoders
  apply the container's own rotation.

- `problem`: what was not read and why, or `NA`.

## Details

A photo is identified by its bytes, not its name. A resized copy that
keeps its original's file name has its own checksum, and its own pixel
size, read from the image frame rather than from metadata a resize
leaves unchanged.

Nothing is guessed, and no file stops the rest. A file that cannot be
opened, is not an image, has no metadata or has metadata flick cannot
read is still a row, and its `problem` says what was not read and why. A
directory that cannot be opened, and a symbolic link to a directory,
which is not followed, are reported in a warning of class
`flick_unlisted` that carries the directories in its `paths` field.

A symbolic link to a file is read through: its row has its target's
bytes, and its `symlink` says where it leads. It holds no bytes of its
own, so
[`flk_check_duplicates()`](https://newgraphenvironment.github.io/flick/reference/flk_check_duplicates.md)
does not count it as a copy. A link that cannot be followed to a file
(its target gone or unreachable, or a FIFO, socket or device) is a row
with no checksum, and its `problem` says why; so is a FIFO, socket or
device given by path. One met while listing a folder is not a photo and
is passed over. Only the file itself is asked: a file under a folder
given as a link has no `symlink`.

## Time

A camera writes the time a photo was taken in its own local time, often
with no offset from UTC. `time_local` is that wall clock and
`time_offset` the offset when the file gives one. `time`, the instant in
UTC, is filled only when the offset is known: a time with no offset
names no instant, and is never presented as UTC.

The time is EXIF's DateTimeOriginal with its OffsetTimeOriginal, else
XMP's DateTimeOriginal or a video's CreationDate with any offset written
in it. A video's QuickTime CreateDate is not read: the standard says
UTC, and many cameras write local time.

## Readers

JPEG metadata is read by flick itself. Other formats (PNG, TIFF, HEIC,
AVIF, video) are read through ExifTool, by way of the exiftoolr package,
when both are installed. Without them those rows keep their path,
checksum, size and media type (and, for a PNG, its pixel size), and
`problem` says what to install.

## Examples

``` r
photos <- system.file("testdata", "photos", package = "flick")
x <- flk_index_read(photos)
# Paths are as listed from `photos`; shown here below it.
x$path <- sub(paste0(photos, "/"), "", x$path, fixed = TRUE)
x[, c("path", "time_local", "time_offset", "camera", "problem")]
#> # A tibble: 12 × 5
#>    path                        time_local          time_offset camera    problem
#>    <chr>                       <chr>               <chr>       <chr>     <chr>  
#>  1 resized/site_a/IMG_0001.JPG 2024-07-14T10:32:05 -07:00      Apple iP… NA     
#>  2 site_a/IMG_0001.JPG         2024-07-14T10:32:05 -07:00      Apple iP… NA     
#>  3 site_a/IMG_0002.JPG         2024-07-14T10:40:00 -07:00      NA        NA     
#>  4 site_b/empty.jpg            NA                  NA          NA        the fi…
#>  5 site_b/no_exif.jpg          NA                  NA          NA        no EXI…
#>  6 site_b/no_offset.jpg        2023-01-02T03:04:05 NA          RECONYX … NA     
#>  7 site_b/not_an_image.jpg     NA                  NA          NA        not a …
#>  8 site_b/png_named.jpg        NA                  NA          NA        metada…
#>  9 site_b/site_1(2).v2.JPG     2022-12-31T23:59:59 +00:00      NA        NA     
#> 10 site_b/truncated.jpg        NA                  NA          NA        the fi…
#> 11 site_c/photo.heic           NA                  NA          NA        metada…
#> 12 site_c/photo.png            NA                  NA          NA        metada…

# The original and its resized copy share a name, not a checksum or a size.
x[basename(x$path) == "IMG_0001.JPG", c("path", "checksum", "width", "height")]
#> # A tibble: 2 × 4
#>   path                        checksum                              width height
#>   <chr>                       <chr>                                 <int>  <int>
#> 1 resized/site_a/IMG_0001.JPG 9c99e4a78d8338d68b257f43c4cc2005c060…    16     12
#> 2 site_a/IMG_0001.JPG         325d5db381cb4371a116f16927264b77eb7a…    32     24

# Text is matched as written: "(2)." is not a pattern.
flk_index_read(photos, contains = "(2).")$path
#> [1] "/home/runner/work/_temp/Library/flick/testdata/photos/site_b/site_1(2).v2.JPG"
```
