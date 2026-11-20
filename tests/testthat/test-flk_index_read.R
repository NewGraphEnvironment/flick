# flk_index_read() covers the listing jobs of fpr_photo_pull_by_str(),
# fpr_photo_document_all() and fpr_photo_paths_to_copy() (research/boundary.md). The expected
# tag values are the ones ExifTool wrote into the fixtures and read back
# (data-raw/logs/fixtures_make/).

cols_photo_files <- c(
  "path", "checksum", "size", "time", "time_local", "time_offset", "gps_lon", "gps_lat",
  "width", "height", "media_type", "camera", "derived_from", "symlink"
)

test_that("every file is a row with photo_files' columns and flick's two", {
  photos <- photos_copy()
  x <- flk_index_read(photos)
  expect_s3_class(x, "tbl_df")
  expect_identical(names(x), c(cols_photo_files, "orientation", "problem"))
  expect_identical(nrow(x), 12L)
  expect_identical(x$path, sort(x$path, method = "radix"))
})

test_that("columns carry the schema's types and no other classes", {
  x <- flk_index_read(photos_copy())
  expect_identical(class(x$path), "character")
  expect_identical(class(x$checksum), "character")
  expect_identical(class(x$size), "numeric")
  expect_identical(class(x$time), c("POSIXct", "POSIXt"))
  expect_identical(attr(x$time, "tzone"), "UTC")
  for (col in c("time_local", "time_offset", "media_type", "camera", "derived_from", "symlink", "problem")) {
    expect_identical(class(x[[col]]), "character", info = col)
  }
  for (col in c("gps_lon", "gps_lat")) expect_identical(class(x[[col]]), "numeric", info = col)
  for (col in c("width", "height", "orientation")) expect_identical(class(x[[col]]), "integer", info = col)
})

test_that("no files is a typed zero-row tibble", {
  empty <- withr::local_tempdir()
  x <- flk_index_read(empty)
  expect_identical(nrow(x), 0L)
  expect_identical(names(x), c(cols_photo_files, "orientation", "problem"))
  expect_identical(attr(x$time, "tzone"), "UTC")
  expect_identical(class(x$width), "integer")
  expect_identical(class(x$symlink), "character")
})

test_that("the checksum is the SHA-256 crate's receipts carry, and size is bytes", {
  photos <- photos_copy()
  x <- flk_index_read(photos)
  orig <- row_of(x, "photos/site_a/IMG_0001.JPG")
  expect_identical(orig$checksum, digest::digest(orig$path, algo = "sha256", file = TRUE))
  expect_match(orig$checksum, "^[0-9a-f]{64}$")
  expect_identical(orig$size, as.double(file.size(orig$path)))
})

test_that("an original and its resized copy with one name are two rows, sized by the frame", {
  x <- flk_index_read(photos_copy())
  orig <- row_of(x, "photos/site_a/IMG_0001.JPG")
  copy <- row_of(x, "resized/site_a/IMG_0001.JPG")
  expect_false(identical(orig$checksum, copy$checksum))
  expect_identical(c(orig$width, orig$height), c(32L, 24L))
  # The copy's EXIF still says 32 x 24; its frame is 16 x 12.
  expect_identical(c(copy$width, copy$height), c(16L, 12L))
  expect_true(is.na(orig$derived_from))
})

test_that("an EXIF thumbnail's frame is not read as the photo's", {
  x <- flk_index_read(photos_copy())
  thumbed <- row_of(x, "/IMG_0002.JPG")
  expect_identical(c(thumbed$width, thumbed$height), c(24L, 18L))
  expect_true(is.na(thumbed$problem))
})

test_that("every tag is read, in little-endian byte order", {
  orig <- row_of(flk_index_read(photos_copy()), "photos/site_a/IMG_0001.JPG")
  expect_identical(orig$time_local, "2024-07-14T10:32:05")
  expect_identical(orig$time_offset, "-07:00")
  expect_equal(orig$gps_lat, 54.3921, tolerance = 1e-9)
  expect_equal(orig$gps_lon, -126.6612, tolerance = 1e-9)
  expect_identical(orig$camera, "Apple iPhone 13")
  expect_identical(orig$orientation, 6L)
  expect_identical(orig$media_type, "image/jpeg")
  expect_true(is.na(orig$problem))
})

test_that("an offset gives the instant: local time less the offset", {
  orig <- row_of(flk_index_read(photos_copy()), "photos/site_a/IMG_0001.JPG")
  # 10:32:05 at -07:00 is 17:32:05 UTC.
  expect_identical(orig$time, as.POSIXct("2024-07-14 17:32:05", tz = "UTC"))
  utc <- row_of(flk_index_read(photos_copy()), "site_1(2).v2.JPG")
  expect_identical(utc$time_offset, "+00:00")
  expect_identical(utc$time, as.POSIXct("2022-12-31 23:59:59", tz = "UTC"))
})

test_that("a time with no offset is not presented as UTC", {
  x <- row_of(flk_index_read(photos_copy()), "/no_offset.jpg")
  expect_identical(x$time_local, "2023-01-02T03:04:05")
  expect_true(is.na(x$time_offset))
  expect_true(is.na(x$time))
})

test_that("big-endian EXIF is read, and GPS is signed by hemisphere", {
  x <- row_of(flk_index_read(photos_copy()), "/no_offset.jpg")
  expect_equal(x$gps_lat, -33.8568, tolerance = 1e-9)
  expect_equal(x$gps_lon, 151.2153, tolerance = 1e-9)
  expect_identical(x$camera, "RECONYX HF2 PRO COVERT")
  expect_identical(c(x$width, x$height), c(24L, 32L))
})

test_that("a JPEG with no EXIF is a row with its size and no metadata", {
  x <- row_of(flk_index_read(photos_copy()), "/no_exif.jpg")
  expect_identical(c(x$width, x$height), c(20L, 10L))
  expect_true(is.na(x$time_local))
  expect_true(is.na(x$gps_lat))
  expect_true(is.na(x$camera))
  expect_match(x$checksum, "^[0-9a-f]{64}$")
  expect_match(x$problem, "no EXIF")
})

