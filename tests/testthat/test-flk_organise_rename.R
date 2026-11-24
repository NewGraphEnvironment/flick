# flk_organise_rename() copies photos to folders and names built from columns. The old code
# named every copy `.JPG` whatever it was, overwrote, printed a failed copy to the console and
# returned nothing, wrote five photo slots out by hand, and let two references with one name
# collide (research/boundary.md). Here the extension is the file's own, nothing is overwritten
# unless asked, every file is a row saying what happened, and two photos never share a name.

test_that("each copy keeps its own extension, and ext_case changes only its case", {
  s <- rename_setup()
  x <- rows_of(s$x, c("site_c/photo.png", "site_b/png_named.jpg", "/photos/site_a/IMG_0001.JPG"), site = "s1")
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, rep("copied", 3))
  expect_identical(basename(y$to), c("photo.png", "png_named.jpg", "IMG_0001.JPG"))
  expect_true(all(file.exists(y$to)))
  expect_identical(unname(tools::md5sum(y$to)), unname(tools::md5sum(x$path)))
  y <- flk_organise_rename(x[3, ], s$to, name = "stem", ext_case = "lower", folder = NULL)
  expect_identical(basename(y$to), "IMG_0001.jpg")
  y <- flk_organise_rename(x[1, ], s$to, name = "stem", ext_case = "upper", folder = NULL)
  expect_identical(basename(y$to), "photo.PNG")
})

test_that("the default is a folder per site, the view added to the file's own name", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "site_a", view = "upstream")
  y <- flk_organise_rename(x, s$to)
  expect_identical(y$to, file.path(s$to, "site_a", "IMG_0002_upstream.JPG"))
  expect_identical(y$from, x$path)
  expect_identical(y$checksum, x$checksum)
})

test_that("a second run copies nothing and says so", {
  s <- rename_setup()
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"), site = "s1")
  y1 <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y1$status, rep("copied", 2))
  # Copies keep the source's date, so a re-copy would restore it; a date of our own shows one.
  stamp <- as.POSIXct("2000-01-01 00:00:00", tz = "UTC")
  Sys.setFileTime(y1$to, stamp)
  y2 <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y2$status, rep("present", 2))
  expect_identical(y2$to, y1$to)
  expect_equal(as.numeric(file.mtime(y2$to)), rep(as.numeric(stamp), 2))
})

test_that("another file at the target is kept unless overwrite is asked for", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "s1")
  target <- file.path(s$to, "s1", "IMG_0002.JPG")
  dir.create(dirname(target))
  writeLines("someone else's file", target)
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, "exists")
  expect_identical(readLines(target), "someone else's file")
  y <- flk_organise_rename(x, s$to, name = "stem", overwrite = TRUE)
  expect_identical(y$status, "overwritten")
  expect_identical(digest::digest(target, algo = "sha256", file = TRUE), x$checksum)
})

test_that("a copy that fails is a row, and the others still copy", {
  skip_on_os("windows")
  skip_if(identical(Sys.info()[["effective_user"]], "root"), "root writes to a read-only folder")
  s <- rename_setup()
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"), site = c("locked", "open"))
  locked <- file.path(s$to, "locked")
  dir.create(locked)
  Sys.chmod(locked, "0555")
  withr::defer(Sys.chmod(locked, "0755"))
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, c("failed", "copied"))
  expect_false(is.na(y$detail[1]))
  expect_identical(list.files(locked, all.files = TRUE, no.. = TRUE), character(0))
  expect_true(file.exists(y$to[2]))
})

test_that("a source changed since it was indexed fails, and leaves no file", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "s1")
  cat("more bytes", file = x$path, append = TRUE)
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, "failed")
  expect_match(y$detail, "checksum")
  # The folder made for it is removed again, empty; nothing else was there.
  expect_identical(list.files(s$to, all.files = TRUE, recursive = TRUE, include.dirs = TRUE), character(0))
})

