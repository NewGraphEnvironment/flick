# flk_index_link() gives each photo the site and view a caller's rule names, as crate's
# photo_links rows. The old code took them from a folder per site and a name ending
# `_<view>.` (research/boundary.md); here nothing is guessed, and what the rule does not
# place is reported.

cols_photo_links <- c("checksum", "project", "form", "source_version", "record_id", "site", "view")

# The fixtures' readable photos: the empty file and the text file are not linked (tested below).
photo_rows <- function(...) {
  x <- flk_index_read(...)
  x[!is.na(x$media_type), ]
}

test_that("a pattern with named groups places each photo, as photo_links rows", {
  x <- photo_rows(photos_copy(), ext = "jpg")
  rule <- "/(?<site>site_[a-c])/(?<view>IMG)_"
  # Only the IMG_ files are placed; the rest are reported.
  expect_warning(y <- flk_index_link(x, "example", rule), class = "flick_unplaced")
  expect_s3_class(y, "tbl_df")
  expect_identical(names(y), cols_photo_links)
  expect_identical(unique(y$site), "site_a")
  expect_identical(unique(y$view), "IMG")
  expect_identical(class(y$record_id), "integer")
  expect_true(all(is.na(y$form) & is.na(y$source_version) & is.na(y$record_id)))
  expect_identical(class(y$form), "character")
  expect_true(all(y$project == "example"))
})

test_that("a group the pattern has but a path does not fill is NA, and one group is enough", {
  x <- photo_rows(photos_copy())
  y <- flk_index_link(x, "example", "/(?<site>site_[a-c])/")
  expect_true(all(is.na(y$view)))
  expect_setequal(y$site, c("site_a", "site_b", "site_c"))
})

test_that("one file's bytes at two paths, at one site, is one link", {
  photos <- photos_copy()
  dir.create(file.path(photos, "site_a", "again"))
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(photos, "site_a", "again"))
  x <- flk_index_read(file.path(photos, "site_a"))
  expect_identical(nrow(x), 3L)
  y <- flk_index_link(x, "example", "/(?<site>site_a)/")
  expect_identical(nrow(y), 2L)
  expect_false(anyDuplicated(y$checksum) > 0)
})

test_that("one photo at two sites is two links", {
  photos <- photos_copy()
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(photos, "site_b"))
  x <- flk_index_read(photos, contains = "IMG_0001")
  y <- flk_index_link(x, "example", "/(?<site>site_[ab])/")
  orig <- x$checksum[endsWith(x$path, "photos/site_a/IMG_0001.JPG")]
  expect_setequal(y$site[y$checksum == orig], c("site_a", "site_b"))
})

test_that("a file the rule does not place is reported by path and gets no link", {
  x <- photo_rows(photos_copy())
  cnd <- expect_warning(
    y <- flk_index_link(x, "example", "/(?<site>site_[ab])/"),
    class = "flick_unplaced"
  )
  site_c <- x$path[grepl("/site_c/", x$path)]
  expect_identical(cnd$paths, site_c)
  expect_false(any(y$checksum %in% x$checksum[x$path %in% site_c]))
})

test_that("a row with no checksum is reported, not linked", {
  x <- flk_index_read(photos_copy(), contains = "IMG_0002")
  x$checksum <- NA_character_
  cnd <- expect_warning(
    y <- flk_index_link(x, "example", "/(?<site>site_a)/"),
    class = "flick_unlinkable"
  )
  expect_identical(cnd$paths, x$path)
  expect_identical(nrow(y), 0L)
  expect_identical(names(y), cols_photo_links)
})

test_that("a table rule places by path as written, site and view each optional", {
  photos <- photos_copy()
  withr::local_dir(dirname(photos))
  x <- flk_index_read("photos/site_a", recurse = FALSE)
  rule <- data.frame(
    path = c("photos/site_a/IMG_0001.JPG", "./photos/site_a/IMG_0002.JPG"),
    site = c("125000", "125000"),
    view = c("upstream", NA)
  )
  # The second path is written differently from the listing, so it does not match.
  cnd <- expect_warning(y <- flk_index_link(x, "example", rule), class = "flick_unplaced")
  expect_identical(cnd$paths, "photos/site_a/IMG_0002.JPG")
  expect_identical(y$site, "125000")
  expect_identical(y$view, "upstream")

  y2 <- flk_index_link(x, "example", data.frame(path = x$path, view = c("a", "b")))
  expect_identical(sort(y2$view), c("a", "b"))
  expect_true(all(is.na(y2$site)))
})

test_that("a pattern reads the path as given, so relative and absolute differ", {
  photos <- photos_copy()
  rule <- "^photos/(?<site>[^/]+)/"
  expect_warning(flk_index_link(photo_rows(photos), "example", rule), class = "flick_unplaced")
  withr::local_dir(dirname(photos))
  expect_no_warning(flk_index_link(photo_rows("photos"), "example", rule))
})

test_that("bad arguments are refused", {
  x <- flk_index_read(photos_copy(), contains = "IMG_0002")
  expect_error(flk_index_link(x, NA_character_, "(?<site>a)"))
  expect_error(flk_index_link(x, c("a", "b"), "(?<site>a)"))
  expect_error(flk_index_link(x, "example", "site_(a)"), class = "flick_error_rule")
  expect_error(flk_index_link(x, "example", "(?<site>"), class = "flick_error_rule")
  expect_error(flk_index_link(x, "example", data.frame(site = "a")), class = "flick_error_rule")
  expect_error(flk_index_link(x, "example", data.frame(path = "a")), class = "flick_error_rule")
  expect_error(
    flk_index_link(x, "example", data.frame(path = c("a", "a"), site = c("1", "2"))),
    class = "flick_error_rule"
  )
  expect_error(flk_index_link(x["path"], "example", "(?<site>a)"))
})

