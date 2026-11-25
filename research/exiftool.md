# Reading metadata through ExifTool, by way of exiftoolr

**Verified:** 2026-11-24 · **Issues:** #4 for reading, #7 for writing · **Produced by:**
ExifTool 13.55 and exiftoolr 0.2.10, probed during #4's review rounds
(`planning/archive/2026-11-issue-4-index-read-link/`) and #7's plan gate and review
(`planning/archive/2026-11-issue-7-*/`), and exiftoolr's `R/exif_read.R` and `exif_call()` on
its default branch · **Status:** settled for what `flk_index_read()` reads and what the
`derive` family writes.

flick reads JPEG itself and every other format through ExifTool. What each side does at the
boundary, measured, and what flick does about it (`R/exiftool_read.R`):

- **File names are arguments.** exiftoolr writes every path, one per line, into an argument
  file (`-@`) and escapes nothing. ExifTool reads a line starting with `-` as an option and one
  starting with `#` as a comment. A file named `-Comment=x`, given by a relative path, turned
  a read into a write of the other files in the call. A line break splits a path in two.
  flick passes absolute paths, joined to the working directory without resolving links, and
  refuses one holding `\r` or `\n`.
- **One bad path stops the call.** `exif_read()` stops for any path that is missing or is a
  directory, so one file gone after listing fails every row. flick checks first.
- **Values change type in JSON.** ExifTool leaves number-like strings unquoted, so a model
  `1.10` returns as 1.1 and `007` as 7. `-api structformat=jsonq` quotes every value.
- **Text that is not UTF-8** comes back as `base64:` under exiftoolr's `-b`, undecoded. flick
  decodes it, Latin-1 where not UTF-8, as its JPEG reader does.
- **One tag, many groups.** Without `-G1 -a` ExifTool returns one value per tag name by its
  own priority, so an EXIF time and an XMP time cannot be told apart. With them, flick chooses
  by group, skips blank placeholders (a zeroed date), and pairs EXIF's OffsetTimeOriginal only
  with EXIF's own DateTimeOriginal.
- **GPS.** With `-n`, `GPS:GPSLatitude` is unsigned and its hemisphere is a separate ref;
  `Composite:GPSLatitude` is signed and exists only when the refs do. A video's position
  (QuickTime `GPSCoordinates`) arrives only as Composite. XMP's is signed.
- **Time in video.** `CreationDate` (Keys, ItemList, UserData) carries its offset in the
  string. QuickTime `CreateDate` is UTC by the standard and local time from many cameras, so it
  is not read.
- **Orientation.** IFD1's belongs to the thumbnail. A HEIF or AVIF file carries its rotation
  in the container, which decoders apply; its EXIF orientation is not how the decoded image
  must be turned.
- **Writing a tag for a test.** `-GPSStatus=V` fails ("matches more than one PrintConv");
  write the raw value, `-GPSStatus#=V`. ExifTool refuses a zeroed date (`0000:00:00`) as a
  print value.
- **File names on Windows.** exiftoolr writes its argument file in UTF-8; ExifTool needs
  `-charset filename=utf8` to read names that way.

## Writing (`R/exiftool_write.R`)

- **ExifTool edits only a file flick staged.** The photo's bytes are written to a file in the
  session's temporary folder under an ASCII name flick chose, with the extension of the media
  type its bytes are (ExifTool refuses to write a file whose extension names another format),
  and edited there with `-overwrite_original`. No path a caller gave is passed, so neither the
  option injection above nor the link pitfall (with `-overwrite_original` ExifTool replaces a
  link with a new file and leaves its target unchanged) can arise. A staging path that is not
  absolute ASCII (a non-ASCII temporary folder) is refused with a row that says so.
- **`exif_call()` reports no exit status of its own.** It returns `system2()`'s output, which
  carries a `status` attribute on failure; flick reads it, and checks every write by reading
  the file back.