test_that("a directory or a link at the target is never written to", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "s1")
  target <- file.path(s$to, "s1", "IMG_0002.JPG")
  dir.create(target, recursive = TRUE)
  y <- flk_organise_rename(x, s$to, name = "stem", overwrite = TRUE)
  expect_identical(y$status, "exists")
  expect_match(y$detail, "directory")
  expect_identical(list.files(target, all.files = TRUE, no.. = TRUE), character(0))

  skip_on_os("windows")
  unlink(target, recursive = TRUE)
  elsewhere <- withr::local_tempfile()
  writeLines("not yours", elsewhere)
  file.symlink(elsewhere, target)
  y <- flk_organise_rename(x, s$to, name = "stem", overwrite = TRUE)
  expect_identical(y$status, "exists")
  expect_match(y$detail, "link")
  expect_identical(readLines(elsewhere), "not yours")
})

test_that("a folder that is a link is not followed out of `to`", {
  skip_on_os("windows")
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "s1")
  elsewhere <- withr::local_tempdir()
  file.symlink(elsewhere, file.path(s$to, "s1"))
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, "exists")
  expect_identical(list.files(elsewhere, all.files = TRUE, no.. = TRUE), character(0))
})

test_that("seven photos at one site copy as five do: there are no slots", {
  s <- rename_setup()
  files <- c(
    "/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "resized/site_a/IMG_0001.JPG",
    "site_b/no_exif.jpg", "site_b/no_offset.jpg", "site_b/site_1(2).v2.JPG", "site_c/photo.png"
  )
  paths <- vapply(files, function(f) row_of(s$x, f)$path, character(1), USE.NAMES = FALSE)
  rule <- data.frame(path = paths, site = "seven", view = paste0("v", 1:7))
  links7 <- suppressWarnings(flk_index_link(s$x, "example", rule))
  rule <- data.frame(path = paths[1:5], site = "five", view = paste0("v", 1:5))
  links5 <- suppressWarnings(flk_index_link(s$x, "example", rule))
  y <- flk_organise_rename(s$x, s$to, links = rbind(links7, links5), name = "view")
  expect_identical(nrow(y), 12L)
  expect_identical(unique(y$status), "copied")
  expect_length(list.files(file.path(s$to, "seven")), 7L)
  expect_length(list.files(file.path(s$to, "five")), 5L)
})

test_that("two different photos given one name are both refused", {
  s <- rename_setup()
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"), site = "s1", view = "up")
  y <- flk_organise_rename(x, s$to, name = c("site", "view"))
  expect_identical(y$status, rep("name_clash", 2))
  expect_false(file.exists(y$to[1]))
  expect_false(dir.exists(file.path(s$to, "s1")))
})

test_that("names that differ only in case are one name", {
  s <- rename_setup()
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"), site = c("Site_A", "site_a"), view = "up")
  y <- flk_organise_rename(x, s$to, folder = NULL, name = c("site", "view"))
  expect_identical(y$status, rep("name_clash", 2))
  expect_identical(list.files(s$to), character(0))
})

test_that("one photo's bytes at two paths are copied once", {
  s <- rename_setup()
  twin <- file.path(s$photos, "site_b", "IMG_0002.JPG")
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), twin)
  x <- flk_index_read(s$photos)
  rows <- rows_of(x, c("site_a/IMG_0002.JPG", "site_b/IMG_0002.JPG"), site = "s1")
  y <- flk_organise_rename(rows, s$to, name = "stem")
  expect_identical(y$status, c("copied", "same_bytes"))
  expect_identical(y$to[1], y$to[2])
  # A link names bytes, so through `links` the two paths are one row.
  rule <- data.frame(path = rows$path[1], site = "s1", view = "up")
  links <- suppressWarnings(flk_index_link(x, "example", rule))
  y <- flk_organise_rename(x, s$to, links = links, folder = "site", name = c("site", "view"))
  expect_identical(nrow(y), 1L)
  expect_identical(y$status, "copied")
  expect_identical(y$from, sort(rows$path, method = "radix")[1])
})

test_that("a missing or unsafe name part is refused, and nothing is written outside `to`", {
  s <- rename_setup()
  sites <- c(NA, " ", "a/b", "..", " lead", "c:d", "e\tf", "fine")
  x <- rows_of(s$x, rep("site_a/IMG_0002.JPG", length(sites)), site = sites)
  y <- flk_organise_rename(x, s$to, folder = "site", name = "stem")
  expect_identical(y$status, c("no_name", "no_name", rep("bad_name", 5), "copied"))
  expect_true(all(is.na(y$to[1:7])))
  expect_match(y$detail[1], "site")
  expect_identical(list.files(dirname(s$to)), "out")
  expect_identical(list.files(s$to), "fine")
})