test_that("a file that is not an image is a row that says so", {
  x <- flk_index_read(photos_copy())
  text <- row_of(x, "/not_an_image.jpg")
  expect_true(is.na(text$media_type))
  expect_match(text$problem, "not a recognised image")
  expect_match(text$checksum, "^[0-9a-f]{64}$")
  empty <- row_of(x, "/empty.jpg")
  expect_identical(empty$size, 0)
  expect_match(empty$problem, "empty")
})

test_that("a JPEG cut short is a row that says so, not an error", {
  x <- row_of(flk_index_read(photos_copy()), "/truncated.jpg")
  expect_identical(x$media_type, "image/jpeg")
  expect_match(x$problem, "ends")
  expect_true(is.na(x$width))
})

test_that("the media type comes from the bytes, not the extension", {
  x <- row_of(flk_index_read(photos_copy()), "/png_named.jpg")
  expect_identical(x$media_type, "image/png")
  expect_identical(c(x$width, x$height), c(12L, 8L))
})

test_that("a name holding `.` and `(` is found by fixed text", {
  photos <- photos_copy()
  x <- flk_index_read(photos, contains = "(2).v")
  expect_identical(basename(x$path), "site_1(2).v2.JPG")
  # Read as a regular expression, "." would also match "_" in other names.
  expect_identical(nrow(flk_index_read(photos, contains = ".")), 12L)
  expect_identical(nrow(flk_index_read(photos, contains = "IMG.0001")), 0L)
})

test_that("a name with a space is found", {
  photos <- photos_copy()
  spaced <- file.path(photos, "site_b", "site 1 (copy).jpg")
  file.copy(file.path(photos, "site_b", "no_exif.jpg"), spaced)
  x <- flk_index_read(photos, contains = " (copy)")
  expect_identical(x$path, spaced)
})

test_that("paths come back as given: absolute, relative, ./ and ../", {
  photos <- photos_copy()
  abs <- flk_index_read(file.path(photos, "site_a"), recurse = FALSE)
  expect_true(all(startsWith(abs$path, file.path(photos, "site_a"))))

  withr::local_dir(dirname(photos))
  expect_identical(
    flk_index_read("photos/site_a", recurse = FALSE)$path,
    c("photos/site_a/IMG_0001.JPG", "photos/site_a/IMG_0002.JPG")
  )
  expect_identical(
    flk_index_read("./photos/site_a", recurse = FALSE)$path,
    c("./photos/site_a/IMG_0001.JPG", "./photos/site_a/IMG_0002.JPG")
  )
  withr::local_dir("photos/site_b")
  expect_identical(
    flk_index_read("../site_a", recurse = FALSE)$path,
    c("../site_a/IMG_0001.JPG", "../site_a/IMG_0002.JPG")
  )
})

test_that("extensions are an argument, matched in any case", {
  photos <- photos_copy()
  x <- flk_index_read(photos, ext = "jpg")
  expect_true(all(tolower(tools::file_ext(x$path)) == "jpg"))
  expect_true("site_1(2).v2.JPG" %in% basename(x$path))
  expect_identical(nrow(flk_index_read(photos, ext = "png")), 1L)
  expect_identical(nrow(flk_index_read(photos, ext = NULL)), 12L)
})

test_that("recurse = FALSE lists one level", {
  photos <- photos_copy()
  expect_identical(nrow(flk_index_read(photos, recurse = FALSE)), 0L)
  expect_identical(nrow(flk_index_read(file.path(photos, "site_a"), recurse = FALSE)), 2L)
})

test_that("a file given by path is read whatever its extension", {
  photos <- photos_copy()
  f <- file.path(photos, "site_b", "no_exif.jpg")
  renamed <- file.path(photos, "site_b", "no_exif.dat")
  file.copy(f, renamed)
  x <- flk_index_read(c(f, renamed))
  expect_identical(x$path, c(renamed, f))
  expect_identical(x$checksum[1], x$checksum[2])
})

test_that("a path that does not exist is refused", {
  expect_error(flk_index_read(file.path(tempdir(), "no-such-dir")), class = "flick_error_path")
  expect_error(flk_index_read(character(0)))
  expect_error(flk_index_read(NA_character_))
})

test_that("a file that cannot be read is a row with the reason, and the rest are read", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root reads any file")
  photos <- photos_copy()
  locked <- file.path(photos, "site_a", "IMG_0001.JPG")
  Sys.chmod(locked, "000")
  withr::defer(Sys.chmod(locked, "644"))
  x <- flk_index_read(file.path(photos, "site_a"))
  row <- row_of(x, "/IMG_0001.JPG")
  expect_true(is.na(row$checksum))
  expect_match(row$problem, "cannot read")
  expect_match(row_of(x, "/IMG_0002.JPG")$checksum, "^[0-9a-f]{64}$")
})

test_that("PNG and HEIC metadata comes through ExifTool when it is there", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  x <- flk_index_read(photos_copy())
  png <- row_of(x, "/photo.png")
  expect_identical(png$media_type, "image/png")
  expect_identical(c(png$width, png$height), c(30L, 20L))
  expect_identical(png$time_local, "2021-06-07T08:09:10")
  expect_identical(png$time_offset, "+05:30")
  expect_identical(png$time, as.POSIXct("2021-06-07 02:39:10", tz = "UTC"))
  expect_identical(png$camera, "Example PNG Writer")
  expect_true(is.na(png$problem))
  heic <- row_of(x, "/photo.heic")
  expect_identical(heic$media_type, "image/heic")
  expect_identical(c(heic$width, heic$height), c(64L, 48L))
  expect_equal(heic$gps_lat, 49.2827, tolerance = 1e-9)
  expect_equal(heic$gps_lon, -123.1207, tolerance = 1e-9)
  expect_identical(heic$camera, "Apple iPhone 15")
  expect_true(is.na(heic$problem))
})

