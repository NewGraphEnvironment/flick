# The `derive` family's shared harness (R/derive.R), driven with a stand-in `make` so it is
# tested apart from magick and ExifTool. The old resize wrote to the root of the disk when no
# folder was given, stopped at the first file that failed, returned nothing per file and could
# not tell a copy from its original (research/boundary.md).

# A `make` that returns the photo's bytes with a comment appended after the JPEG's end, so the
# copy has bytes of its own and reads back as the same image.
make_marked <- function(bytes, k) {
  list(bytes = c(bytes, charToRaw("flick")), verify = function(back) NULL)
}

test_that("a call with no folder to write into is refused", {
  s <- derive_setup()
  expect_error(derive_to(given = FALSE), class = "flick_error_to")
  expect_error(derive_to(file.path(s$to, "nowhere"), TRUE), class = "flick_error_to")
  writeLines("a file", f <- file.path(s$to, "a_file"))
  expect_error(derive_to(f, TRUE), class = "flick_error_to")
  expect_error(derive_to(NA_character_, TRUE))
  expect_identical(derive_to(paste0(s$to, "/"), TRUE), text_native(s$to))
})

test_that("rows without a path or a checksum are refused", {
  s <- derive_setup()
  expect_error(derive_rows(data.frame(path = "a"), s$to, FALSE, make_marked), class = "flick_error_x")
  expect_error(derive_rows(list(path = "a", checksum = "b"), s$to, FALSE, make_marked), class = "flick_error_x")
})

test_that("a missing package is refused by name", {
  local_mocked_bindings(pkg_available = function(pkg) FALSE)
  expect_error(derive_need("magick", "Resizing"), class = "flick_error_missing")
})

test_that("each copy is a photo_files row of the copy, linked to its original", {
  s <- derive_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, "copied")
  expect_identical(y$path, file.path(s$to, "IMG_0002.JPG"))
  expect_identical(y$from, x$path)
  expect_identical(y$derived_from, x$checksum)
  expect_identical(y$checksum, digest::digest(y$path, algo = "sha256", file = TRUE))
  expect_false(identical(y$checksum, x$checksum))
  expect_identical(y$time_local, x$time_local)
  expect_identical(y$size, x$size + 5)
  expect_true(all(names(flk_proto_files()) %in% names(y)))
  expect_identical(nrow(crate::crt_schema_conform(y, flk_crate_source, "photo_files")), 1L)
})

test_that("one unreadable file among good ones: the good ones are copied, the bad one is a row", {
  s <- derive_setup()
  make <- function(bytes, k) {
    if (length(bytes) < 100) derive_unreadable("too short to be an image")
    make_marked(bytes, k)
  }
  files <- c("site_a/IMG_0002.JPG", "site_b/truncated.jpg", "site_b/empty.jpg", "site_b/no_exif.jpg")
  x <- do.call(rbind, lapply(files, function(f) row_of(s$x, f)))
  y <- derive_rows(x, s$to, FALSE, make)
  expect_identical(y$status, c("copied", "unreadable", "unreadable", "copied"))
  expect_match(y$detail[2], "too short")
  expect_match(y$detail[3], "no media type")
  expect_true(all(is.na(y$checksum[2:3])))
  expect_identical(y$derived_from, x$checksum)
  expect_true(all(file.exists(y$path[c(1, 4)])))
  expect_false(file.exists(y$path[2]))
})

test_that("an error in making a copy is a failed row, and a failed check leaves nothing", {
  s <- derive_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y <- derive_rows(x, s$to, FALSE, function(bytes, k) stop("boom"))
  expect_identical(y$status, "failed")
  expect_match(y$detail, "could not be made: boom")
  bad <- function(bytes, k) list(bytes = bytes, verify = function(back) "not the size asked for")
  y <- derive_rows(x, s$to, FALSE, bad)
  expect_identical(y$status, "failed")
  expect_identical(y$detail, "not the size asked for")
  expect_identical(list.files(s$to, all.files = TRUE, no.. = TRUE), character())
})

test_that("a photo changed since it was indexed is not copied", {
  s <- derive_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  cat("more", file = x$path, append = TRUE)
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, "failed")
  expect_match(y$detail, "changed since it was indexed")
})

