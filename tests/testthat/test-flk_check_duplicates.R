# flk_check_duplicates() reports files with the same bytes and files with the same name. The
# old code called two photos the same when they were taken in the same second by the same
# camera at the same ISO, so a burst lost frames and identical files taken at different
# times were missed; it deleted one file per group, so three copies left two
# (research/boundary.md). Here the bytes decide, and nothing is deleted.

dupes_of <- function(y, problem) y[y$problem == problem, ]

test_that("two identical files with different names are one same_bytes row", {
  # In two folders: the old code compared only files within one folder. (Identical bytes
  # carry one EXIF time, so the issue's "different times" cannot be built; the folder is
  # what the old code missed them by.)
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0002.JPG")
  twin <- file.path(photos, "site_b", "renamed.jpg")
  file.copy(src, twin)
  x <- flk_index_read(photos)
  y <- dupes_of(flk_check_duplicates(x), "same_bytes")
  expect_identical(nrow(y), 1L)
  expect_identical(y$check, "duplicates")
  expect_identical(y$key, row_of(x, "/IMG_0002.JPG")$checksum)
  expect_identical(y$paths[[1]], sort(c(src, twin), method = "radix"))
  expect_true(file.exists(src) && file.exists(twin))
})

test_that("three copies are one row with three paths", {
  photos <- photos_copy()
  src <- file.path(photos, "site_c", "photo.png")
  copies <- file.path(photos, c("site_a", "site_b"), c("one.png", "two.png"))
  file.copy(src, copies[1])
  file.copy(src, copies[2])
  y <- dupes_of(flk_check_duplicates(flk_index_read(photos)), "same_bytes")
  expect_identical(nrow(y), 1L)
  expect_length(y$paths[[1]], 3L)
  expect_setequal(y$paths[[1]], c(src, copies))
})

test_that("two different photos from one second and one camera are not duplicates", {
  # The old code grouped by folder first, so the pair is put in one folder: the original and
  # its resized copy, one time, one camera, no ISO on either, different bytes.
  photos <- photos_copy()
  file.copy(
    file.path(photos, "resized", "site_a", "IMG_0001.JPG"),
    file.path(photos, "site_a", "IMG_0001_small.JPG")
  )
  x <- flk_index_read(file.path(photos, "site_a"), contains = "IMG_0001")
  expect_identical(nrow(x), 2L)
  expect_identical(x$time_local[1], x$time_local[2])
  expect_identical(x$camera[1], x$camera[2])
  y <- flk_check_duplicates(x)
  expect_identical(nrow(dupes_of(y, "same_bytes")), 0L)
})

test_that("a burst stamped with one second, camera and ISO is kept apart by its bytes", {
  skip_if_not(exiftool_here(), "ExifTool is not installed")
  photos <- photos_copy()
  file.copy(file.path(photos, "site_b", "no_exif.jpg"), file.path(photos, "site_a", "frame.jpg"))
  frames <- file.path(photos, c("site_a/IMG_0002.JPG", "site_a/frame.jpg"))
  for (f in frames) {
    exiftool_edit(f, c(
      "-DateTimeOriginal=2024:07:14 10:32:05", "-OffsetTimeOriginal=-07:00",
      "-Make=Apple", "-Model=iPhone 13", "-ISO=100"
    ))
  }
  x <- flk_index_read(frames)
  expect_identical(x$time_local[1], x$time_local[2])
  expect_identical(x$camera[1], x$camera[2])
  expect_false(identical(x$checksum[1], x$checksum[2]))
  expect_identical(nrow(flk_check_duplicates(x)), 0L)
})

test_that("an original and a resized copy with its name are one same_name row", {
  x <- flk_index_read(photos_copy())
  y <- dupes_of(flk_check_duplicates(x), "same_name")
  expect_identical(nrow(y), 1L)
  expect_identical(y$key, "img_0001.jpg")
  expect_identical(
    y$paths[[1]],
    sort(x$path[basename(x$path) == "IMG_0001.JPG"], method = "radix")
  )
})

