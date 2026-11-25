# flk_derive_resize() writes a resized, or converted, copy of each photo. The old code forced
# every photo to one fixed size (`1036.8x777.6!`), squashing a portrait; wrote to the root of the
# disk when no folder was given; looked in one directory only; stopped at the first file that
# failed, with no result per file; and could not tell a copy from its original
# (research/boundary.md). Here a photo keeps its shape, a folder is required, one bad photo is a
# row, and every copy's row carries the checksum of the photo it was made from.

test_that("a portrait photo keeps its shape", {
  s <- derive_setup(magick = TRUE)
  # Stored 32 x 24 with EXIF orientation 6: viewed, it is 24 wide and 32 tall.
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_resize(x, s$to, 16)
  expect_identical(y$status, "copied")
  expect_identical(c(y$width, y$height), c(12L, 16L))
  expect_identical(y$orientation, 1L)
  info <- magick::image_info(magick::image_read(y$path))
  expect_identical(c(info$width, info$height), c(12L, 16L))
})

test_that("a box keeps the shape unless asked not to", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_a/IMG_0002.JPG") # 24 x 18
  y <- flk_derive_resize(x, s$to, c(16, 16))
  expect_identical(c(y$width, y$height), c(16L, 12L))
  y <- flk_derive_resize(x, s$to, c(12, 100), overwrite = TRUE)
  expect_identical(c(y$width, y$height), c(12L, 9L))
  y <- flk_derive_resize(x, s$to, c(10, 10), keep_shape = FALSE, overwrite = TRUE)
  expect_identical(c(y$width, y$height), c(10L, 10L))
})

test_that("a photo is never enlarged unless asked", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_a/IMG_0002.JPG") # 24 x 18
  y <- flk_derive_resize(x, s$to, 100)
  expect_identical(c(y$width, y$height), c(24L, 18L))
  y <- flk_derive_resize(x, s$to, 100, enlarge = TRUE, overwrite = TRUE)
  expect_identical(c(y$width, y$height), c(100L, 75L))
})

test_that("a copy's row carries the checksum of its original, and its metadata", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_resize(x, s$to, 16)
  expect_identical(y$derived_from, x$checksum)
  expect_identical(y$from, x$path)
  expect_identical(y$checksum, digest::digest(y$path, algo = "sha256", file = TRUE))
  expect_identical(y$time_local, x$time_local)
  expect_identical(y$time_offset, x$time_offset)
  expect_equal(c(y$gps_lat, y$gps_lon), c(x$gps_lat, x$gps_lon))
  expect_identical(y$camera, x$camera)
  # The copy keeps its original's name; the checksum tells them apart.
  expect_identical(basename(y$path), basename(x$path))
})

test_that("format converts, and the copy is named for it", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y <- flk_derive_resize(x, s$to, 16, format = "png")
  expect_identical(y$status, "copied")
  expect_identical(basename(y$path), "IMG_0002.png")
  expect_identical(y$media_type, "image/png")
  # With no format a photo keeps its own, whatever its name says.
  y <- flk_derive_resize(row_of(s$x, "site_b/png_named.jpg"), s$to, 8)
  expect_identical(basename(y$path), "png_named.jpg")
  expect_identical(y$media_type, "image/png")
  skip_if_not(magick_heic(), "magick cannot read and write HEIC here")
  y <- flk_derive_resize(row_of(s$x, "site_c/photo.heic"), s$to, 32, format = "jpg")
  expect_identical(basename(y$path), "photo.jpg")
  expect_identical(y$media_type, "image/jpeg")
  expect_identical(c(y$width, y$height), c(32L, 24L))
})