test_that("without ExifTool, a HEIC is a row that names what to install", {
  local_mocked_bindings(exiftool_available = function() FALSE)
  x <- flk_index_read(photos_copy())
  heic <- row_of(x, "/photo.heic")
  expect_identical(heic$media_type, "image/heic")
  expect_match(heic$checksum, "^[0-9a-f]{64}$")
  expect_true(is.na(heic$time_local))
  expect_match(heic$problem, "exiftoolr")
  # A PNG keeps the size flick reads itself.
  png <- row_of(x, "/photo.png")
  expect_identical(c(png$width, png$height), c(30L, 20L))
  # JPEG needs no ExifTool.
  expect_true(is.na(row_of(x, "photos/site_a/IMG_0001.JPG")$problem))
})

test_that("ExifTool's rows are matched back to the paths given, in any order", {
  # flick hands ExifTool absolute paths; ExifTool may return its rows in another order.
  dir <- file.path(photos_copy(), "site_c")
  withr::local_dir(dir)
  local_mocked_bindings(exiftool_run = function(paths, tags) {
    expect_true(all(startsWith(paths, "/") | grepl("^[A-Za-z]:", paths)))
    data.frame(
      SourceFile = rev(paths),
      `ExifIFD:DateTimeOriginal` = c("2021:01:01 00:00:00", "2020:01:01 00:00:00"),
      stringsAsFactors = FALSE, check.names = FALSE
    )
  })
  out <- exiftool_meta(c("photo.heic", "photo.png"))
  expect_identical(out$datetime, c("2020:01:01 00:00:00", "2021:01:01 00:00:00"))
  expect_true(all(is.na(out$problem)))
})

test_that("a real `~` path keeps its ExifTool metadata", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  home <- normalizePath(path.expand("~"), mustWork = TRUE)
  photos <- normalizePath(system.file("testdata", "photos", "site_c", package = "flick"))
  skip_if_not(startsWith(photos, paste0(home, "/")), "the fixtures are not under the home directory")
  tilde <- paste0("~", substring(photos, nchar(home) + 1))
  x <- flk_index_read(tilde)
  expect_true(all(startsWith(x$path, "~/")))
  expect_identical(x$time_local, c("2025-03-04T05:06:07", "2021-06-07T08:09:10"))
  expect_true(all(is.na(x$problem)))
})

test_that("ExifTool given no paths returns no rows", {
  out <- exiftool_meta(character(0))
  expect_identical(nrow(out), 0L)
  expect_identical(class(out$orientation), "integer")
})

test_that("a JPEG cut after its frame keeps its size and says it ends before its data", {
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0001.JPG")
  b <- readBin(src, "raw", file.size(src))
  sos <- which(b[-length(b)] == as.raw(0xff) & b[-1] == as.raw(0xda))[1]
  cut <- file.path(photos, "cut.jpg")
  writeBin(b[seq_len(sos - 1L)], cut) # just before the start-of-scan marker
  x <- flk_index_read(cut)
  expect_identical(c(x$width, x$height), c(32L, 24L))
  expect_match(x$problem, "ends before its image data")
  expect_false(grepl("image frame", x$problem))
})

test_that("a segment whose length is under 2 is malformed, not cut short", {
  b <- as.raw(c(0xff, 0xd8, 0xff, 0xe0, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00))
  m <- jpeg_meta(b)
  expect_identical(m$problems, "a JPEG segment is malformed")
})

test_that("a directory that cannot be opened is reported, and the rest are read", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root opens any directory")
  photos <- photos_copy()
  closed <- file.path(photos, "site_a")
  Sys.chmod(closed, "000")
  withr::defer(Sys.chmod(closed, "755"))
  cnd <- expect_warning(x <- flk_index_read(photos), class = "flick_unlisted")
  expect_identical(cnd$paths, closed)
  expect_identical(nrow(x), 10L)
  cnd2 <- expect_warning(y <- flk_index_read(closed), class = "flick_unlisted")
  expect_identical(cnd2$paths, closed)
  expect_identical(nrow(y), 0L)
})

test_that("an Exif IFD pointer written as type 13 (IFD) is followed", {
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0001.JPG")
  b <- readBin(src, "raw", file.size(src))
  # IMG_0001 is little-endian: the Exif pointer entry starts 69 87 04 00 (tag 0x8769, LONG).
  at <- which(b[-(length(b) - 0:2)] == as.raw(0x69) & b[-c(1, length(b) - 0:1)] == as.raw(0x87) &
                b[-c(1:2, length(b))] == as.raw(0x04) & b[-(1:3)] == as.raw(0x00))
  expect_length(at, 1L)
  b[at + 2L] <- as.raw(13)
  typed <- file.path(photos, "type13.jpg")
  writeBin(b, typed)
  x <- flk_index_read(typed)
  expect_identical(x$time_local, "2024-07-14T10:32:05")
  expect_identical(x$time_offset, "-07:00")
})

test_that("a file named like an ExifTool option is read, and nothing is written", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy()
  dir <- file.path(photos, "site_c")
  file.copy(file.path(dir, "photo.png"), file.path(dir, "-Comment=written"))
  file.copy(file.path(dir, "photo.png"), file.path(dir, "#hidden.png"))
  before <- tools::md5sum(file.path(dir, "photo.png"))
  withr::local_dir(dir)
  x <- flk_index_read(c("-Comment=written", "#hidden.png", "photo.png"))
  expect_identical(unname(tools::md5sum("photo.png")), unname(before))
  expect_false(file.exists("photo.png_original"))
  expect_identical(x$time_local, rep("2021-06-07T08:09:10", 3))
  expect_true(all(is.na(x$problem)))
})

test_that("both readers report a void fix and a missing hemisphere the same way", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy()
  jpg <- file.path(photos, "site_a", "IMG_0001.JPG")
  heic <- file.path(photos, "site_c", "photo.heic")
  void <- c(file.path(photos, "void.jpg"), file.path(photos, "void.heic"))
  file.copy(c(jpg, heic), void)
  for (f in void) exiftool_edit(f, "-GPSStatus#=V")
  nohemi <- c(file.path(photos, "nohemi.jpg"), file.path(photos, "nohemi.heic"))
  file.copy(c(jpg, heic), nohemi)
  for (f in nohemi) exiftool_edit(f, c("-GPSLatitudeRef=", "-GPSLongitudeRef="))
  x <- flk_index_read(c(void, nohemi))
  v <- x[match(void, x$path), ]
  expect_true(all(is.na(v$gps_lat) & is.na(v$gps_lon)))
  expect_true(all(grepl("marked void", v$problem)))
  h <- x[match(nohemi, x$path), ]
  expect_true(all(is.na(h$gps_lat) & is.na(h$gps_lon)))
  expect_true(all(grepl("no hemisphere", h$problem)))
})