test_that("names are compared ignoring case unless asked not to", {
  photos <- photos_copy()
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(photos, "site_b", "img_0001.jpg"))
  x <- flk_index_read(photos)
  y <- dupes_of(flk_check_duplicates(x), "same_name")
  expect_identical(nrow(y), 1L)
  expect_length(y$paths[[1]], 3L)
  z <- dupes_of(flk_check_duplicates(x, ignore_case = FALSE), "same_name")
  expect_identical(nrow(z), 1L)
  expect_identical(z$key, "IMG_0001.JPG")
  expect_length(z$paths[[1]], 2L)
})

test_that("one name at two paths with the same bytes is same_bytes only", {
  photos <- photos_copy()
  dir.create(file.path(photos, "site_b", "again"))
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(photos, "site_b", "again"))
  y <- flk_check_duplicates(flk_index_read(photos, contains = "IMG_0002"))
  expect_identical(y$problem, "same_bytes")
})

test_that("a name group lists every path, including two that share bytes", {
  photos <- photos_copy()
  dir.create(file.path(photos, "site_b", "again"))
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(photos, "site_b", "again"))
  y <- flk_check_duplicates(flk_index_read(photos, contains = "IMG_0001"))
  expect_identical(y$problem, c("same_bytes", "same_name"))
  expect_length(y$paths[[1]], 2L)
  expect_length(y$paths[[2]], 3L)
  expect_match(y$detail[2], "3 files .* 2 different checksums")
})

test_that("empty and unreadable files are not duplicates of each other", {
  photos <- photos_copy()
  file.create(file.path(photos, "site_a", "also_empty.jpg"))
  x <- flk_index_read(photos)
  expect_identical(sum(x$size == 0, na.rm = TRUE), 2L)
  y <- flk_check_duplicates(x)
  expect_false(any(grepl("empty", unlist(y$paths))))

  rows <- data.frame(path = c("a/x.jpg", "b/x.jpg"), checksum = c(NA, NA))
  expect_identical(nrow(flk_check_duplicates(rows)), 0L)
  # An unreadable file sharing a name with a readable one: its bytes are unknown, so it is
  # not a name clash either.
  rows <- data.frame(path = c("a/x.jpg", "b/x.jpg"), checksum = c(NA, strrep("a", 64)))
  expect_identical(nrow(flk_check_duplicates(rows)), 0L)
})

test_that("no duplicates, or no rows, give no rows with every column typed", {
  x <- flk_index_read(photos_copy(), contains = "IMG_0002")
  expect_identical(flk_check_duplicates(x), flick:::flk_proto_checks(0L))
  expect_identical(flk_check_duplicates(x[0, ]), flick:::flk_proto_checks(0L))
})

test_that("a link to a file is one file reached by two paths, not a duplicate", {
  skip_on_os("windows")
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0002.JPG")
  link <- file.path(photos, "site_b", "linked.jpg")
  stopifnot(file.symlink(src, link))
  y <- flk_check_duplicates(flk_index_read(photos))
  expect_false("same_bytes" %in% y$problem)
  same <- dupes_of(y, "same_file")
  expect_identical(nrow(same), 1L)
  expect_identical(same$paths[[1]], sort(c(src, link), method = "radix"))

  # A real copy beside the link: two files, three paths.
  copy <- file.path(photos, "site_c", "copy.jpg")
  file.copy(src, copy)
  y <- flk_check_duplicates(flk_index_read(photos))
  bytes <- dupes_of(y, "same_bytes")
  expect_match(bytes$detail, "^2 files")
  expect_length(bytes$paths[[1]], 3L)
  expect_identical(nrow(dupes_of(y, "same_file")), 1L)
})

test_that("a folder listed twice is the same files, not copies of them", {
  photos <- photos_copy()
  site_a <- file.path(photos, "site_a")
  y <- flk_check_duplicates(flk_index_read(c(site_a, file.path(site_a, "."))))
  expect_false("same_bytes" %in% y$problem)
  expect_identical(nrow(dupes_of(y, "same_file")), 2L)
})

test_that("rows whose paths are not on this machine are judged by path", {
  rows <- data.frame(path = c("gone/a.jpg", "gone/b.jpg"), checksum = strrep("a", 64))
  y <- flk_check_duplicates(rows)
  expect_identical(y$problem, "same_bytes")
})