test_that("a second run writes nothing, and another file is kept unless overwrite is asked", {
  s <- derive_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y1 <- derive_rows(x, s$to, FALSE, make_marked)
  y2 <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y2$status, "present")
  expect_identical(y2$checksum, y1$checksum)
  writeLines("someone else's file", y1$path)
  y3 <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y3$status, "exists")
  expect_true(is.na(y3$checksum))
  expect_identical(readLines(y1$path), "someone else's file")
  y4 <- derive_rows(x, s$to, TRUE, make_marked)
  expect_identical(y4$status, "overwritten")
  expect_identical(digest::digest(y1$path, algo = "sha256", file = TRUE), y1$checksum)
})

test_that("a copy never replaces its original, overwrite or not", {
  s <- derive_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  for (overwrite in c(FALSE, TRUE)) {
    y <- derive_rows(x, dirname(x$path), overwrite, make_marked)
    expect_identical(y$status, "exists")
    expect_identical(digest::digest(x$path, algo = "sha256", file = TRUE), x$checksum)
  }
})

test_that("two photos given one name are refused; one photo's bytes at two paths are made once", {
  s <- derive_setup()
  x <- rbind(row_of(s$x, "/photos/site_a/IMG_0001.JPG"), row_of(s$x, "resized/site_a/IMG_0001.JPG"))
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, rep("name_clash", 2))
  expect_identical(list.files(s$to), character())
  # A conversion can give two photos one name too: a.jpg and a.png both become a.jpg.
  x <- rbind(row_of(s$x, "site_a/IMG_0002.JPG"), row_of(s$x, "site_c/photo.png"))
  x$path[2] <- file.path(dirname(x$path[2]), "IMG_0002.png")
  file.copy(file.path(s$photos, "site_c", "photo.png"), x$path[2])
  y <- derive_rows(x, s$to, FALSE, make_marked, ext = "jpg")
  expect_identical(y$status, rep("name_clash", 2))
  # The same bytes at two paths with one name: made once.
  dir.create(d <- file.path(s$photos, "again"))
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), d)
  x <- flk_index_read(c(file.path(s$photos, "site_a", "IMG_0002.JPG"), file.path(d, "IMG_0002.JPG")))
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, c("copied", "same_bytes"))
  expect_identical(y$checksum[2], y$checksum[1])
  expect_identical(y$path[2], y$path[1])
})

test_that("a non-ASCII name is copied under its own bytes in a C locale", {
  skip_on_os("windows")
  s <- derive_setup()
  name <- as_unknown(paste0("caf", e_acute, ".jpg"))
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), file.path(s$photos, name))
  local_c_locale()
  x <- flk_index_read(file.path(s$photos, name))
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, "copied")
  expect_identical(charToRaw(basename(y$path)), charToRaw(name))
  expect_true(file.exists(y$path))
})

test_that("no rows give no rows, with every column", {
  s <- derive_setup()
  y <- derive_rows(s$x[0, ], s$to, FALSE, make_marked)
  expect_identical(nrow(y), 0L)
  expect_identical(names(y), names(flk_proto_derive()))
})

test_that("a copy's note of metadata it does not carry stays on a re-run and an overwrite", {
  s <- derive_setup(magick = TRUE)
  local_mocked_bindings(exiftool_available = function() FALSE)
  # A row saying the photo has a camera its bytes do not hold: the copy cannot carry it.
  x <- row_of(s$x, "site_b/no_exif.jpg")
  x$camera <- "A camera"
  y1 <- derive_rows(x, s$to, FALSE, make_marked, carry = TRUE)
  expect_identical(y1$status, "copied")
  expect_match(y1$detail, "EXIF does not hold the photo's camera")
  y2 <- derive_rows(x, s$to, FALSE, make_marked, carry = TRUE)
  expect_identical(y2$status, "present")
  expect_match(y2$detail, "EXIF does not hold the photo's camera")
  writeLines("another file", y1$path)
  y3 <- derive_rows(x, s$to, TRUE, make_marked, carry = TRUE)
  expect_identical(y3$status, "overwritten")
  expect_match(y3$detail, "EXIF does not hold the photo's camera")
})