test_that("an offset written inside the time is used, not dropped", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy()
  png <- file.path(photos, "site_c", "photo.png")
  exiftool_edit(png, c("-all=", "-XMP-exif:DateTimeOriginal=2021:06:07 08:09:10-07:00"))
  x <- flk_index_read(png)
  expect_identical(x$time_local, "2021-06-07T08:09:10")
  expect_identical(x$time_offset, "-07:00")
  expect_identical(x$time, as.POSIXct("2021-06-07 15:09:10", tz = "UTC"))
})

test_that("a time string's own offset, subseconds and Z are parsed; other text is refused", {
  t <- exif_time_local(c(
    "2021:06:07 08:09:10-07:00", "2021:06:07 08:09:10.35+05:30", "2021:06:07 08:09:10Z",
    "2021:06:07 08:09:10", "2021:06:07 08:09:10 PST", "2021:06:07 08:09:10-0700"
  ))
  expect_identical(t$value, c(rep("2021-06-07T08:09:10", 4), NA, NA))
  expect_identical(t$offset, c("-07:00", "+05:30", "+00:00", NA, NA, NA))
  expect_true(all(is.na(t$problem[1:4])))
  expect_true(all(grepl("not a date", t$problem[5:6])))
})

test_that("EXIF's offset is not paired with a time from another group", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  png <- file.path(photos_copy(), "site_c", "photo.png")
  # OffsetTimeOriginal (+05:30) stays; the EXIF time it belongs to goes; XMP's time has its own.
  exiftool_edit(png, c("-XMP-exif:DateTimeOriginal=2021:06:07 08:09:10-07:00", "-ExifIFD:DateTimeOriginal="))
  x <- flk_index_read(png)
  expect_identical(x$time_offset, "-07:00")
  expect_identical(x$time, as.POSIXct("2021-06-07 15:09:10", tz = "UTC"))
})

test_that("a time whose own offset differs from OffsetTimeOriginal gives no instant", {
  png <- file.path(photos_copy(), "site_c", "photo.png")
  local_mocked_bindings(
    exiftool_available = function() TRUE,
    exiftool_run = function(paths, tags) {
      data.frame(
        SourceFile = paths,
        `ExifIFD:DateTimeOriginal` = "2021:06:07 08:09:10-07:00",
        `ExifIFD:OffsetTimeOriginal` = "+05:30",
        stringsAsFactors = FALSE, check.names = FALSE
      )
    }
  )
  x <- flk_index_read(png)
  expect_true(is.na(x$time_offset))
  expect_true(is.na(x$time))
  expect_match(x$problem, "differ")
})

test_that("an unreadable offset inside a time is a problem, not dropped", {
  png <- file.path(photos_copy(), "site_c", "photo.png")
  local_mocked_bindings(
    exiftool_available = function() TRUE,
    exiftool_run = function(paths, tags) {
      data.frame(SourceFile = paths, `XMP-exif:DateTimeOriginal` = "2021:06:07 08:09:10+25:00",
                 stringsAsFactors = FALSE, check.names = FALSE)
    }
  )
  x <- flk_index_read(png)
  expect_identical(x$time_local, "2021-06-07T08:09:10")
  expect_true(is.na(x$time_offset))
  expect_match(x$problem, "offset is not readable")
})

test_that("a number-like make and model stay as written", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  png <- file.path(photos_copy(), "site_c", "photo.png")
  exiftool_edit(png, c("-IFD0:Make=007", "-IFD0:Model=1.10"))
  expect_identical(flk_index_read(png)$camera, "007 1.10")
})

test_that("a video's position and creation time are read through ExifTool", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  ffmpeg <- Sys.which("ffmpeg")
  skip_if_not(nzchar(ffmpeg), "ffmpeg is not installed")
  mov <- file.path(withr::local_tempdir(), "clip.mov")
  res <- suppressWarnings(system2(ffmpeg, shQuote(c(
    "-loglevel", "error", "-f", "lavfi", "-i", "color=c=gray:s=16x16:d=0.1", "-pix_fmt", "yuv420p", mov
  )), stdout = TRUE, stderr = TRUE))
  skip_if_not(file.exists(mov), "ffmpeg could not write a test video")
  exiftool_edit(mov, c("-Keys:GPSCoordinates=49.1, -123.2", "-Keys:CreationDate=2024:07:14 10:32:05-07:00"))
  x <- flk_index_read(mov)
  expect_identical(x$media_type, "video/quicktime")
  expect_equal(x$gps_lat, 49.1, tolerance = 1e-6)
  expect_equal(x$gps_lon, -123.2, tolerance = 1e-6)
  expect_identical(x$time_local, "2024-07-14T10:32:05")
  expect_identical(x$time_offset, "-07:00")
})

test_that("a path whose ExifTool argument would hold a line break is refused", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  odd <- file.path(dir, "a\nb")
  dir.create(odd)
  file.copy(system.file("testdata", "photos", "site_c", "photo.png", package = "flick"), odd)
  withr::local_dir(odd)
  local_mocked_bindings(exiftool_run = function(paths, tags) stop("should not be called"))
  out <- exiftool_meta("photo.png")
  expect_match(out$problem, "line break")
})

test_that("a symbolic link to a directory is not followed, and is reported", {
  skip_on_os("windows")
  photos <- photos_copy()
  file.symlink("..", file.path(photos, "site_c", "up"))
  cnd <- expect_warning(x <- flk_index_read(file.path(photos, "site_c")), class = "flick_unlisted")
  expect_identical(cnd$paths, file.path(photos, "site_c", "up"))
  expect_identical(nrow(x), 2L)
})