- **Removing all metadata:** `-all= -tagsfromfile @ -Orientation -ICC_Profile`. The
  orientation and colour profile say how to show the pixels; `-all=` alone removes the
  orientation, so a portrait shows on its side. `-all=` keeps a JPEG's Adobe APP14 segment,
  which a CMYK JPEG's colours depend on. It removes PNG text chunks and a HEIC's EXIF.
- **Removing the location (`what = "location"`):** `-gps:all= -Location:all=`, every tag in
  ExifTool's own family-2 `Location` group (211 writable tags in 13.55: coordinates, altitude,
  place names, a mobile cell's identity, a drone's or camera's pose, GeoTIFF's tie points) and
  EXIF's GPS block. It began as a position-only strip with flick's own list of names, and #7's
  review rounds 3, 4 and 5 each found a position under a name the list missed (the IPTC
  Extension's `LocationCreatedGPSLatitude`, Darwin Core's `DCDecimalLatitude`, GeoTIFF's
  `ModelTiePoint`); the owner chose ExifTool's group, place names included (2026-11-24). The
  check reads that group and every tag whose name holds "gps", "latitude", "longitude" or
  "coordinat" but six that are not a location (an autofocus flag, an ISO speed, the GPS
  times). Tag names ignore case, so the words read wider than any deletion by name. A test
  compares `exiftool -listw` with `exiftool -listw -Location:all` and fails on a writable tag
  the words reach outside the group. A GeoTIFF's keys are decoded from IFD0's
  `GeoTiffDirectory`, `GeoTiffDoubleParams` and `GeoTiffAsciiParams`, outside the group, so those
  and `PixelScale` are deleted by name. Round 6 walked every table in `exiftool -listx` holding a
  tag the check reads and classed each: writable Location tags (deleted by the group); six
  writable names the words reach outside it, none a location (an autofocus flag, two ISO speeds,
  three GPS times); the colour profile's colorant coordinates and a Kodak region of interest
  (excluded); `Composite` (derived, gone with its source); `Extra` geolocation and macOS
  Spotlight tags (extracted only on request); maker notes ExifTool does not write (a FLIR
  camera's GPS, which stays, so the row is `failed`); and video, DICOM and MXF tables, which
  hold no photo flick takes.
- **ExifTool will not delete a TIFF's first IFD** under `-all=` ("Can't delete IFD0 from TIFF",
  hidden by `-q -q`), so its camera, artist and copyright stay; `what = "all"` refuses a TIFF
  with a `failed` row, and `what = "location"` works on one. flick's JPEG reader reads no XMP, so a strip is
  checked with ExifTool's own read, never the reader.
- **Carrying metadata into a converted copy:** `-tagsfromfile <photo> -all:all --Orientation`,
  then the time, position and camera written into EXIF as well (`-EXIF:DateTimeOriginal<...`,
  the GPS tags from the signed XMP value and then the signed Composite one, each setting its
  hemisphere, `-IFD0:Make<Make`), since `-all:all` keeps XMP as XMP and flick's JPEG reader
  reads EXIF. The offset comes from the row, and is deleted where the row has none, so a copy
  never gains an instant its photo's row does not give. magick keeps
  no EXIF making a HEIC a JPEG, and drops a PNG's eXIf chunk making a PNG; a JPEG made a PNG
  keeps it.
- **Output is the same from run to run**, for these edits and for magick's JPEG, TIFF, WebP
  and HEIC. magick's PNG of a changed image carries a `tIME` chunk, the moment it was written,
  unless the define `png:exclude-chunk = tIME` leaves it out (any case: `TIME` works too; `date,time` drops `tIME` but magick then writes `date:*` text chunks, so the bytes still differ).
- **Cost:** reading a copy back starts one ExifTool process per copy that is not a JPEG, and
  carrying metadata or stripping starts one more. Batching them waits for a caller who needs
  the speed.

The option injection is exiftoolr's to fix for every caller; flick works around it with
absolute paths. Reporting it upstream is the owner's decision.
