# Changelog

## flick (development version)

- The `sheet` family makes one image from many photos
  ([\#8](https://github.com/NewGraphEnvironment/flick/issues/8)).
  [`flk_sheet_tile()`](https://newgraphenvironment.github.io/flick/reference/flk_sheet_tile.md)
  tiles the photos linked to each site into a grid, in the views, order
  and columns the caller gives, each photo turned upright and fitted
  into its panel keeping its shape. A view no photo shows, or more than
  one does, is reported by site and no image is made, unless a blank
  panel is asked for a missing view. Each site is a row naming its image
  and the checksum of the photo in each panel; the image carries none of
  the photos’ metadata, is checked before it is placed, and overwrites
  nothing unless asked.

## flick 0.2.0

- The `derive` family writes a changed copy of each photo
  ([\#7](https://github.com/NewGraphEnvironment/flick/issues/7)), into
  the folder the caller names and under the photo’s own name, as
  `photo_files` rows of the copy whose `derived_from` is the checksum of
  the photo it was made from.
  [`flk_derive_resize()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_resize.md)
  scales a copy to a longest side or into a box and can convert it;
  [`flk_derive_rotate()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_rotate.md)
  turns one by a multiple of 90 degrees; both turn the photo upright by
  its EXIF orientation first, so a portrait stays a portrait, and carry
  its metadata through a conversion that drops it.
  [`flk_derive_strip()`](https://newgraphenvironment.github.io/flick/reference/flk_derive_strip.md)
  removes all metadata but the orientation and colour profile, or only
  where the photo was taken: every tag ExifTool counts as a location,
  place names included. Every copy is read back and checked before it is
  placed; nothing is overwritten unless asked, a photo is never
  replaced, and one photo that cannot be read is a row, not a stop.
  magick is needed for resizing and turning, ExifTool for removing
  metadata.

## flick 0.1.1

- The `organise` family puts photos where they belong
  ([\#6](https://github.com/NewGraphEnvironment/flick/issues/6)).
  [`flk_organise_visit()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_visit.md)
  links each photo to the site of the visit it was taken during, from a
  table of visits whose start and end are instants with a zone, and
  reports by path any photo taken in no visit, in visits at two sites,
  or with no known instant; a photo with no offset is read in the zone
  the caller names.
  [`flk_organise_rename()`](https://newgraphenvironment.github.io/flick/reference/flk_organise_rename.md)
  copies photos to folders and names built from columns, keeping each
  file’s own extension. It overwrites nothing unless asked and never one
  of the photos it is placing, never gives two photos one name (by
  bytes, by case or by the file system’s own rule), checks every copy
  against its checksum before putting it in place, and returns one row
  per file saying where it went or why it did not.
- A numeric site id such as 100000 is written in full rather than as
  `1e+05` in
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)’s
  table rule and
  [`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md),
  so it matches the id it names.

## flick 0.1.0

- First release, and the first with a published site,
  <https://www.newgraphenvironment.com/flick/>: the `index` and `check`
  families below.
- [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md),
  the checks and
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)
  read a non-ASCII path or text value the same in every locale, a C or
  POSIX one (a job started with no `LANG`) included: a link is a link, a
  FIFO is not read, a folder is listed, and one value under two
  encodings is one value. A socket or block device, given by path or
  reached through links, is a row that says what it is rather than a
  folder that could not be opened. A rule’s regular-expression error no
  longer evaluates `{...}` in the rule
  ([\#17](https://github.com/NewGraphEnvironment/flick/issues/17),
  [\#14](https://github.com/NewGraphEnvironment/flick/issues/14)).
- [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
  records where a symbolic link to a file leads, in a new `symlink`
  column (declared in crate’s `photo_files` from crate 0.21.0, now the
  minimum), and a link that cannot be followed to a file is a row that
  says why. A FIFO, given by path or reached through a link, is a row
  that says so rather than blocking the read.
  [`flk_check_duplicates()`](https://newgraphenvironment.github.io/flick/reference/flk_check_duplicates.md)
  no longer counts a link as a copy of its target, and says how many
  links share a group’s bytes
  ([\#11](https://github.com/NewGraphEnvironment/flick/issues/11)).
- [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
  and the checks read a path with a non-ASCII name as
  [`list.files()`](https://rdrr.io/r/base/list.files.html) or
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) returns it,
  marked `unknown`, and a folder given with a trailing `/` that holds
  one; both could abort before. The paths come back as given
  ([\#13](https://github.com/NewGraphEnvironment/flick/issues/13)).
- The `check` family reports what is wrong with a set of photos as rows,
  one per problem with the files it concerns, and deletes or moves
  nothing.
  [`flk_check_read()`](https://newgraphenvironment.github.io/flick/reference/flk_check_read.md)
  reports the files that were not fully read,
  [`flk_check_duplicates()`](https://newgraphenvironment.github.io/flick/reference/flk_check_duplicates.md)
  paths with the same bytes (by SHA-256, not by when they were taken)
  and paths sharing a name with different bytes, and
  [`flk_check_views()`](https://newgraphenvironment.github.io/flick/reference/flk_check_views.md)
  the views each site is missing or has more than once, against views
  the caller names
  ([\#5](https://github.com/NewGraphEnvironment/flick/issues/5)).
- Package scaffold: structure, checks, CI and citation
  ([\#1](https://github.com/NewGraphEnvironment/flick/issues/1)).
- [`flk_index_read()`](https://newgraphenvironment.github.io/flick/reference/flk_index_read.md)
  reads photos on disk into one row per file: the SHA-256 of its bytes,
  its size, the time taken with its offset (and the instant in UTC only
  when the offset is known), position, frame size, media type, camera
  and orientation, and what could not be read.
  [`flk_index_link()`](https://newgraphenvironment.github.io/flick/reference/flk_index_link.md)
  places each photo at a site and view from the caller’s rule. Both
  return crate’s photo tables (`photo_files`, `photo_links`). JPEG is
  read by flick; other formats through ExifTool when it is installed
  ([\#4](https://github.com/NewGraphEnvironment/flick/issues/4)).
- Function names follow one scheme, `flk_<family>_<detail>`, with five
  families (`index`, `check`, `organise`, `derive`, `sheet`) and a test
  that fails on an export outside it
  ([\#3](https://github.com/NewGraphEnvironment/flick/issues/3)).
