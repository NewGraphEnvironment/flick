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

test_that("a path that is gone, beside one that is not, is no copy and is not listed", {
  photos <- photos_copy()
  x <- flk_index_read(file.path(photos, "site_a"))
  old <- file.path(photos, "site_a", "IMG_0002.JPG")
  new <- file.path(photos, "site_b", "IMG_0002_moved.JPG")
  file.rename(old, new)
  # A stale row for the old path, and a row for the file where it is now.
  stale <- rbind(x, flk_index_read(new))
  expect_identical(nrow(flk_check_duplicates(stale)), 0L)

  # With a real copy as well: two files, and the gone path named only in the detail.
  copy <- file.path(photos, "site_c", "copy.jpg")
  file.copy(new, copy)
  y <- flk_check_duplicates(rbind(stale, flk_index_read(copy)))
  expect_identical(y$problem, "same_bytes")
  expect_identical(y$paths[[1]], sort(c(new, copy), method = "radix"))
  expect_match(y$detail, "^2 files have the same bytes; 1 other path listed no longer exists$")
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