test_that("a symbolic link to a file is read through, and says where it leads", {
  skip_on_os("windows")
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0002.JPG")
  # One link names its target relative to its own folder, one absolutely; both are kept as
  # the link holds them, not resolved.
  rel <- file.path(photos, "site_b", "relative.jpg")
  abs <- file.path(photos, "site_b", "absolute.jpg")
  stopifnot(file.symlink("../site_a/IMG_0002.JPG", rel), file.symlink(src, abs))
  x <- flk_index_read(photos)
  expect_identical(row_of(x, "/relative.jpg")$symlink, "../site_a/IMG_0002.JPG")
  expect_identical(row_of(x, "/absolute.jpg")$symlink, src)
  target <- row_of(x, "site_a/IMG_0002.JPG")
  for (link in c("/relative.jpg", "/absolute.jpg")) {
    row <- row_of(x, link)
    expect_identical(row$checksum, target$checksum, info = link)
    expect_identical(row$size, target$size, info = link)
    expect_identical(row$time_local, target$time_local, info = link)
  }
  expect_true(all(is.na(x$symlink[!basename(x$path) %in% c("relative.jpg", "absolute.jpg")])))
  # A link given by path, which no listing walks, says so too.
  expect_identical(flk_index_read(rel)$symlink, "../site_a/IMG_0002.JPG")
  expect_true(is.na(flk_index_read(src)$symlink))
})

test_that("a symbolic link that leads to no file is a row that says so", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  stopifnot(file.symlink("gone.jpg", file.path(dir, "dangling.jpg")))
  x <- flk_index_read(dir)
  expect_identical(x$path, file.path(dir, "dangling.jpg"))
  expect_identical(x$symlink, "gone.jpg")
  expect_true(is.na(x$checksum))
  expect_identical(x$problem, "the symbolic link cannot be followed: its target is gone or cannot be reached")
  expect_identical(flk_index_read(file.path(dir, "dangling.jpg"))$problem, x$problem)
})

test_that("a link into a folder that cannot be searched is not called broken", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root searches any folder")
  photos <- photos_copy()
  link <- file.path(photos, "site_b", "linked.jpg")
  stopifnot(file.symlink(file.path(photos, "site_a", "IMG_0002.JPG"), link))
  Sys.chmod(file.path(photos, "site_a"), "000")
  withr::defer(Sys.chmod(file.path(photos, "site_a"), "755"))
  x <- flk_index_read(link)
  expect_match(x$problem, "cannot be reached")
  expect_true(is.na(x$checksum))
})

test_that("a chain of links is followed, and a loop is a row that says so", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  file.copy(system.file("testdata", "photos", "site_c", "photo.png", package = "flick"), dir)
  stopifnot(
    file.symlink("photo.png", file.path(dir, "one.png")),
    file.symlink("one.png", file.path(dir, "two.png")),
    file.symlink("loop.png", file.path(dir, "loop.png"))
  )
  x <- flk_index_read(dir)
  expect_identical(row_of(x, "/two.png")$symlink, "one.png")
  expect_identical(row_of(x, "/two.png")$checksum, row_of(x, "/photo.png")$checksum)
  expect_match(row_of(x, "/loop.png")$problem, "cannot be followed")
})

test_that("a FIFO given by path is not read either", {
  skip_on_os("windows")
  mkfifo <- Sys.which("mkfifo")
  skip_if_not(nzchar(mkfifo), "mkfifo is not available")
  dir <- withr::local_tempdir()
  system2(mkfifo, shQuote(file.path(dir, "pipe.jpg")))
  skip_if_not(file.exists(file.path(dir, "pipe.jpg")), "mkfifo did not make a FIFO")
  x <- flk_index_read(file.path(dir, "pipe.jpg"))
  expect_identical(x$problem, "it is a FIFO, not a file")
  expect_true(is.na(x$checksum))
})

test_that("a link to a FIFO is not read, so it cannot block", {
  skip_on_os("windows")
  mkfifo <- Sys.which("mkfifo")
  skip_if_not(nzchar(mkfifo), "mkfifo is not available")
  dir <- withr::local_tempdir()
  system2(mkfifo, shQuote(file.path(dir, "pipe")))
  skip_if_not(file.exists(file.path(dir, "pipe")), "mkfifo did not make a FIFO")
  stopifnot(file.symlink("pipe", file.path(dir, "pipe.jpg")))
  x <- flk_index_read(dir)
  expect_identical(basename(x$path), "pipe.jpg")
  expect_identical(x$problem, "the symbolic link leads to a FIFO, not a file")
})

test_that("a file given in a folder that cannot be searched is refused as not found", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root searches any folder")
  photos <- photos_copy()
  closed <- file.path(photos, "site_a")
  Sys.chmod(closed, "000")
  withr::defer(Sys.chmod(closed, "755"))
  expect_error(flk_index_read(file.path(closed, "IMG_0002.JPG")), class = "flick_error_path")
})

test_that("a file gone before ExifTool reads it does not cost the others", {
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  dir <- file.path(photos_copy(), "site_c")
  out <- exiftool_meta(file.path(dir, c("photo.png", "gone.png")))
  expect_identical(out$datetime[1], "2021:06:07 08:09:10")
  expect_identical(out$problem[2], "the file is gone")
})

test_that("the GPS checks are one helper", {
  p <- gps_finish(c(91, 10, 10, 10, 10), c(0, NA, 20, 20, 20), c(NA, NA, "V", NA, "A"),
                  c(TRUE, TRUE, TRUE, FALSE, TRUE))
  expect_identical(p$lat, c(NA, NA, NA, NA, 10))
  expect_match(p$problem[1], "out of range")
  expect_match(p$problem[2], "incomplete")
  expect_match(p$problem[3], "void")
  expect_match(p$problem[4], "no hemisphere")
  expect_true(is.na(p$problem[5]))
})

test_that("a path holding a line break is not handed to ExifTool", {
  local_mocked_bindings(exiftool_run = function(paths, tags) stop("should not be called"))
  out <- exiftool_meta("a\nb.png")
  expect_match(out$problem, "line break")
})

