# flick 0.0.0.9000 (development version)

- The `check` family reports what is wrong with a set of photos as rows, one per problem
  with the files it concerns, and deletes or moves nothing. `flk_check_read()` reports the
  files that were not fully read, `flk_check_duplicates()` files with the same bytes (by
  SHA-256, not by when they were taken) and files sharing a name with different bytes, and
  `flk_check_views()` the views each site is missing or has more than once, against views
  the caller names (#5).

- Package scaffold: structure, checks, CI and citation, with no functions yet (#1).
- `flk_index_read()` reads photos on disk into one row per file: the SHA-256 of its bytes,
  its size, the time taken with its offset (and the instant in UTC only when the offset is
  known), position, frame size, media type, camera and orientation, and what could not be
  read. `flk_index_link()` places each photo at a site and view from the caller's rule. Both
  return crate's photo tables (`photo_files`, `photo_links`). JPEG is read by flick; other
  formats through ExifTool when it is installed (#4).
- Function names follow one scheme, `flk_<family>_<detail>`, with five families (`index`, `check`, `organise`, `derive`, `sheet`) and a test that fails on an export outside it. No functions yet (#3).