test_that("a path not found from here is counted as a file, kept, and said so", {
  # The check cannot tell a path that is gone from one it cannot reach from this working
  # directory, so it does not drop it: it counts it as a file of its own and says so.
  photos <- photos_copy()
  x <- flk_index_read(file.path(photos, "site_a"))
  old <- file.path(photos, "site_a", "IMG_0002.JPG")
  new <- file.path(photos, "site_b", "IMG_0002_moved.JPG")
  file.rename(old, new)
  y <- flk_check_duplicates(rbind(x, flk_index_read(new)))
  expect_identical(y$problem, "same_bytes")
  expect_identical(y$paths[[1]], sort(c(old, new), method = "radix"))
  expect_match(
    y$detail,
    "^2 files have the same bytes, counting 1 path not found from here as a file of its own$"
  )
})

test_that("relative paths checked from another working directory are not dropped", {
  photos <- photos_copy()
  card <- withr::local_tempdir()
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(card, "DSC_0002.JPG"))
  x <- withr::with_dir(dirname(photos), flk_index_read(c("photos/site_a", card), contains = "0002"))
  expect_true("photos/site_a/IMG_0002.JPG" %in% x$path)
  here <- withr::with_dir(dirname(photos), flk_check_duplicates(x))
  elsewhere <- withr::with_dir(card, flk_check_duplicates(x))
  expect_identical(here$problem, "same_bytes")
  expect_identical(elsewhere$problem, "same_bytes")
  expect_identical(elsewhere$paths, here$paths)
  expect_match(here$detail, "^2 files have the same bytes$")
  expect_match(elsewhere$detail, "counting 1 path not found from here")
})

test_that("a file id too large for a double is not trusted to tell files apart", {
  photos <- photos_copy()
  a <- file.path(photos, "site_a", "IMG_0002.JPG")
  b <- file.path(photos, "site_b", "copy.jpg")
  file.copy(a, b)
  x <- flk_index_read(c(a, b))
  # Two files whose 64-bit ids round to one double.
  big <- function(path, fail = TRUE, follow = FALSE) {
    tibble::tibble(path = path, device_id = 1, inode = 2^53)
  }
  testthat::local_mocked_bindings(file_info = big, .package = "fs")
  y <- flk_check_duplicates(x)
  expect_identical(y$problem, "same_bytes")
  expect_match(y$detail, "^2 files")
})

test_that("paths with different bytes are never one file, whatever their ids say", {
  photos <- photos_copy()
  x <- flk_index_read(file.path(photos, "site_a"))
  same_id <- function(path, fail = TRUE, follow = FALSE) {
    tibble::tibble(path = path, device_id = 1, inode = 7)
  }
  testthat::local_mocked_bindings(file_info = same_id, .package = "fs")
  expect_false("same_file" %in% flk_check_duplicates(x)$problem)
})

test_that("a name shared by paths that reach one file counts that file once", {
  photos <- photos_copy()
  site_a <- file.path(photos, "site_a")
  x <- flk_index_read(c(site_a, file.path(site_a, "."), file.path(photos, "resized")))
  y <- dupes_of(flk_check_duplicates(x), "same_name")
  expect_match(y$detail, "^2 files are named img_0001.jpg, with 2 different checksums$")
  expect_length(y$paths[[1]], 3L)
})

test_that("bad arguments are refused", {
  expect_error(flk_check_duplicates(data.frame(path = "a")), class = "flick_error_x")
  expect_error(flk_check_duplicates(data.frame(path = "a", checksum = "b"), ignore_case = NA))
})

test_that("the family's results bind together", {
  x <- flk_index_read(photos_copy())
  both <- rbind(flk_check_read(x), flk_check_duplicates(x), flick:::flk_proto_checks(0L))
  expect_identical(names(both), names(flick:::flk_proto_checks(0L)))
  expect_setequal(unique(both$check), c("read", "duplicates"))
  expect_type(both$paths, "list")
})

test_that("blank checksums, as a CSV round trip writes them, are not one group", {
  x <- data.frame(path = c("a.jpg", "b.jpg"), checksum = c("", ""), size = 10)
  expect_identical(nrow(flk_check_duplicates(x)), 0L)
})
