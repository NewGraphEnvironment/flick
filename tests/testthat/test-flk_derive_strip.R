# flk_derive_strip() writes a copy of each photo with its metadata, or only its position,
# removed. The old function (in a field-reporting package of ours) ran ExifTool's `-all=` on the
# photo itself, overwriting it by default; removed the orientation too, so a portrait showed on
# its side; passed the path to the shell unquoted; and never checked that anything was removed.
# Here the photo is never touched, the orientation and colour profile stay, the copy is read back
# by ExifTool for every group a position can be held in, and a copy that would change nothing is
# not written.

test_that("a copy with its position removed has none when read back, and its pixels are unchanged", {
  s <- derive_setup(exiftool = TRUE)
  skip_if_not_installed("magick")
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_strip(x, s$to, "location")
  expect_identical(y$status, "copied")
  expect_true(is.na(y$gps_lat) && is.na(y$gps_lon))
  expect_false(any(grepl("GPS", tags_of(y$path))))
  expect_identical(y$time_local, x$time_local)
  expect_identical(y$camera, x$camera)
  expect_identical(y$orientation, x$orientation)
  ae <- magick::image_compare_dist(magick::image_read(y$path), magick::image_read(x$path), metric = "AE")
  expect_identical(ae$distortion, 0)
  expect_identical(y$derived_from, x$checksum)
})

test_that("a position held only in XMP is removed too, and the check reads it", {
  s <- derive_setup(exiftool = TRUE)
  f <- file.path(s$photos, "site_a", "IMG_0002.JPG")
  exiftool_edit(f, c("-XMP-exif:GPSLatitude=49.28", "-XMP-exif:GPSLongitude=-123.12"))
  x <- flk_index_read(f)
  # flick's JPEG reader reads EXIF, not XMP: the row shows no position the file holds.
  expect_true(is.na(x$gps_lat))
  expect_true(any(grepl("XMP-exif\\].*GPSLatitude", tags_of(f))))
  y <- flk_derive_strip(x, s$to, "location")
  expect_identical(y$status, "copied")
  expect_false(any(grepl("GPS", tags_of(y$path))))
})

test_that("a position held under another name (IPTC's location fields) is removed and checked", {
  s <- derive_setup(exiftool = TRUE)
  f <- file.path(s$photos, "site_b", "no_exif.jpg")
  exiftool_edit(f, c(
    "-XMP-iptcExt:LocationCreatedGPSLatitude=49.2", "-XMP-iptcExt:LocationCreatedGPSLongitude=-123.1",
    "-XMP-iptcExt:LocationShownGPSLatitude=49.3", "-XMP-iptcExt:LocationCreatedCity=Smithers"
  ))
  y <- flk_derive_strip(flk_index_read(f), s$to, "location")
  expect_identical(y$status, "copied")
  expect_false(any(grepl("GPS", tags_of(y$path))))
  # A place's name is a location too.
  expect_false(any(grepl("LocationCreatedCity", tags_of(y$path))))
})

test_that("a position held under a name without GPS (Darwin Core, a drone's, a device's) is removed", {
  s <- derive_setup(exiftool = TRUE)
  f <- file.path(s$photos, "site_b", "no_exif.jpg")
  exiftool_edit(f, c(
    "-XMP-dwc:DCDecimalLatitude=49.2", "-XMP-dwc:DCDecimalLongitude=-123.1", "-XMP-drone-dji:Latitude=49.2",
    "-XMP-drone-dji:Longitude=-123.1", "-XMP-Device:EarthPosLatitude=49.2"
  ))
  written <- sub(" .*", "", sub("^\\[[^]]*\\] *", "", tags_of(f)))
  expect_true(all(c("DCDecimalLatitude", "Latitude", "EarthPosLatitude") %in% written))
  y <- flk_derive_strip(flk_index_read(f), s$to, "location")
  expect_identical(y$status, "copied")
  expect_false(any(grepl("Latitude|Longitude|GPS", tags_of(y$path))))
})

