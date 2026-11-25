# Findings — `flk_derive_*`: resized, converted and metadata-free copies (#7)

## Issue context

**If we do it:** a resized, converted, rotated or metadata-free copy of a photo is written by one function that keeps the photo's shape, writes only where the caller says, and returns a row linking the copy to the photo it came from. **If we never do:** copies go on being squashed to one fixed size, named like their originals, and told apart from them by nothing.

## Problem

flick's functions so far are the `index` (#4) and `check` (#5) families; #3 set the names and families. Copies are made today by these functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_resize_convert()` writes a resized jpg. The size is fixed and forces the shape, so a portrait photo is squashed; with no folder given it writes to the root of the disk.
- `fpr_photo_resize_batch()` resizes every photo in one directory. It does not look in subfolders; the first file that fails stops the batch, with earlier copies written and later files never tried, and there is no result per file; and each copy gets its original's name, which is what defeats matching photos by name.
- `fpr_photo_rotate()` writes a rotated copy of a photo it finds by a piece of its name.
- A function in a field-reporting package of ours removes all metadata from a photo through ExifTool. That job is a photo's, so it moves here.

## Proposed Solution

The `derive` family, `flk_derive_<detail>()`: one photo in, one changed copy out, written where the caller says.

- **Resize and convert:** to a longest side or a box the caller gives, keeping the shape unless asked not to; the output format is an argument.
- **Rotate:** by an angle, for a photo given by its path.
- **Remove metadata:** all of it, or the position only.
- Every function returns one row per copy: its path, its checksum, and `derived_from`, the checksum of the photo it was made from. A photo that could not be read or written is a row with the reason. Nothing is overwritten unless asked.

Dependencies, from the survey, each provisional until tested here on fixture files: magick for resizing, converting and rotating; exiftoolr, wrapped, for removing metadata. exiftoolr writes file paths unescaped into ExifTool's argument file, so a file name starting with `-` is read as an option, which in a write call writes to the other files; `research/exiftool.md` records it, and why the `index` family hands ExifTool absolute paths. A write here must do the same. In a locale that is not UTF-8, exiftoolr also rewrites a non-ASCII path, and the `index` family's answer (handing ExifTool an ASCII-named link to the file, #17) does not carry over to a write: ExifTool writing to a link with `-overwrite_original` replaces the link with a new file and leaves its target unchanged; `-overwrite_original_in_place` writes through to the target (measured, ExifTool 13.55, 2026-11-20).

Tests, each on fixture files, that the old code fails:

- a portrait photo keeps its shape;
- one unreadable file among good ones: the good ones are copied and the bad one is a row;
- a call with no output folder is refused;
- a copy's row carries the checksum of its original;
- a copy with its position removed has none when read back, and its pixels are unchanged.

## Waits on

- The `index` family (#4), whose rows these functions read and extend.
- Our convention on where originals and resized copies live, what size a kept copy is, and whether positions are removed before a photo is stored. It is not settled yet.

Relates to #3

## Exploration at the plan gate, 2026-11-24

- magick 2.9.0 / ImageMagick 6.9.13.29 (jpeg, png, heic, webp, tiff, lcms), exiftoolr 0.2.10,
  ExifTool 13.55, crate 0.21.0 on the planning machine.
- `image_orient()` on `site_a/IMG_0001.JPG` (32x24, Orientation 6) gives 24x32 and writes
  Orientation 1; `image_resize("16x16>")` then gives 12x16. The JPEG written keeps GPS,
  DateTimeOriginal and Make. Two identical encodes are byte-identical.
- magick reads the HEIC fixture as 64x48; ExifTool reports Orientation and Rotation normal.
- ExifTool `-gps:all= -xmp:gps*=` on a `.tmp`-named JPEG removes GPS and keeps Make and
  Orientation; `-all= -tagsfromfile @ -Orientation -ICC_Profile` leaves only IFD0 Orientation
  and YCbCrPositioning. Two runs give the same bytes.
- `exiftoolr::exif_call()` returns `system2()` stdout and reports no exit status, so a write is
  verified by reading the copy back.
- `crt_schema_conform(..., "photo_files")` keeps extra columns (`status`, `from`) and accepts
  an NA path.
- `flk_check_duplicates()` already reports an original and a resized copy that kept its name
  as `same_name`.
- Old jobs: `fpr_photo_resize_convert()` scales to `"1036.8x777.6!"` and writes to
  `paste0(path, "/", ...)`, so `path = NULL` writes to the root; `fpr_photo_rotate()` takes any
  angle and finds the photo by a piece of its name. The private field-reporting package's
  remover runs ExifTool `-all=` with `-overwrite_original` by default, passes the path to
  `system2()` unquoted, and checks only `chk_ext()` for jpg/png.

## Errors Encountered

| Error | Resolution |
|-------|------------|