test_that("an unknown path is not matched to an unknown path in a table rule", {
  x <- data.frame(path = NA_character_, checksum = strrep("a", 64))
  rule <- data.frame(path = c(NA, "b.jpg"), site = c("wrong", "s"))
  expect_warning(y <- flk_index_link(x, "example", rule), class = "flick_unplaced")
  expect_identical(nrow(y), 0L)
})

test_that("an empty file and a file that is not an image are not linked", {
  x <- flk_index_read(file.path(photos_copy(), "site_b"))
  cnd <- expect_warning(
    y <- flk_index_link(x, "example", "/(?<site>site_b)/"),
    class = "flick_unlinkable"
  )
  expect_setequal(basename(cnd$paths), c("empty.jpg", "not_an_image.jpg"))
  bad <- x$checksum[basename(x$path) %in% c("empty.jpg", "not_an_image.jpg")]
  expect_false(any(y$checksum %in% bad))
  # Without a media_type column, only the checksum decides.
  expect_no_warning(flk_index_link(x[c("path", "checksum")], "example", "/(?<site>site_b)/"))
})

test_that("in a C locale, a pattern written in UTF-8 places a path listed as bytes", {
  x <- data.frame(path = as_unknown(paste0("/p/site_", e_acute, "/a.jpg")), checksum = strrep("a", 64))
  local_c_locale()
  expect_no_warning(y <- flk_index_link(x, "example", paste0("/(?<site>site_", e_acute, ")/")))
  expect_identical(lapply(y$site, charToRaw), list(charToRaw(enc2utf8(paste0("site_", e_acute)))))
})

test_that("a path that is not valid UTF-8 is placed by its bytes, with no warning", {
  x <- data.frame(path = file.path("/p/site_a", name_not_utf8()), checksum = strrep("a", 64))
  expect_no_warning(y <- flk_index_link(x, "example", "/(?<site>site_[a-z])/(?<view>[^/]+)$"))
  expect_identical(y$site, "site_a")
  expect_identical(lapply(y$view, charToRaw), list(charToRaw(name_not_utf8())))
})

test_that("in a C locale, a table rule matches a path under either mark", {
  p <- two_marks(paste0("/p/", e_acute, ".jpg"))
  x <- data.frame(path = p$unknown, checksum = strrep("a", 64))
  local_c_locale()
  expect_no_warning(y <- flk_index_link(x, "example", data.frame(path = p$utf8, site = "s")))
  expect_identical(y$site, "s")
  dup <- data.frame(path = c(p$unknown, p$utf8), site = c("s", "t"))
  expect_no_warning(expect_error(flk_index_link(x, "example", dup), class = "flick_error_rule"))
})

test_that("in a C locale, a non-ASCII rule read as bytes places a path listed as bytes", {
  site <- paste0("site_", e_acute)
  x <- data.frame(path = as_unknown(paste0("/p/", site, "/a.jpg")), checksum = strrep("a", 64))
  rule <- as_unknown(paste0("/(?<site>", site, ")/")) # as `readLines()` or a script in C gives it
  local_c_locale()
  expect_no_warning(y <- flk_index_link(x, "example", rule))
  expect_identical(lapply(y$site, charToRaw), list(charToRaw(enc2utf8(site))))
})

test_that("a rule whose error quotes `{...}` is refused, and nothing in it is evaluated", {
  x <- data.frame(path = "/p/a.jpg", checksum = strrep("a", 64))
  flag <- withr::local_tempfile()
  rule <- sprintf("(?<site>a)(?{file.create('%s')})", flag)
  cnd <- expect_error(flk_index_link(x, "example", rule), class = "flick_error_rule")
  expect_false(file.exists(flag))
  expect_match(conditionMessage(cnd), "file.create", fixed = TRUE)
})

test_that("a rule that is not valid UTF-8 and cannot be read is refused with its class", {
  x <- data.frame(path = "/p/a.jpg", checksum = strrep("a", 64))
  rule <- as_unknown(paste0("(?<site>[z-a]", rawToChar(as.raw(0xe9)), ")")) # as readLines() of a Latin-1 file
  expect_no_warning(expect_error(flk_index_link(x, "example", rule), class = "flick_error_rule"))
})

test_that("a numeric site in a table rule is written in full", {
  photos <- photos_copy()
  x <- flk_index_read(photos)
  rule <- data.frame(path = row_of(x, "site_a/IMG_0002.JPG")$path, site = 100000)
  expect_identical(suppressWarnings(flk_index_link(x, "example", rule))$site, "100000")
})

test_that("a classed number in a rule is read by its own method", {
  # bit64's integer64 is a double whose bits are not the number; its as.character() method
  # reads it. A classed double here stands in for it.
  registerS3method("as.character", "flick_test_id", function(x, ...) paste0("id", unclass(x)))
  photos <- photos_copy()
  x <- flk_index_read(photos)
  site <- structure(125000, class = "flick_test_id")
  rule <- data.frame(path = row_of(x, "site_a/IMG_0002.JPG")$path)
  rule$site <- site
  expect_identical(suppressWarnings(flk_index_link(x, "example", rule))$site, "id125000")
})