test_that("an unreadable row is not copied, and gets no folder", {
  s <- rename_setup()
  x <- rows_of(s$x, c("site_b/empty.jpg", "site_b/not_an_image.jpg"), site = "ghost")
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(y$status, rep("unreadable", 2))
  expect_false(dir.exists(file.path(s$to, "ghost")))
})

test_that("links are joined on checksum, and a stray checksum or a shared column is refused", {
  s <- rename_setup()
  rule <- data.frame(path = row_of(s$x, "site_a/IMG_0002.JPG")$path, site = "s1", view = "up")
  links <- suppressWarnings(flk_index_link(s$x, "example", rule))
  bad <- links
  bad$checksum <- strrep("0", 64)
  expect_error(flk_organise_rename(s$x, s$to, links = bad), class = "flick_error_links")
  x <- s$x
  x$site <- "clash"
  expect_error(flk_organise_rename(x, s$to, links = links), class = "flick_error_links")
  x <- s$x
  x$stem <- "mine"
  expect_error(flk_organise_rename(x, s$to, name = "stem"), class = "flick_error_x")
})

test_that("folder = NULL places files flat in `to`", {
  s <- rename_setup()
  x <- rows_of(s$x, c("site_a/IMG_0002.JPG", "site_c/photo.png"), site = "s1")
  y <- flk_organise_rename(x, s$to, folder = NULL, name = c("site", "stem"))
  expect_identical(basename(y$to), c("s1_IMG_0002.JPG", "s1_photo.png"))
  expect_identical(dirname(y$to), rep(s$to, 2))
})

test_that("visit links feed rename", {
  s <- rename_setup()
  t <- row_of(s$x, "site_a/IMG_0002.JPG")$time
  visits <- data.frame(site = "pool", start = t - 60, end = t + 60)
  links <- suppressWarnings(flk_organise_visit(s$x, visits, "example"))
  y <- flk_organise_rename(s$x, s$to, links = links, name = c("site", "stem"))
  expect_identical(y$status, "copied")
  expect_identical(y$to, file.path(s$to, "pool", "pool_IMG_0002.JPG"))
})

test_that("a non-ASCII site copies in a C locale", {
  s <- rename_setup()
  local_c_locale()
  site <- paste0("r", e_acute, "serve")
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = as_unknown(site))
  y <- flk_organise_rename(x, s$to, name = c("site", "stem"))
  expect_identical(y$status, "copied")
  expect_true(file.exists(y$to))
  expect_identical(charToRaw(basename(dirname(y$to))), charToRaw(site))
})

test_that("arguments are checked", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = "s1")
  expect_error(flk_organise_rename(x, file.path(s$to, "nowhere"), name = "stem"), class = "flick_error_to")
  expect_error(flk_organise_rename(x, s$to, name = "nope"), class = "flick_error_name")
  expect_error(flk_organise_rename(x, s$to, folder = "nope", name = "stem"), class = "flick_error_folder")
  expect_error(flk_organise_rename(x, s$to, name = "stem", sep = "/"), class = "flick_error_sep")
  expect_error(flk_organise_rename(x["path"], s$to, name = "stem"), class = "flick_error_x")
  expect_error(flk_organise_rename(x, s$to, name = character()))
})

test_that("an empty input gives an empty result with the family's columns", {
  s <- rename_setup()
  y <- flk_organise_rename(s$x[0, ], s$to, folder = NULL, name = "stem")
  expect_identical(nrow(y), 0L)
  expect_identical(names(y), names(flk_proto_organise()))
})

