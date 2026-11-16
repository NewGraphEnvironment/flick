# Reading metadata through ExifTool, by way of exiftoolr

**Verified:** 2026-11-16 · **Issues:** #4 · **Produced by:** ExifTool 13.55 and exiftoolr
0.2.10, probed during #4's review rounds (`planning/archive/2026-11-issue-4-index-read-link/`),
and exiftoolr's `R/exif_read.R` on its default branch · **Status:** settled for what
`flk_index_read()` reads; `derive` will write through the same pair.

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

The option injection is exiftoolr's to fix for every caller; flick works around it with
absolute paths. Reporting it upstream is the owner's decision.
