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
  expect_identical(y$detail[2], "3 paths are named img_0001.jpg, with 2 different checksums")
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

test_that("a symbolic link to a file is not a copy of it", {
  # The index records the link when it lists the files (#11); the check reads that row, not
  # the disk. A link holds no bytes of its own, so keeping one path and deleting the rest
  # must never be a choice between a file and a link to it.
  skip_on_os("windows")
  photos <- photos_copy()
  src <- file.path(photos, "site_a", "IMG_0002.JPG")
  link <- file.path(photos, "site_b", "linked.jpg")
  stopifnot(file.symlink(src, link))
  x <- flk_index_read(photos)
  expect_false("same_bytes" %in% flk_check_duplicates(x)$problem)
  # With a real copy beside them, the two files are the copies, and the link is not listed;
  # the sentence says a link has these bytes, since deleting its target leaves it dangling.
  copy <- file.path(photos, "site_c", "copy.jpg")
  file.copy(src, copy)
  bytes <- dupes_of(flk_check_duplicates(flk_index_read(photos)), "same_bytes")
  expect_identical(bytes$paths[[1]], sort(c(src, copy), method = "radix"))
  expect_identical(bytes$detail, "2 paths have the same bytes; 1 symbolic link has them too")
})

test_that("a file reached through a linked folder still reads as a copy, as documented", {
  # Only a link at the end of a path is marked (#11): a folder given as a link to another
  # listed folder gives every file twice, both rows with no `symlink`.
  skip_on_os("windows")
  photos <- photos_copy()
  site_a <- file.path(photos, "site_a")
  alias <- file.path(dirname(photos), "alias")
  stopifnot(file.symlink(site_a, alias))
  x <- flk_index_read(c(site_a, alias), contains = "IMG_0002")
  expect_true(all(is.na(x$symlink)))
  bytes <- dupes_of(flk_check_duplicates(x), "same_bytes")
  expect_identical(bytes$paths[[1]], file.path(c(alias, site_a), "IMG_0002.JPG"))
})

test_that("a path is a link if any of its rows says so", {
  # Two readings of one path, before and after the file was replaced by a link to its copy.
  rows <- data.frame(
    path = c("a/IMG_1.JPG", "a/IMG_1.JPG", "b/IMG_1.JPG"),
    checksum = strrep("a", 64),
    symlink = c(NA, "../b/IMG_1.JPG", NA)
  )
  expect_false("same_bytes" %in% flk_check_duplicates(rows)$problem)
  # A reading that found a link leading nowhere (no checksum) still marks its path.
  rows <- data.frame(
    path = c("p/IMG_1.JPG", "p/IMG_1.JPG", "q/IMG_1.JPG"),
    checksum = c(strrep("a", 64), NA, strrep("a", 64)),
    symlink = c(NA, "../gone.JPG", NA)
  )
  expect_false("same_bytes" %in% flk_check_duplicates(rows)$problem)
  # A link with no path marks no other row with no path.
  rows <- data.frame(
    path = c(NA, NA, NA, "q/IMG_1.JPG"),
    checksum = strrep("a", 64),
    symlink = c("../x.JPG", NA, NA, NA)
  )
  expect_identical(dupes_of(flk_check_duplicates(rows), "same_bytes")$paths[[1]], c("q/IMG_1.JPG", NA))
  # Two links, one written two ways, beside two copies: counted as two links.
  rows <- data.frame(
    path = c("a/x.JPG", "b/x.JPG", "c/l.JPG", "c/./l.JPG", "d/m.JPG"),
    checksum = strrep("a", 64),
    symlink = c(NA, NA, "../a/x.JPG", "../a/x.JPG", "../b/x.JPG")
  )
  expect_identical(
    dupes_of(flk_check_duplicates(rows), "same_bytes")$detail,
    "2 paths have the same bytes; 2 symbolic links have them too"
  )
})