test_that("a conversion that drops the metadata has it carried back by ExifTool", {
  s <- derive_setup(magick = TRUE)
  skip_if_not(exiftool_here(), "ExifTool and exiftoolr are not installed")
  # magick keeps no EXIF making a HEIC a JPEG, and drops a PNG's eXIf chunk.
  cases <- list(
    list("site_c/photo.png", NULL), list("site_c/photo.png", "jpeg"), list("/photos/site_a/IMG_0001.JPG", "png")
  )
  if (magick_heic()) cases <- c(cases, list(list("site_c/photo.heic", "jpeg"), list("site_c/photo.heic", NULL)))
  for (case in cases) {
    x <- row_of(s$x, case[[1]])
    to <- withr::local_tempdir()
    y <- flk_derive_resize(x, to, 8, format = case[[2]])
    info <- paste(case[[1]], "to", if (is.null(case[[2]])) "its own format" else case[[2]])
    expect_identical(y$status, "copied", info = info)
    expect_identical(y$time_local, x$time_local, info = info)
    expect_identical(y$time_offset, x$time_offset, info = info)
    expect_equal(c(y$gps_lat, y$gps_lon), c(x$gps_lat, x$gps_lon), info = info)
    expect_identical(y$camera, x$camera, info = info)
    expect_true(is.na(y$detail), info = info)
    expect_identical(y$checksum, digest::digest(y$path, algo = "sha256", file = TRUE), info = info)
  }
})

test_that("metadata held only in XMP reaches a JPEG copy's EXIF, so the copy indexes as the photo", {
  s <- derive_setup(magick = TRUE, exiftool = TRUE)
  f <- file.path(s$photos, "site_c", "photo.png")
  exiftool_edit(f, c(
    "-all=", "-XMP-exif:DateTimeOriginal=2021:06:07 08:09:10+05:30", "-XMP-exif:GPSLatitude=-33.85",
    "-XMP-exif:GPSLongitude=151.2", "-XMP-tiff:Make=Example", "-XMP-tiff:Model=Camera"
  ))
  x <- flk_index_read(f)
  expect_identical(x$time_offset, "+05:30")
  y <- flk_derive_resize(x, s$to, 8, format = "jpeg")
  expect_identical(y$status, "copied")
  expect_true(is.na(y$detail))
  expect_identical(y$time_local, x$time_local)
  expect_identical(y$time_offset, x$time_offset)
  expect_equal(c(y$gps_lat, y$gps_lon), c(x$gps_lat, x$gps_lon))
  expect_identical(y$camera, x$camera)
})

test_that("a carried copy never gains a time offset its photo's row does not give", {
  s <- derive_setup(magick = TRUE, exiftool = TRUE)
  f <- file.path(s$photos, "site_c", "photo.png")
  # A time in XMP with no offset, and a stray EXIF offset the reader does not pair with it.
  exiftool_edit(f, c("-all=", "-XMP-exif:DateTimeOriginal=2021:06:07 08:09:10", "-EXIF:OffsetTimeOriginal=+05:00"))
  x <- flk_index_read(f)
  expect_true(is.na(x$time_offset))
  for (format in c("jpeg", "tiff")) {
    y <- flk_derive_resize(x, withr::local_tempdir(), 8, format = format)
    expect_identical(y$time_local, x$time_local, info = format)
    expect_true(is.na(y$time_offset), info = format)
    expect_true(is.na(y$time), info = format)
  }
})

test_that("a row's time offset that is not one is refused, not written into the copy", {
  s <- derive_setup(magick = TRUE, exiftool = TRUE)
  x <- row_of(s$x, "site_c/photo.png")
  for (bad in c("+99:99", "-o /tmp/x", "+05:00 extra")) {
    x$time_offset <- bad
    y <- flk_derive_resize(x, withr::local_tempdir(), 8)
    expect_identical(y$status, "failed", info = bad)
    expect_match(y$detail, "not a UTC offset", info = bad)
  }
})

test_that("without ExifTool a copy that drops the metadata is made, and says so", {
  s <- derive_setup(magick = TRUE)
  local_mocked_bindings(exiftool_available = function() FALSE)
  # A row saying the photo has a camera its bytes do not hold: the copy cannot carry it.
  x <- row_of(s$x, "site_b/no_exif.jpg")
  x$camera <- "A camera"
  y <- flk_derive_resize(x, s$to, 8)
  expect_identical(y$status, "copied")
  expect_true(file.exists(y$path))
  expect_match(y$detail, "EXIF does not hold the photo's camera")
  expect_match(y$detail, "install ExifTool")
})

test_that("without ExifTool a copy whose metadata cannot be read back is not called lacking it", {
  s <- derive_setup(magick = TRUE)
  local_mocked_bindings(exiftool_available = function() FALSE)
  # magick keeps a JPEG's EXIF in a PNG or WebP copy; without ExifTool flick cannot read it there.
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  for (format in c("png", "webp")) {
    y <- flk_derive_resize(x, withr::local_tempdir(), 8, format = format)
    expect_identical(y$status, "copied", info = format)
    expect_no_match(y$detail, "does not hold", info = format)
    expect_match(y$detail, "could not be checked", info = format)
  }
})