test_that("a blank placeholder in one group does not hide a value in another", {
  png <- file.path(photos_copy(), "site_c", "photo.png")
  local_mocked_bindings(
    exiftool_available = function() TRUE,
    exiftool_run = function(paths, tags) {
      data.frame(
        SourceFile = paths,
        `ExifIFD:DateTimeOriginal` = "0000:00:00 00:00:00",
        `ExifIFD:OffsetTimeOriginal` = "+02:00",
        `XMP-exif:DateTimeOriginal` = "2021:06:07 08:09:10-07:00",
        `IFD0:Make` = "   ", `XMP-tiff:Make` = "Real",
        stringsAsFactors = FALSE, check.names = FALSE
      )
    }
  )
  x <- flk_index_read(png)
  expect_identical(x$time_local, "2021-06-07T08:09:10")
  expect_identical(x$time_offset, "-07:00")
  expect_identical(x$camera, "Real")
})

test_that("orientation is IFD0's, never the thumbnail's, and not given for HEIF", {
  png <- file.path(photos_copy(), "site_c", "photo.png")
  local_mocked_bindings(
    exiftool_available = function() TRUE,
    exiftool_run = function(paths, tags) {
      data.frame(SourceFile = paths, `IFD1:Orientation` = "6",
                 stringsAsFactors = FALSE, check.names = FALSE)
    }
  )
  expect_true(is.na(flk_index_read(png)$orientation))
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  local_mocked_bindings(exiftool_run = function(paths, tags) {
    data.frame(SourceFile = paths, `IFD0:Orientation` = "6", stringsAsFactors = FALSE, check.names = FALSE)
  })
  heic <- file.path(photos_copy(), "site_c", "photo.heic")
  expect_true(is.na(flk_index_read(heic)$orientation))
})

test_that("a backslash in a file name is not a separator off Windows", {
  skip_on_os("windows")
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy()
  dir <- file.path(photos, "site_c")
  dir.create(file.path(dir, "a"))
  file.copy(file.path(dir, "photo.png"), file.path(dir, "a", "b.png"))
  file.copy(file.path(dir, "photo.heic"), file.path(dir, "a\\b.png"))
  exiftool_edit(file.path(dir, "a", "b.png"), "-IFD0:Model=Slash")
  x <- flk_index_read(c(file.path(dir, "a", "b.png"), file.path(dir, "a\\b.png")))
  expect_identical(x$camera[x$path == file.path(dir, "a", "b.png")], "Example Slash")
  expect_identical(x$camera[x$path == file.path(dir, "a\\b.png")], "Apple iPhone 15")
})

test_that("a value ExifTool returns as base64 is decoded", {
  png <- file.path(photos_copy(), "site_c", "photo.png")
  local_mocked_bindings(
    exiftool_available = function() TRUE,
    exiftool_run = function(paths, tags) {
      # "Caf\xe9" in Latin-1, as ExifTool sends bytes that are not UTF-8.
      data.frame(SourceFile = paths, `IFD0:Make` = "base64:Q2Fm6Q==",
                 stringsAsFactors = FALSE, check.names = FALSE)
    }
  )
  # Bytes compared: the literal is marked UTF-8, the row holds the same bytes as "unknown".
  expect_identical(charToRaw(flk_index_read(png)$camera), charToRaw(enc2utf8("Caf\u00e9")))
})

test_that("a directory that can be listed but not searched is reported, not an error", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root searches any directory")
  photos <- photos_copy()
  closed <- file.path(photos, "site_a")
  dir.create(file.path(closed, "deeper"))
  Sys.chmod(closed, "644") # r--: its names can be read, its entries not stat'ed
  withr::defer(Sys.chmod(closed, "755"))
  cnd <- expect_warning(x <- flk_index_read(photos), class = "flick_unlisted")
  expect_identical(cnd$paths, closed)
  expect_identical(nrow(x), 10L)
})

test_that("a FIFO is not read as a photo", {
  skip_on_os("windows")
  mkfifo <- Sys.which("mkfifo")
  skip_if_not(nzchar(mkfifo), "mkfifo is not available")
  dir <- withr::local_tempdir()
  file.copy(system.file("testdata", "photos", "site_c", "photo.png", package = "flick"), dir)
  system2(mkfifo, shQuote(file.path(dir, "pipe.png")))
  skip_if_not(file.exists(file.path(dir, "pipe.png")), "mkfifo did not make a FIFO")
  x <- flk_index_read(dir)
  expect_identical(basename(x$path), "photo.png")
})

test_that("a non-ASCII path, as base R lists it, is read like any other", {
  skip_if_not_utf8()
  photos <- photos_copy()
  dir <- file.path(photos, "site_a")
  name <- paste0(e_acute, ".jpg")
  file.copy(file.path(dir, "IMG_0001.JPG"), file.path(dir, name))
  listed <- list.files(dir, full.names = TRUE)
  skip_if_not(Encoding(listed[basename(listed) == name]) == "unknown", "list.files() marks names here")
  # The non-ASCII name first, as `list.files()` orders it in most locales (testthat collates
  # in C, which puts it last, where the sort does not refuse it).
  listed <- listed[order(basename(listed) != name)]
  x <- flk_index_read(listed)
  expect_identical(x, flk_index_read(dir))
  r <- x[basename(x$path) == name, ]
  expect_identical(nrow(r), 1L)
  expect_identical(r$checksum, row_of(x, "/IMG_0001.JPG")$checksum)
  expect_true(is.na(r$problem))
})

test_that("a non-ASCII path or folder marked unknown is read, whatever marked it", {
  skip_if_not_utf8()
  photos <- photos_copy()
  dir <- file.path(photos, paste0("site_", e_acute))
  dir.create(dir)
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(dir, paste0(e_acute, ".jpg")))
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(dir, "IMG_0002.JPG"))
  by_file <- flk_index_read(as_unknown(file.path(dir, c(paste0(e_acute, ".jpg"), "IMG_0002.JPG"))))
  by_dir <- flk_index_read(as_unknown(dir))
  expect_identical(by_file, by_dir)
  expect_identical(nrow(by_dir), 2L)
  expect_false(anyNA(by_dir$checksum))
})