test_that("links are judged from the rows: a link keeps its name and its spellings", {
  sum_a <- strrep("a", 64)
  sum_b <- strrep("b", 64)
  rows <- data.frame(
    path = c("a/IMG_1.JPG", "b/IMG_1.JPG", "b/./IMG_1.JPG", "c/IMG_9.JPG"),
    checksum = c(sum_a, sum_b, sum_b, sum_b),
    symlink = c(NA, "../c/IMG_9.JPG", "../c/IMG_9.JPG", NA)
  )
  y <- flk_check_duplicates(rows)
  # One real file with bytes b: no copies.
  expect_false("same_bytes" %in% y$problem)
  # The link written two ways is still one path written two ways.
  expect_identical(dupes_of(y, "same_path")$paths[[1]], c("b/./IMG_1.JPG", "b/IMG_1.JPG"))
  # A name matcher still finds the link, so it is in the name's row.
  expect_identical(dupes_of(y, "same_name")$paths[[1]], c("a/IMG_1.JPG", "b/./IMG_1.JPG", "b/IMG_1.JPG"))
  # A blank symlink (a CSV round trip writes NA as "") is no link, and with no column every
  # path is a file, as before.
  rows$symlink <- c("", "", "", "")
  expect_identical(dupes_of(flk_check_duplicates(rows), "same_bytes")$detail, "2 paths have the same bytes")
  rows$symlink <- NULL
  expect_identical(dupes_of(flk_check_duplicates(rows), "same_bytes")$detail, "2 paths have the same bytes")
})

test_that("a folder listed twice is one path written two ways, not copies", {
  photos <- photos_copy()
  site_a <- file.path(photos, "site_a")
  y <- flk_check_duplicates(flk_index_read(c(site_a, file.path(site_a, "."))))
  expect_false("same_bytes" %in% y$problem)
  same <- dupes_of(y, "same_path")
  expect_identical(nrow(same), 2L)
  expect_identical(lengths(same$paths), c(2L, 2L))
  expect_match(same$detail, "^one path is written 2 ways")
})

test_that("rows are judged by their text, so a path gone from disk still counts", {
  rows <- data.frame(path = c("gone/a.jpg", "gone/b.jpg"), checksum = strrep("a", 64))
  y <- flk_check_duplicates(rows)
  expect_identical(y$problem, "same_bytes")
  expect_identical(y$detail, "2 paths have the same bytes")
})

test_that("the answer does not depend on the working directory or the disk", {
  photos <- photos_copy()
  card <- withr::local_tempdir()
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(card, "DSC_0002.JPG"))
  x <- withr::with_dir(dirname(photos), flk_index_read(c("photos/site_a", card), contains = "0002"))
  expect_true("photos/site_a/IMG_0002.JPG" %in% x$path)
  here <- withr::with_dir(dirname(photos), flk_check_duplicates(x))
  expect_identical(here$problem, "same_bytes")
  expect_identical(withr::with_dir(card, flk_check_duplicates(x)), here)
  unlink(photos, recursive = TRUE)
  expect_identical(flk_check_duplicates(x), here)
})

test_that("one path written two ways with two checksums is not joined", {
  # Two snapshots of one path, read at different times: not one file with one set of bytes.
  rows <- data.frame(path = c("a/x.jpg", "a/./x.jpg"), checksum = c(strrep("a", 64), strrep("b", 64)))
  expect_false("same_path" %in% flk_check_duplicates(rows)$problem)
})

