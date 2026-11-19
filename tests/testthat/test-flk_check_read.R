# flk_check_read() turns what flk_index_read() could not read into problem rows. The old
# checks had no such report: a file that could not be read was skipped, or stopped the run
# (research/boundary.md).

cols_checks <- c("check", "problem", "project", "site", "view", "key", "paths", "detail")

# The row of a check result whose single path ends with `suffix`, which must match exactly one.
check_of <- function(y, suffix) {
  i <- which(vapply(y$paths, function(p) length(p) == 1L && endsWith(p, suffix), logical(1)))
  stopifnot(length(i) == 1L)
  y[i, ]
}

test_that("each file that was not fully read is a row naming it, with the index's reason", {
  x <- flk_index_read(photos_copy())
  y <- flk_check_read(x)
  expect_s3_class(y, "tbl_df")
  expect_identical(names(y), cols_checks)
  expect_true(all(y$check == "read"))

  expect_identical(check_of(y, "/empty.jpg")$problem, "empty")
  expect_identical(check_of(y, "/not_an_image.jpg")$problem, "not_a_photo")
  for (f in c("/no_exif.jpg", "/png_named.jpg", "/truncated.jpg")) {
    row <- check_of(y, f)
    expect_identical(row$problem, "metadata")
    expect_identical(row$detail, row_of(x, f)$problem)
  }
  # Every row of x with a problem is reported, and nothing else is.
  reported <- unlist(y$paths)
  expect_setequal(reported, x$path[!is.na(x$problem)])
  expect_true(all(is.na(y$site) & is.na(y$view) & is.na(y$key) & is.na(y$project)))
})

test_that("a file whose bytes cannot be read is reported as unreadable", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["user"]], "root"), "root reads any file")
  photos <- photos_copy()
  locked <- file.path(photos, "site_a", "IMG_0001.JPG")
  Sys.chmod(locked, "000")
  withr::defer(Sys.chmod(locked, "644"))
  y <- flk_check_read(flk_index_read(file.path(photos, "site_a")))
  expect_identical(nrow(y), 1L)
  expect_identical(y$problem, "unreadable")
  expect_identical(y$paths[[1]], locked)
  expect_match(y$detail, "cannot read")
})

test_that("rows with no problem column are judged by checksum, size and media type alone", {
  x <- data.frame(
    path = c("a.jpg", "b.jpg", "c.jpg", "d.jpg"),
    checksum = c(NA, strrep("0", 64), strrep("1", 64), strrep("2", 64)),
    size = c(NA, 0, 10, 10),
    media_type = c(NA, NA, NA, "image/jpeg")
  )
  y <- flk_check_read(x)
  expect_identical(y$problem, c("empty", "not_a_photo", "unreadable"))
  expect_identical(unlist(y$paths), c("b.jpg", "c.jpg", "a.jpg"))
  expect_true(all(!is.na(y$detail) & nzchar(y$detail)))
  # With only path and checksum, a checksum is all that can be judged.
  z <- flk_check_read(x[c("path", "checksum")])
  expect_identical(unlist(z$paths), "a.jpg")
})

test_that("files read in full give no rows, with every column typed", {
  x <- flk_index_read(photos_copy(), contains = "IMG_")
  y <- flk_check_read(x)
  expect_identical(nrow(y), 0L)
  expect_identical(y, flick:::flk_proto_checks(0L))
  expect_identical(flk_check_read(x[0, ]), flick:::flk_proto_checks(0L))
})

test_that("x without a path or checksum column is refused", {
  expect_error(flk_check_read(data.frame(checksum = "a")), class = "flick_error_x")
  expect_error(flk_check_read(data.frame(path = "a")), class = "flick_error_x")
  expect_error(flk_check_read("a"))
})

test_that("a blank, as a CSV round trip writes a missing value, is missing", {
  x <- data.frame(
    path = c("a.jpg", "b.jpg", "c.jpg"),
    checksum = c("", " ", strrep("a", 64)),
    size = 10,
    media_type = c("image/jpeg", "image/jpeg", ""),
    problem = c("", "", "")
  )
  y <- flk_check_read(x)
  expect_identical(y$problem, c("not_a_photo", "unreadable", "unreadable"))
  expect_identical(unlist(y$paths), c("c.jpg", "a.jpg", "b.jpg"))
  # A photo read in full whose problem was written back as "" has no problem.
  ok <- data.frame(path = "d.jpg", checksum = strrep("d", 64), size = 10, media_type = "image/jpeg", problem = "")
  expect_identical(nrow(flk_check_read(ok)), 0L)
})

test_that("a row with no path keeps its missing path rather than losing it", {
  y <- flk_check_read(data.frame(path = NA_character_, checksum = NA_character_))
  expect_identical(y$paths, list(NA_character_))
})

test_that("a symbolic link that leads to no file is unreadable, and says why", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  stopifnot(file.symlink("gone.jpg", file.path(dir, "dangling.jpg")))
  y <- flk_check_read(flk_index_read(dir))
  expect_identical(y$problem, "unreadable")
  expect_identical(y$detail, "the symbolic link cannot be followed: its target is gone or cannot be reached")
})

test_that("rows read back from a CSV, a non-ASCII path among them, give the same rows", {
  skip_if_not_utf8()
  photos <- photos_copy()
  file.copy(file.path(photos, "site_b", "empty.jpg"), file.path(photos, "site_b", paste0(e_acute, ".jpg")))
  x <- flk_index_read(photos)
  back <- csv_round_trip(x)
  expect_true("unknown" %in% Encoding(back$path))
  y <- flk_check_read(back)
  expect_identical(y, flk_check_read(x))
  expect_true(paste0(e_acute, ".jpg") %in% basename(unlist(y$paths)))
})