test_that("a folder given with a trailing slash lists a non-ASCII name it holds", {
  skip_if_not_utf8()
  # The folder holds only the non-ASCII name, so it is first in the sort (see as_unknown()).
  dir <- withr::local_tempdir()
  file.copy(file.path(photos_copy(), "site_a", "IMG_0001.JPG"), file.path(dir, paste0(e_acute, ".jpg")))
  x <- flk_index_read(paste0(dir, "/"))
  expect_identical(x$path, paste0(dir, "/", e_acute, ".jpg"))
  expect_false(is.na(x$checksum))
})

test_that("outside a UTF-8 locale, a non-ASCII file path comes back as given", {
  # The name is passed as bytes ("unknown"), so the copy also works in a session started in C.
  dir <- withr::local_tempdir()
  path <- as_unknown(file.path(dir, paste0(e_acute, ".jpg")))
  file.copy(file.path(photos_copy(), "site_a", "IMG_0001.JPG"), path)
  withr::local_locale(c(LC_CTYPE = "C"))
  x <- flk_index_read(path)
  expect_identical(lapply(x$path, charToRaw), lapply(path, charToRaw))
  expect_false(is.na(x$checksum))
})

test_that("a non-ASCII HEIC path marked unknown reaches ExifTool", {
  skip_if_not_utf8()
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  photos <- photos_copy()
  dir <- file.path(photos, "site_c")
  file.copy(file.path(dir, "photo.heic"), file.path(dir, paste0(e_acute, ".heic")))
  x <- flk_index_read(as_unknown(file.path(dir, c(paste0(e_acute, ".heic"), "photo.heic"))))
  heic <- x[basename(x$path) == paste0(e_acute, ".heic"), ]
  expect_identical(heic$media_type, "image/heic")
  expect_identical(heic$camera, "Apple iPhone 15")
  expect_true(is.na(heic$problem))
})

# In a C or POSIX locale (a job started with no `LANG`), a non-ASCII name is read the same as
# in a UTF-8 one (#17). Each path is made before the locale changes, and passed as base R
# lists it ("unknown"), so the bytes are the name on disk.

test_that("in a C locale, a non-ASCII folder is listed and its names keep their bytes", {
  skip_on_os("windows")
  photos <- photos_copy()
  dir <- as_unknown(file.path(photos, paste0("site_", e_acute)))
  dir.create(dir)
  name <- as_unknown(paste0(e_acute, ".jpg"))
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(dir, name))
  in_utf8 <- flk_index_read(photos)
  local_c_locale()
  expect_no_warning(x <- flk_index_read(dir))
  expect_identical(lapply(x$path, charToRaw), list(charToRaw(file.path(dir, name))))
  expect_false(is.na(x$checksum))
  # The whole tree reads as it does in a UTF-8 locale.
  expect_identical(lapply(flk_index_read(photos)$path, charToRaw), lapply(in_utf8$path, charToRaw))
})

test_that("in a C locale, a non-ASCII link is a link, not a copy", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  src <- file.path(dir, "IMG_0002.JPG")
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), src)
  link <- as_unknown(file.path(dir, paste0("l", e_acute, ".jpg")))
  stopifnot(file.symlink("IMG_0002.JPG", link))
  local_c_locale()
  x <- flk_index_read(dir)
  r <- x[vapply(x$path, function(p) identical(charToRaw(p), charToRaw(link)), logical(1)), ]
  expect_identical(nrow(r), 1L)
  expect_identical(r$symlink, "IMG_0002.JPG")
  expect_identical(r$checksum, row_of(x, "/IMG_0002.JPG")$checksum)
  expect_identical(nrow(flk_check_duplicates(x)), 0L)
})

test_that("in a C locale, a link with a non-ASCII target is followed", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  name <- as_unknown(paste0(e_acute, ".jpg"))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), file.path(dir, name))
  stopifnot(file.symlink(name, file.path(dir, "link.jpg")))
  local_c_locale()
  r <- flk_index_read(file.path(dir, "link.jpg"))
  expect_identical(charToRaw(r$symlink), charToRaw(name))
  expect_false(is.na(r$checksum))
  expect_true(is.na(r$problem))
})

test_that("in a C locale, a non-ASCII FIFO is not read, listed or given by path", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  fifo <- as_unknown(file.path(dir, paste0("p", e_acute, ".jpg")))
  fifo_make(fifo)
  local_c_locale()
  expect_identical(nrow(flk_index_read(dir)), 0L)
  x <- flk_index_read(fifo)
  expect_identical(x$problem, "it is a FIFO, not a file")
  expect_true(is.na(x$checksum))
})

test_that("in a C locale, a link to a non-ASCII folder is reported with its bytes", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  dir.create(file.path(dir, "real"))
  link <- as_unknown(file.path(dir, paste0("l", e_acute)))
  stopifnot(file.symlink("real", link))
  local_c_locale()
  cnd <- expect_warning(flk_index_read(dir), class = "flick_unlisted")
  expect_identical(lapply(cnd$paths, charToRaw), list(charToRaw(link)))
})

test_that("in a C locale, `contains` written in UTF-8 finds a non-ASCII name", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  name <- as_unknown(paste0("site_", e_acute, ".jpg"))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), file.path(dir, name))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), file.path(dir, "other.jpg"))
  local_c_locale()
  x <- flk_index_read(dir, contains = e_acute)
  expect_identical(lapply(x$path, charToRaw), list(charToRaw(file.path(dir, name))))
})

test_that("in a C locale, a missing non-ASCII path is refused with its class and no warning", {
  dir <- withr::local_tempdir()
  gone <- as_unknown(file.path(dir, paste0(e_acute, ".jpg")))
  local_c_locale()
  cnd <- expect_no_warning(expect_error(flk_index_read(gone), class = "flick_error_path"))
  expect_identical(lapply(cnd$paths, charToRaw), list(charToRaw(gone)))
})