test_that("a row whose bytes another row made names the file that was written", {
  s <- derive_setup()
  dir.create(a <- file.path(s$photos, "a"))
  dir.create(b <- file.path(s$photos, "b"))
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), file.path(a, "IMG_0002.JPG"))
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), file.path(b, "img_0002.jpg"))
  x <- flk_index_read(c(file.path(a, "IMG_0002.JPG"), file.path(b, "img_0002.jpg")))
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, c("copied", "same_bytes"))
  expect_identical(y$path[2], y$path[1])
  expect_identical(y$checksum[2], y$checksum[1])
  expect_identical(list.files(s$to), "IMG_0002.JPG")
})

test_that("an error anywhere in one row is a failed row, and the other rows are still made", {
  s <- derive_setup()
  x <- rbind(row_of(s$x, "site_a/IMG_0002.JPG"), row_of(s$x, "site_b/no_exif.jpg"))
  make <- function(bytes, k) {
    fail <- function(back) if (k == 1L) stop("cannot read it back") else NULL
    list(bytes = c(bytes, charToRaw("flick")), verify = fail)
  }
  y <- derive_rows(x, s$to, FALSE, make)
  expect_identical(y$status, c("failed", "copied"))
  expect_match(y$detail[1], "cannot read it back")
})

test_that("a same-bytes pair whose first row places nothing does not shift the rows after it", {
  s <- derive_setup()
  dir.create(a <- file.path(s$photos, "a"))
  dir.create(b <- file.path(s$photos, "b"))
  for (d in c(a, b)) file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), d)
  writeLines("another file", file.path(s$to, "IMG_0002.JPG"))
  x <- flk_index_read(c(file.path(a, "IMG_0002.JPG"), file.path(b, "IMG_0002.JPG"),
                        file.path(s$photos, "site_b", "no_exif.jpg")))
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, c("exists", "exists", "copied"))
  expect_true(all(is.na(y$checksum[1:2])))
  expect_identical(y$checksum[3], digest::digest(y$path[3], algo = "sha256", file = TRUE))
  expect_identical(y$derived_from[3], x$checksum[3])
  # Two copies of a photo with nothing to change: each says so, and nothing aborts.
  make_same <- function(bytes, k) derive_unchanged("nothing to change")
  y <- derive_rows(x[1:2, ], withr::local_tempdir(), FALSE, make_same)
  expect_identical(y$status, c("unchanged", "unchanged"))
})

test_that("a same-bytes row is tried itself when the first row's photo fails", {
  s <- derive_setup()
  dir.create(a <- file.path(s$photos, "a"))
  dir.create(b <- file.path(s$photos, "b"))
  for (d in c(a, b)) file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), d)
  x <- flk_index_read(c(file.path(a, "IMG_0002.JPG"), file.path(b, "IMG_0002.JPG")))
  cat("more", file = x$path[1], append = TRUE)
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, c("failed", "copied"))
  expect_identical(y$path[2], file.path(s$to, "IMG_0002.JPG"))
})

test_that("rows the file system takes as one name all name the copy written, in its spelling", {
  skip_if_not(identical(Sys.info()[["sysname"]], "Darwin"), "needs a file system that folds Unicode normalisation")
  skip_if_not(isTRUE(l10n_info()[["UTF-8"]]), "needs a UTF-8 locale")
  s <- derive_setup()
  nfc <- "café.jpg"
  nfd <- "café.jpg"
  upper <- "CAFÉ.jpg"
  dirs <- file.path(s$photos, c("a", "b", "c"))
  for (d in dirs) dir.create(d)
  files <- file.path(dirs, c(nfc, nfd, upper))
  for (f in files) file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), f)
  x <- flk_index_read(files)
  x <- x[match(text_native(files), x$path), ]
  y <- derive_rows(x, s$to, FALSE, make_marked)
  expect_identical(y$status, c("copied", "same_bytes", "same_bytes"))
  expect_identical(charToRaw(y$path[2]), charToRaw(y$path[1]))
  expect_identical(charToRaw(y$path[3]), charToRaw(y$path[1]))
  expect_match(y$detail[3], basename(dirname(x$path[1])), fixed = TRUE)
  expect_identical(y$checksum[3], y$checksum[1])
  expect_identical(length(list.files(s$to)), 1L)
})