test_that("every writable tag the check's words reach is one ExifTool counts as a location", {
  s <- derive_setup(exiftool = TRUE)
  # ExifTool's own lists: every tag it can write, and those in its Location group.
  listw <- function(...) {
    out <- strsplit(paste(system2(Sys.which("exiftool"), c("-listw", ...), stdout = TRUE), collapse = " "), "\\s+")[[1]]
    unique(out[nzchar(out)])
  }
  location <- listw("-Location:all")
  expect_gt(length(location), 100)
  reached <- listw()
  reached <- reached[grepl(strip_position_words, reached, ignore.case = TRUE) & !reached %in% strip_not_location]
  expect_gt(length(reached), 50)
  expect_identical(setdiff(reached, location), character())
})

test_that("a location held as a footprint, a tie point or a place's name is removed", {
  s <- derive_setup(exiftool = TRUE, magick = TRUE)
  f <- file.path(s$photos, "site_b", "no_exif.jpg")
  exiftool_edit(f, c(
    "-XMP-dwc:DCFootprintWKT=POINT(-123.1 49.2)", "-XMP-photoshop:City=Smithers", "-IPTC:City=Smithers"
  ))
  tif <- file.path(s$photos, "site_c", "photo.tif")
  magick::image_write(magick::image_read(file.path(s$photos, "site_c", "photo.png")), tif, format = "tiff")
  exiftool_edit(tif, "-ModelTiePoint=0 0 0 500000 5400000 0")
  y <- flk_derive_strip(flk_index_read(c(f, tif)), s$to, "location")
  expect_identical(y$status, c("copied", "copied"))
  for (p in y$path) expect_false(any(grepl("DCFootprintWKT|City|ModelTiePoint", tags_of(p))), info = p)
})

test_that("the check asks a wider question than the deletion, so what it missed is seen", {
  s <- derive_setup(exiftool = TRUE)
  # ExifTool standing in, removing only tags whose names hold GPS.
  local_mocked_bindings(strip_args = function(what) c("-gps:all=", "-*gps*="))
  f <- file.path(s$photos, "site_b", "no_exif.jpg")
  exiftool_edit(f, c("-XMP-dwc:DCDecimalLatitude=49.2", "-XMP-dwc:DCDecimalLongitude=-123.1"))
  y <- flk_derive_strip(flk_index_read(f), s$to, "location")
  expect_identical(y$status, "failed")
  expect_match(y$detail, "DCDecimalLatitude")
})

test_that("a strip that leaves a position is a failed row, and nothing is written", {
  s <- derive_setup(exiftool = TRUE)
  # ExifTool standing in, removing the EXIF position only.
  local_mocked_bindings(strip_args = function(what) c("-gps:all="))
  f <- file.path(s$photos, "site_a", "IMG_0002.JPG")
  exiftool_edit(f, c("-XMP-exif:GPSLatitude=49.28", "-XMP-exif:GPSLongitude=-123.12"))
  y <- flk_derive_strip(flk_index_read(f), s$to, "location")
  expect_identical(y$status, "failed")
  expect_match(y$detail, "location")
  expect_identical(list.files(s$to, all.files = TRUE, no.. = TRUE), character())
})

test_that("removing all metadata keeps the orientation, so a portrait stays a portrait", {
  s <- derive_setup(exiftool = TRUE)
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_strip(x, s$to)
  expect_identical(y$status, "copied")
  expect_true(is.na(y$time_local))
  expect_true(is.na(y$gps_lat))
  expect_true(is.na(y$camera))
  expect_identical(y$orientation, 6L)
  left <- tags_of(y$path)
  expect_false(any(grepl("DateTime|GPS|Make|Model", left)))
})

test_that("the photo itself is never touched", {
  s <- derive_setup(exiftool = TRUE)
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  flk_derive_strip(x, s$to)
  expect_identical(digest::digest(x$path, algo = "sha256", file = TRUE), x$checksum)
  for (overwrite in c(FALSE, TRUE)) {
    y <- flk_derive_strip(x, dirname(x$path), overwrite = overwrite)
    expect_identical(y$status, "exists")
  }
  expect_identical(digest::digest(x$path, algo = "sha256", file = TRUE), x$checksum)
})