test_that("in a C locale, a non-ASCII HEIC reaches ExifTool", {
  skip_on_os("windows")
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  dir <- withr::local_tempdir()
  name <- as_unknown(paste0(e_acute, ".heic"))
  file.copy(system.file("testdata", "photos", "site_c", "photo.heic", package = "flick"), file.path(dir, name))
  local_c_locale()
  x <- flk_index_read(dir)
  expect_identical(lapply(x$path, charToRaw), list(charToRaw(file.path(dir, name))))
  expect_identical(x$media_type, "image/heic")
  expect_identical(x$camera, "Apple iPhone 15")
  expect_true(is.na(x$problem))
})

test_that("in a C locale, a path marked UTF-8 is read as its bytes", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  folder <- file.path(dir, paste0("d", e_acute)) # marked UTF-8, as fs or a script gives it
  dir.create(as_unknown(folder))
  img <- system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick")
  file.copy(img, as_unknown(file.path(folder, "a.jpg")))
  stopifnot(file.symlink("a.jpg", as_unknown(file.path(folder, "l.jpg"))))
  local_c_locale()
  expect_no_warning(x <- flk_index_read(folder))
  expect_identical(nrow(x), 2L)
  expect_false(anyNA(x$checksum))
  expect_identical(row_of(x, "/l.jpg")$symlink, "a.jpg")
  expect_identical(flk_index_read(file.path(folder, "l.jpg"))$symlink, "a.jpg")
})

test_that("a file name that is not valid UTF-8 is listed and read", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  path <- file.path(dir, name_not_utf8())
  img <- system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick")
  made <- suppressWarnings(file.copy(img, path))
  skip_if_not(isTRUE(made) && length(list.files(dir)) == 1L, "the file system refuses a name that is not valid UTF-8")
  expect_no_warning(x <- flk_index_read(dir))
  expect_identical(lapply(x$path, charToRaw), list(charToRaw(path)))
  expect_false(is.na(x$checksum))
  local_c_locale()
  expect_identical(lapply(flk_index_read(dir)$path, charToRaw), list(charToRaw(path)))
})

test_that("an entry gone between the listing and its type does not close the folder", {
  dir <- withr::local_tempdir()
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), dir)
  real_list <- list.files
  local_mocked_bindings(list.files = function(...) c(real_list(...), "gone.jpg"), .package = "base")
  expect_no_warning(x <- flk_index_read(dir))
  expect_identical(basename(x$path), "IMG_0002.JPG")
})

# A socket or a device answers yes to `dir.exists()`; what it is comes from the type of the
# path once every link is followed (#14).

test_that("a socket given by path, or reached through links, is a row that says so", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  sock <- socket_make(dir)
  stopifnot(
    file.symlink("sock", file.path(dir, "one.jpg")),
    file.symlink("one.jpg", file.path(dir, "two.jpg"))
  )
  expect_no_warning(x <- flk_index_read(sock))
  expect_identical(x$problem, "it is a socket, not a file")
  expect_true(is.na(x$checksum))
  expect_no_warning(y <- flk_index_read(dir))
  # The socket itself, listed in the folder, is not a row; the links to it are.
  expect_identical(basename(y$path), c("one.jpg", "two.jpg"))
  expect_identical(y$problem, rep("the symbolic link leads to a socket, not a file", 2))
})

test_that("a link to a link to a folder is reported, not read", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  dir.create(file.path(dir, "real"))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), file.path(dir, "real"))
  stopifnot(file.symlink("real", file.path(dir, "one")), file.symlink("one", file.path(dir, "two")))
  cnd <- expect_warning(x <- flk_index_read(dir), class = "flick_unlisted")
  expect_identical(sort(basename(cnd$paths)), c("one", "two"))
  expect_identical(basename(x$path), "IMG_0002.JPG")
})

test_that("a block device given by path is a row, not a folder", {
  skip_on_os("windows")
  devs <- tryCatch(fs::dir_info("/dev", type = "block_device", fail = FALSE)$path, error = function(e) character())
  skip_if(!length(devs), "no block device is listed")
  expect_no_warning(x <- flk_index_read(as.character(devs[[1]])))
  expect_identical(x$problem, "it is a block device, not a file")
})

test_that("an empty folder, or one holding only hidden files, given with a trailing slash is no rows", {
  dir <- withr::local_tempdir()
  expect_identical(nrow(flk_index_read(paste0(dir, "/"))), 0L)
  file.create(file.path(dir, ".hidden.jpg"))
  expect_identical(nrow(flk_index_read(paste0(dir, "/"))), 0L)
})

test_that("`contains` written in Latin-1 finds a name written in UTF-8", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  name <- as_unknown(paste0("s", e_acute, ".jpg"))
  file.copy(system.file("testdata", "photos", "site_a", "IMG_0002.JPG", package = "flick"), file.path(dir, name))
  expect_identical(nrow(flk_index_read(dir, contains = as_latin1(e_acute))), 1L)
})

test_that("an absolute path that is not valid UTF-8 is handed to ExifTool as it is", {
  p <- file.path("/tmp", name_not_utf8())
  expect_no_warning(arg <- flick:::exiftool_arg(p))
  expect_identical(charToRaw(arg), charToRaw(p))
})

test_that("a make the model repeats in another case is dropped in every locale", {
  make <- as_unknown(paste0("É", "cole")) # E-acute, as a JPEG's bytes are read
  model <- as_unknown(paste0(e_acute, "cole Z"))
  in_utf8 <- flick:::exif_camera(make, model)
  local_c_locale()
  expect_identical(charToRaw(flick:::exif_camera(make, model)), charToRaw(in_utf8))
  expect_identical(charToRaw(in_utf8), charToRaw(model))
})

test_that("a camera name and a problem joined from two marks keep their bytes in every locale", {
  make <- as_unknown(paste0("Mak", e_acute)) # as the JPEG reader reads valid UTF-8
  model <- enc2utf8(paste0("Mod", e_acute)) # as it converts Latin-1
  in_utf8 <- flick:::exif_camera(make, model)
  local_c_locale()
  expect_identical(charToRaw(flick:::exif_camera(make, model)), charToRaw(in_utf8))
})