test_that("a name shared by two spellings of one path counts it once", {
  photos <- photos_copy()
  site_a <- file.path(photos, "site_a")
  x <- flk_index_read(c(site_a, file.path(site_a, "."), file.path(photos, "resized")))
  y <- dupes_of(flk_check_duplicates(x), "same_name")
  expect_identical(y$detail, "2 paths are named img_0001.jpg, with 2 different checksums")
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

test_that("only `.` and repeated slashes are joined; `..` is kept as written", {
  # `x/..` names another folder when `x` is a link, so the text cannot show where it leads.
  sum_ <- strrep("a", 64)
  rows <- data.frame(
    path = c("d/a.jpg", "d/./a.jpg", "d//a.jpg", "./d/a.jpg", "d/lnk/../a.jpg"),
    checksum = sum_
  )
  y <- flk_check_duplicates(rows)
  same <- dupes_of(y, "same_path")
  expect_identical(same$paths[[1]], sort(c("d/a.jpg", "d/./a.jpg", "d//a.jpg", "./d/a.jpg"), method = "radix"))
  bytes <- dupes_of(y, "same_bytes")
  expect_identical(bytes$detail, "2 paths have the same bytes")
  expect_true("d/lnk/../a.jpg" %in% bytes$paths[[1]])
  # An absolute path keeps its root.
  abs <- data.frame(path = c("/d/a.jpg", "d/a.jpg"), checksum = sum_)
  expect_identical(dupes_of(flk_check_duplicates(abs), "same_bytes")$detail, "2 paths have the same bytes")
})

test_that("outside a UTF-8 locale, a non-ASCII path is reported as given", {
  path <- as_unknown(paste0("/photos/", c(paste0(e_acute, ".jpg"), "b.jpg")))
  withr::local_locale(c(LC_CTYPE = "C"))
  y <- flk_check_duplicates(data.frame(path = path, checksum = "aa", size = 1))
  expect_identical(y$problem, "same_bytes")
  expect_identical(lapply(y$paths[[1]], charToRaw), lapply(path[2:1], charToRaw)) # by bytes: b before e-acute
})

test_that("rows read back from a CSV, under a non-ASCII folder, give the same rows", {
  skip_if_not_utf8()
  photos <- photos_copy_non_ascii()
  file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(photos, "site_b", "twin.jpg"))
  x <- flk_index_read(photos)
  back <- csv_round_trip(x)
  expect_true(all(Encoding(back$path) == "unknown"))
  y <- flk_check_duplicates(back)
  expect_identical(y, flk_check_duplicates(x))
  expect_true("twin.jpg" %in% basename(unlist(y$paths)))
})

# Text from two readers can hold one value under two marks, and in a C or POSIX locale R then
# compares them as different (#17).

test_that("in a C locale, one path under two marks is one path", {
  p <- two_marks(paste0("/photos/", e_acute, ".jpg"))
  x <- data.frame(path = c(p$unknown, p$utf8, "/photos/b.jpg"), checksum = "aa", size = 1)
  local_c_locale()
  expect_no_warning(y <- flk_check_duplicates(x))
  expect_identical(y$problem, "same_bytes")
  expect_identical(y$detail, "2 paths have the same bytes")
})

test_that("in a C locale, a name under two marks is one name, and a link target too", {
  a <- two_marks(paste0("/a/", e_acute, ".jpg"))$unknown
  b <- two_marks(paste0("/b/", e_acute, ".jpg"))$utf8
  target <- two_marks(paste0(e_acute, ".jpg"))
  x <- data.frame(
    path = c(a, b, "/c/l.jpg", "/d/l.jpg"), checksum = c("aa", "bb", "aa", "aa"),
    symlink = c(NA, NA, target$unknown, target$utf8)
  )
  local_c_locale()
  expect_no_warning(y <- flk_check_duplicates(x))
  nm <- y[y$problem == "same_name", ]
  expect_identical(nrow(nm), 1L) # e-acute.jpg at /a and /b; the two l.jpg share one checksum
  expect_false(any(y$problem == "same_bytes")) # /c/l.jpg and /d/l.jpg are links to /a's bytes
})

test_that("names fold case the same in every locale", {
  up <- paste0("/a/", "É", ".jpg") # E-acute, upper case
  low <- paste0("/b/", e_acute, ".jpg")
  x <- data.frame(path = as_unknown(c(up, low)), checksum = c("aa", "bb"))
  in_utf8 <- flk_check_duplicates(x)
  local_c_locale()
  y <- flk_check_duplicates(x)
  expect_identical(Sys.getlocale("LC_CTYPE"), "C") # the fold leaves the locale as it found it
  expect_identical(y$problem, in_utf8$problem)
  expect_identical(lapply(y$key, charToRaw), lapply(in_utf8$key, charToRaw))
})

test_that("a name not valid UTF-8 is compared by its bytes, in every locale", {
  bad <- name_not_utf8()
  x <- data.frame(
    path = c(file.path("/a", bad), file.path("/b", bad), "/c/F.JPG", "/d/f.jpg"),
    checksum = c("aa", "bb", "cc", "dd")
  )
  expect_no_warning(y <- flk_check_duplicates(x))
  expect_identical(y$problem, c("same_name", "same_name"))
  local_c_locale()
  expect_identical(flk_check_duplicates(x)$problem, y$problem)
})

test_that("a Latin-1 path is the same path as its UTF-8 spelling", {
  p <- paste0("/photos/", e_acute, ".jpg")
  x <- data.frame(path = c(as_latin1(p), enc2utf8(p), "/photos/b.jpg"), checksum = "aa")
  y <- flk_check_duplicates(x)
  expect_identical(y$detail, "2 paths have the same bytes")
  local_c_locale()
  expect_identical(flk_check_duplicates(x)$detail, y$detail)
})