test_that("a second run of a PNG copy writes nothing", {
  s <- derive_setup(magick = TRUE)
  x <- rbind(row_of(s$x, "site_c/photo.png"), row_of(s$x, "site_a/IMG_0002.JPG"))
  y1 <- flk_derive_resize(x, s$to, 8, format = "png")
  expect_identical(y1$status, rep("copied", 2))
  Sys.sleep(1.1)
  y2 <- flk_derive_resize(x, s$to, 8, format = "png")
  expect_identical(y2$status, rep("present", 2))
  expect_identical(y2$checksum, y1$checksum)
})

test_that("quality reaches the encoder", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_c/photo.png")
  lo <- flk_derive_resize(x, file.path(s$to), 30, format = "jpeg", quality = 5)
  hi <- flk_derive_resize(x, s$to, 30, format = "jpeg", quality = 100, overwrite = TRUE)
  expect_lt(lo$size, hi$size)
})

test_that("one unreadable file among good ones: the good ones are copied and the bad one is a row", {
  s <- derive_setup(magick = TRUE)
  y <- flk_derive_resize(s$x, s$to, 8)
  by <- stats::setNames(y$status, sub(paste0(s$photos, "/"), "", y$from, fixed = TRUE))
  bad <- c("site_b/empty.jpg", "site_b/not_an_image.jpg", "site_b/truncated.jpg")
  expect_identical(unname(by[bad]), rep("unreadable", 3))
  expect_match(y$detail[endsWith(y$from, "truncated.jpg")], "magick could not read it")
  # The two IMG_0001.JPG are different photos given one name.
  expect_identical(unname(by[c("site_a/IMG_0001.JPG", "resized/site_a/IMG_0001.JPG")]), rep("name_clash", 2))
  good <- c("site_a/IMG_0002.JPG", "site_b/no_exif.jpg", "site_b/no_offset.jpg", "site_b/png_named.jpg",
            "site_b/site_1(2).v2.JPG", "site_c/photo.png")
  expect_identical(unname(by[good]), rep("copied", length(good)))
  # A HEIC is copied where magick can read and write one; where it cannot, it is a row with a
  # reason, never a stop.
  heic <- unname(by["site_c/photo.heic"])
  if (magick_heic()) expect_identical(heic, "copied") else expect_true(heic %in% c("unreadable", "failed"))
  expect_identical(nrow(y), nrow(s$x))
  expect_true(all(file.exists(y$path[y$status == "copied"])))
})

test_that("a second run writes nothing, and a copy never replaces its original", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y1 <- flk_derive_resize(x, s$to, 16)
  y2 <- flk_derive_resize(x, s$to, 16)
  expect_identical(y2$status, "present")
  expect_identical(y2$checksum, y1$checksum)
  for (overwrite in c(FALSE, TRUE)) {
    y <- flk_derive_resize(x, dirname(x$path), 16, overwrite = overwrite)
    expect_identical(y$status, "exists")
  }
  expect_identical(digest::digest(x$path, algo = "sha256", file = TRUE), x$checksum)
})

test_that("a call with no folder is refused, as are sizes that are not sizes", {
  s <- derive_setup(magick = TRUE)
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  expect_error(flk_derive_resize(x, size = 16), class = "flick_error_to")
  expect_error(flk_derive_resize(x, s$to))
  for (bad in list(0, -1, 1.5, NA, c(1, 2, 3), "16", Inf)) {
    expect_error(flk_derive_resize(x, s$to, bad))
  }
  expect_error(flk_derive_resize(x, s$to, 16, keep_shape = FALSE), class = "flick_error_size")
  expect_error(flk_derive_resize(x, s$to, 16, format = "gif"), class = "flick_error_format")
  expect_error(flk_derive_resize(x, s$to, 16, quality = 0))
})

test_that("magick missing is refused by name", {
  s <- derive_setup(magick = TRUE)
  local_mocked_bindings(pkg_available = function(pkg) pkg != "magick")
  expect_error(flk_derive_resize(s$x, s$to, 16), class = "flick_error_missing")
})