test_that("a name the file system takes to be one already written this run is a clash", {
  # A composed and a decomposed e-acute are different bytes, which macOS's file system takes
  # as one name. Skipped where the file system keeps them apart.
  skip_if_not_utf8()
  s <- rename_setup()
  composed <- paste0("r", e_acute, "serve")
  decomposed <- paste0("re", "́", "serve")
  probe <- file.path(s$to, composed)
  writeLines("", probe)
  one_name <- file.exists(file.path(s$to, decomposed))
  unlink(probe)
  skip_if_not(one_name, "the file system keeps composed and decomposed names apart")
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"), site = c(composed, decomposed))
  y <- flk_organise_rename(x, s$to, folder = NULL, name = "site")
  expect_identical(y$status, c("copied", "name_clash"))
  expect_match(y$detail[2], "file system")
  expect_identical(digest::digest(y$to[1], algo = "sha256", file = TRUE), x$checksum[1])
  # A second run finds the first photo present, and the second still may not replace it.
  y <- flk_organise_rename(x, s$to, folder = NULL, name = "site", overwrite = TRUE)
  expect_identical(y$status, c("present", "name_clash"))
  expect_identical(digest::digest(y$to[1], algo = "sha256", file = TRUE), x$checksum[1])
  # One photo's bytes under the two spellings is placed once.
  unlink(y$to[1])
  twin <- file.path(s$photos, "site_b", "IMG_0001.JPG")
  file.copy(x$path[1], twin)
  x2 <- flk_index_read(s$photos)
  rows <- rows_of(x2, c("/photos/site_a/IMG_0001.JPG", "site_b/IMG_0001.JPG"), site = c(composed, decomposed))
  y <- flk_organise_rename(rows, s$to, folder = NULL, name = "site")
  expect_identical(y$status, c("copied", "same_bytes"))
})

test_that("reorganising in place never overwrites one of the photos being placed", {
  # Two photos' names swapped within their own folder: with overwrite = TRUE, the first copy
  # would replace the second photo before its own row copied it.
  s <- rename_setup()
  x <- rows_of(s$x, c("/photos/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG"),
               site = "site_a", new = c("IMG_0002", "IMG_0001"))
  before <- unname(tools::md5sum(x$path))
  y <- flk_organise_rename(x, s$photos, folder = "site", name = "new", overwrite = TRUE)
  expect_identical(y$status, rep("exists", 2))
  expect_match(y$detail, "one of the photos", all = TRUE)
  expect_identical(unname(tools::md5sum(x$path)), before)
})

test_that("bytes at two paths: a later path is tried when the first is not placed", {
  s <- rename_setup()
  twin <- file.path(s$photos, "site_b", "IMG_0002.JPG")
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), twin)
  x <- flk_index_read(s$photos)
  rows <- rows_of(x, c("site_a/IMG_0002.JPG", "site_b/IMG_0002.JPG"), site = "s1")
  # The first path changed after indexing, so its copy fails; the second is copied instead.
  cat("more bytes", file = rows$path[1], append = TRUE)
  y <- flk_organise_rename(rows, s$to, name = "stem")
  expect_identical(y$status, c("failed", "copied"))
  expect_identical(digest::digest(y$to[2], algo = "sha256", file = TRUE), rows$checksum[2])
  # When the first is blocked by another file, the second is tried too, and is not reported
  # as placed.
  writeLines("someone else's file", y$to[2])
  y <- flk_organise_rename(rows, s$to, name = "stem")
  expect_identical(y$status, c("exists", "exists"))
})

test_that("a numeric site is a folder written in full", {
  s <- rename_setup()
  x <- rows_of(s$x, "site_a/IMG_0002.JPG", site = 100000)
  y <- flk_organise_rename(x, s$to, name = "stem")
  expect_identical(basename(dirname(y$to)), "100000")
})

test_that("a later path of the same bytes uses the first path's folders, not its own", {
  # Names grouped in any case: the second row's folder is spelled "A", the first's "a". On a
  # case-sensitive disk, checking "A" and copying into "a" would write through a link at "a".
  skip_on_os("windows")
  s <- rename_setup()
  twin <- file.path(s$photos, "site_b", "IMG_0002.JPG")
  file.copy(file.path(s$photos, "site_a", "IMG_0002.JPG"), twin)
  x <- flk_index_read(s$photos)
  rows <- rows_of(x, c("site_a/IMG_0002.JPG", "site_b/IMG_0002.JPG"), site = c("a", "A"))
  elsewhere <- withr::local_tempdir()
  file.symlink(elsewhere, file.path(s$to, "a"))
  y <- flk_organise_rename(rows, s$to, name = "stem")
  expect_identical(y$status, c("exists", "exists"))
  expect_identical(list.files(elsewhere, all.files = TRUE, no.. = TRUE), character(0))
})