test_that("a TIFF's own tags cannot be removed, so all is refused and location still works", {
  s <- derive_setup(exiftool = TRUE, magick = TRUE)
  tif <- file.path(s$photos, "site_c", "photo.tif")
  magick::image_write(magick::image_read(file.path(s$photos, "site_c", "photo.png")), tif, format = "tiff")
  exiftool_edit(tif, c(
    "-Artist=Someone", "-Copyright=Someone", "-ModelTiePoint=0 0 0 500000 5400000 0", "-PixelScale=1 1 0",
    "-GeoTiffDirectory=1 1 0 3 1024 0 1 1 1025 0 1 1 3072 0 1 3005"
  ))
  x <- flk_index_read(tif)
  y <- flk_derive_strip(x, s$to)
  expect_identical(y$status, "failed")
  expect_match(y$detail, "TIFF")
  expect_identical(list.files(s$to), character())
  y <- flk_derive_strip(x, s$to, "location")
  expect_identical(y$status, "copied")
  left <- tags_of(y$path)
  expect_false(any(grepl("ModelTiePoint|PixelScale|GeoTiff", left)))
  expect_true(any(grepl("Artist", left)))
})

test_that("tags in the colour profile and named like a location are not taken for one", {
  local_mocked_bindings(exiftool_run = function(paths, tags) {
    data.frame(
      SourceFile = paths, `ICC-clrt:Colorant1Coordinates` = "1 2 3", `Kodak:OmenROICoordinates` = "4",
      check.names = FALSE
    )
  })
  expect_null(strip_verify("a.jpg", "location"))
  expect_null(strip_verify("a.jpg", "all"))
})

test_that("PNG and HEIC are stripped", {
  s <- derive_setup(exiftool = TRUE)
  x <- rbind(row_of(s$x, "site_c/photo.png"), row_of(s$x, "site_c/photo.heic"))
  y <- flk_derive_strip(x, s$to)
  expect_identical(y$status, c("copied", "copied"))
  expect_true(all(is.na(y$time_local)))
  expect_true(all(is.na(y$camera)))
  expect_true(all(is.na(y$gps_lat)))
  y <- flk_derive_strip(row_of(s$x, "site_c/photo.heic"), withr::local_tempdir(), "location")
  expect_identical(y$status, "copied")
  expect_true(is.na(y$gps_lat))
  expect_false(is.na(y$camera))
})

test_that("a strip that would change nothing writes nothing and says so", {
  s <- derive_setup(exiftool = TRUE)
  x <- row_of(s$x, "site_b/no_exif.jpg")
  y <- flk_derive_strip(x, s$to, "location")
  expect_identical(y$status, "unchanged")
  expect_true(is.na(y$checksum))
  expect_identical(list.files(s$to), character())
})

test_that("a second run writes nothing", {
  s <- derive_setup(exiftool = TRUE)
  x <- rbind(row_of(s$x, "/photos/site_a/IMG_0001.JPG"), row_of(s$x, "site_c/photo.png"))
  y1 <- flk_derive_strip(x, s$to)
  Sys.sleep(1.1)
  y2 <- flk_derive_strip(x, s$to)
  expect_identical(y2$status, rep("present", 2))
  expect_identical(y2$checksum, y1$checksum)
})

test_that("a file named like an option is written only to its own copy", {
  s <- derive_setup(exiftool = TRUE)
  skip_on_os("windows")
  f <- file.path(s$photos, "-Comment=x.jpg")
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), f)
  other <- file.path(s$photos, "site_a", "IMG_0002.JPG")
  before <- digest::digest(other, algo = "sha256", file = TRUE)
  x <- flk_index_read(c(f, file.path(s$photos, "site_b", "no_offset.jpg")))
  y <- flk_derive_strip(x, s$to)
  expect_identical(y$status, rep("copied", 2))
  expect_identical(basename(y$path[1]), "-Comment=x.jpg")
  expect_false(any(grepl("Comment", tags_of(y$path[2]))))
  expect_identical(digest::digest(other, algo = "sha256", file = TRUE), before)
})

test_that("ExifTool missing is refused by name", {
  s <- derive_setup(exiftool = TRUE)
  local_mocked_bindings(exiftool_available = function() FALSE)
  expect_error(flk_derive_strip(s$x, s$to), class = "flick_error_missing")
})

test_that("an unreadable photo among good ones is a row", {
  s <- derive_setup(exiftool = TRUE)
  x <- rbind(row_of(s$x, "site_b/not_an_image.jpg"), row_of(s$x, "site_a/IMG_0002.JPG"))
  y <- flk_derive_strip(x, s$to)
  expect_identical(y$status, c("unreadable", "copied"))
})
