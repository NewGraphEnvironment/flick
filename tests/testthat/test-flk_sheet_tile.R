# flk_sheet_tile() makes one image of each site's views. The old code picked six views by a
# naming habit in a fixed order and two fixed columns, forced every photo to one shape
# (`560x420!`), squashing a portrait; left a gap for a missing view and added a panel for a
# repeated one without a word; and wrote its image into the folder it read
# (research/boundary.md). Here the views and layout are arguments, each photo keeps its shape, a
# missing or repeated view is a row, and the image goes where the caller says.

test_that("four views tile in a two-by-two layout, in the order given", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(40, 30))
  expect_identical(nrow(y), 1L)
  expect_identical(y$status, "written")
  expect_identical(c(y$width, y$height), c(80L, 60L))
  expect_identical(y$media_type, "image/jpeg")
  expect_identical(y$path, file.path(s$to, "site_a.jpg"))
  expect_identical(y$checksum, digest::digest(y$path, algo = "sha256", file = TRUE))
  expect_identical(y$project, "example")
  expect_true(is.na(y$detail))
  # Each panel names the photo it shows, by checksum, in panel order.
  want <- vapply(sheet_files, function(f) row_of(s$x, f)$checksum, character(1), USE.NAMES = FALSE)
  expect_identical(y$sources[[1]], stats::setNames(want, sheet_views))
  # Nothing is written into the photos' folders.
  expect_identical(nrow(flk_index_read(s$photos)), nrow(s$x))
})

test_that("portrait and landscape photos keep their shapes", {
  s <- sheet_setup()
  # A square panel, a shape neither photo has, so a photo squashed to fill it, as the old code
  # did, would leave no band of background.
  y <- flk_sheet_tile(
    s$x, s$links, c("upstream", "outlet"), s$to, panel = c(40, 40), format = "png", background = "#FF00FF"
  )
  a <- rgb_of(y$path)
  magenta <- c(255L, 0L, 255L)
  # Upstream, upright 24 x 32, fits as 30 x 40, centred: bands left and right, photo between.
  expect_true(all_colour(a, 1:4, magenta))
  expect_true(all_colour(a, 37:40, magenta))
  expect_false(all_colour(a, 20, magenta))
  # Outlet, 30 x 20, fits as 40 x 27, centred: bands above and below, photo between.
  rows_colour <- function(rows) all(a[1, 41:80, rows] == 255L & a[2, 41:80, rows] == 0L & a[3, 41:80, rows] == 255L)
  expect_true(rows_colour(1:5))
  expect_true(rows_colour(36:40))
  expect_false(rows_colour(20))
  expect_false(all_colour(a, 41, magenta))
})

test_that("by_row = FALSE fills columns, and ncol sets the grid", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, ncol = 4, panel = c(10, 10))
  expect_identical(c(y$width, y$height), c(40L, 10L))
  # Four views in three columns: two rows, two cells empty. Row by row they are the last two of
  # the bottom row; column by column, the whole third column.
  cell_empty <- function(a, col, row) {
    xs <- (col - 1) * 10 + 1:10
    ys <- (row - 1) * 10 + 1:10
    all(a[1, xs, ys] == 255L & a[2, xs, ys] == 0L & a[3, xs, ys] == 255L)
  }
  tile <- function(by_row) {
    flk_sheet_tile(
      s$x, s$links, sheet_views, s$to, ncol = 3, panel = c(10, 10), format = "png",
      background = "#FF00FF", by_row = by_row, overwrite = TRUE
    )
  }
  y <- tile(by_row = FALSE)
  expect_identical(c(y$width, y$height), c(30L, 20L))
  a <- rgb_of(y$path)
  expect_true(cell_empty(a, 3, 1))
  expect_true(cell_empty(a, 3, 2))
  expect_false(cell_empty(a, 2, 2))
  a <- rgb_of(tile(by_row = TRUE)$path)
  expect_false(cell_empty(a, 3, 1))
  expect_true(cell_empty(a, 2, 2))
  expect_true(cell_empty(a, 3, 2))
})

test_that("a missing view is reported and no image is written, unless a blank panel is asked for", {
  s <- sheet_setup()
  views <- c(sheet_views, "road")
  y <- flk_sheet_tile(s$x, s$links, views, s$to, panel = c(10, 10))
  expect_identical(y$status, "view_missing")
  expect_match(y$detail, "no photo shows view road", fixed = TRUE)
  expect_true(is.na(y$checksum))
  expect_identical(unname(is.na(y$sources[[1]])), c(FALSE, FALSE, FALSE, FALSE, TRUE))
  expect_length(list.files(s$to), 0L)

  y <- flk_sheet_tile(s$x, s$links, views, s$to, panel = c(10, 10), blank = TRUE)
  expect_identical(y$status, "written")
  expect_identical(c(y$width, y$height), c(20L, 30L))
  expect_match(y$detail, "road, so its panel is blank", fixed = TRUE)
})

test_that("a site no named view shows gets no image, blank or not", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, c("road", "barrel"), s$to, panel = c(10, 10), blank = TRUE)
  expect_identical(y$status, "view_missing")
  expect_length(list.files(s$to), 0L)
})

test_that("a missing view is reported before any photo is read", {
  # The one view shown is an unreadable photo; the other is missing. The missing view is what
  # the site reports, since its photos are not read once its views stop it.
  s <- sheet_setup("site_b/truncated.jpg", view = "upstream")
  y <- flk_sheet_tile(s$x, s$links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status, "view_missing")
  # With a blank panel asked for, the photo is read, and it is unreadable.
  y <- flk_sheet_tile(s$x, s$links, sheet_views[1:2], s$to, panel = c(10, 10), blank = TRUE)
  expect_identical(y$status, "unreadable")
})

test_that("a site stopped by its views takes no name", {
  s <- sheet_setup(c(sheet_files[1:2], "site_b/truncated.jpg"), view = c(sheet_views[1:2], "road"))
  # Site_A shows both views. site_a, which a case-blind file system names as Site_A, shows only
  # upstream and an unreadable photo of a view not asked for.
  links <- rbind(transform(s$links[1:2, ], site = "Site_A"), transform(s$links[c(1, 3), ], site = "site_a"))
  y <- flk_sheet_tile(s$x, links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status[y$site == "site_a"], "view_missing")
  expect_identical(y$status[y$site == "Site_A"], "written")
  # Given both views, site_a takes the name too, and neither is written.
  links <- rbind(links, transform(s$links[2, ], site = "site_a"))
  to <- withr::local_tempdir()
  y <- flk_sheet_tile(s$x, links, sheet_views[1:2], to, panel = c(10, 10))
  expect_identical(y$status, c("name_clash", "name_clash"))
  expect_length(list.files(to), 0L)
})

test_that("a repeated view stops the image, blank or not", {
  files <- c(sheet_files, "site_b/no_exif.jpg")
  s <- sheet_setup(files, view = c(sheet_views, "outlet"))
  for (b in c(FALSE, TRUE)) {
    y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(10, 10), blank = b)
    expect_identical(y$status, "view_repeated")
    expect_match(y$detail, "more than one photo shows view outlet", fixed = TRUE)
    expect_true(is.na(y$sources[[1]][["outlet"]]))
  }
  expect_length(list.files(s$to), 0L)
})

test_that("a view not asked for is left out, not a stop", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status, "written")
  expect_named(y$sources[[1]], sheet_views[1:2])
})

test_that("each site is its own row, and one that cannot be read stops no other", {
  files <- c(sheet_files[1:2], "site_b/no_offset.jpg", "site_c/photo.png")
  s <- sheet_setup(files, site = c("site_a", "site_a", "site_b", "site_b"), view = rep(sheet_views[1:2], 2))
  # site_b's photo of upstream is changed after it was indexed.
  writeBin(as.raw(1:10), row_of(s$x, "site_b/no_offset.jpg")$path)
  # Rows are ordered by project and site, whatever the order of `links`.
  y <- flk_sheet_tile(s$x, s$links[4:1, ], sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$site, c("site_a", "site_b"))
  expect_identical(y$status, c("written", "failed"))
  expect_match(y$detail[2], "changed since it was indexed", fixed = TRUE)
  expect_identical(list.files(s$to), "site_a.jpg")
})

test_that("a photo magick cannot read is unreadable", {
  # truncated.jpg is indexed as a JPEG, so it is linked, and magick refuses it.
  s <- sheet_setup(c(sheet_files[1], "site_b/truncated.jpg"), view = sheet_views[1:2])
  y <- flk_sheet_tile(s$x, s$links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status, "unreadable")
  expect_match(y$detail, "view downstream", fixed = TRUE)
  expect_length(list.files(s$to), 0L)
  # A row whose media type is not an image is refused before magick is asked.
  bad <- s$x
  bad$media_type[bad$checksum == s$links$checksum[2]] <- "text/plain"
  y <- flk_sheet_tile(bad, s$links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status, "unreadable")
  expect_match(y$detail, "text/plain", fixed = TRUE)
  bad$media_type[bad$checksum == s$links$checksum[2]] <- NA
  y <- flk_sheet_tile(bad, s$links, sheet_views[1:2], s$to, panel = c(10, 10))
  expect_identical(y$status, "unreadable")
  expect_match(y$detail, "no media type", fixed = TRUE)
})

test_that("a second run is present, and nothing is overwritten unless asked", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(10, 10), format = "png")
  expect_identical(y$status, "written")
  expect_identical(flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(10, 10), format = "png")$status, "present")
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(12, 10), format = "png")
  expect_identical(y$status, "exists")
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(12, 10), format = "png", overwrite = TRUE)
  expect_identical(y$status, "overwritten")
  expect_identical(y$checksum, digest::digest(y$path, algo = "sha256", file = TRUE))
})

test_that("a photo in x is never replaced", {
  s <- sheet_setup()
  # A site named for a photo, in the photo's own folder: the image's target is the photo itself,
  # site_b/no_exif.jpg, on any file system.
  links <- s$links
  links$site <- "no_exif"
  photo <- row_of(s$x, "site_b/no_exif.jpg")$path
  before <- tools::md5sum(photo)
  y <- flk_sheet_tile(s$x, links, sheet_views, dirname(photo), panel = c(10, 10), format = "jpg", overwrite = TRUE)
  expect_identical(y$status, "exists")
  expect_match(y$detail, "one of the photos in x", fixed = TRUE)
  expect_identical(tools::md5sum(photo), before)
})

test_that("a name the file system alone takes as another's keeps the earlier image", {
  skip_if_not_utf8()
  s <- sheet_setup()
  nfc <- paste0("caf", e_acute)
  nfd <- "cafe\u0301"
  # Only where the file system takes the two spellings as one name.
  probe <- withr::local_tempdir()
  file.create(file.path(probe, nfc))
  skip_if_not(file.exists(file.path(probe, nfd)), "the file system tells the two spellings apart")
  links <- rbind(transform(s$links, site = nfc), transform(s$links, site = nfd))
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10))
  expect_setequal(y$status, c("written", "name_clash"))
  expect_match(y$detail[y$status == "name_clash"], "earlier site's image", fixed = TRUE)
  expect_length(list.files(s$to), 1L)
})

test_that("the image holds none of the photos' metadata", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links, sheet_views, s$to, panel = c(10, 10))
  back <- flk_index_read(y$path)
  expect_true(is.na(back$time_local))
  expect_true(is.na(back$gps_lat))
  expect_true(is.na(back$camera))
})

test_that("names come from the columns given, and are refused when unsafe or shared", {
  s <- sheet_setup()
  two <- rbind(s$links, transform(s$links, project = "other"))
  y <- flk_sheet_tile(s$x, two, sheet_views, s$to, panel = c(10, 10))
  expect_identical(y$status, c("name_clash", "name_clash"))
  expect_length(list.files(s$to), 0L)
  y <- flk_sheet_tile(s$x, two, sheet_views, s$to, panel = c(10, 10), name = c("project", "site"))
  expect_identical(y$status, c("written", "written"))
  expect_identical(basename(y$path), c("example_site_a.jpg", "other_site_a.jpg"))

  links <- s$links
  links$site <- "a/b"
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10))
  expect_identical(y$status, "bad_name")
  expect_true(is.na(y$path))
  # Its views are checked first: a site that also lacks a view reports that.
  y <- flk_sheet_tile(s$x, links, c(sheet_views, "road"), s$to, panel = c(10, 10))
  expect_identical(y$status, "view_missing")

  links <- s$links
  links$project <- NA_character_
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10), name = c("project", "site"))
  expect_identical(y$status, "no_name")
  y <- flk_sheet_tile(s$x, links, c(sheet_views, "road"), s$to, panel = c(10, 10), name = c("project", "site"))
  expect_identical(y$status, "view_missing")
  # A blank project is missing too, and a numeric one is written in full.
  links$project <- " "
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10), name = "project")
  expect_identical(y$status, "no_name")
  links$project <- 100000
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10), name = c("project", "site"))
  expect_identical(basename(y$path), "100000_site_a.jpg")
  expect_identical(y$status, "written")

  # Names that differ only in case are one name on a case-blind file system, so neither is used.
  links <- rbind(s$links, transform(s$links, site = "SITE_A"))
  to <- withr::local_tempdir()
  y <- flk_sheet_tile(s$x, links, sheet_views, to, panel = c(10, 10))
  expect_identical(y$status, c("name_clash", "name_clash"))
  expect_length(list.files(to), 0L)
})

test_that("links with no site give no rows", {
  s <- sheet_setup()
  y <- flk_sheet_tile(s$x, s$links[0, ], sheet_views, s$to, panel = c(10, 10))
  expect_identical(nrow(y), 0L)
  expect_named(y, names(flk_proto_sheet()))
  # A link with no site is not tiled; the others are.
  links <- s$links
  links$site[4] <- NA
  y <- flk_sheet_tile(s$x, links, sheet_views[1:3], s$to, panel = c(10, 10))
  expect_identical(y$site, "site_a")
  links$site <- NA
  expect_identical(nrow(flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10))), 0L)
})

test_that("links with no project column give a missing project", {
  s <- sheet_setup()
  links <- s$links[setdiff(names(s$links), "project")]
  y <- flk_sheet_tile(s$x, links, sheet_views, s$to, panel = c(10, 10))
  expect_true(is.na(y$project))
  expect_identical(y$status, "written")
})

test_that("arguments are checked", {
  s <- sheet_setup()
  f <- function(...) flk_sheet_tile(s$x, s$links, ...)
  expect_error(flk_sheet_tile(s$x, s$links, sheet_views), class = "flick_error_to")
  expect_error(f(sheet_views, file.path(s$to, "none")), class = "flick_error_to")
  expect_error(f(c("a", "a"), s$to), class = "flick_error_views")
  expect_error(f(sheet_views, s$to, panel = 10), class = "flick_error_panel")
  expect_error(f(sheet_views, s$to, panel = c(10, 0)), class = "flick_error_panel")
  expect_error(f(sheet_views, s$to, ncol = 0), class = "flick_error_ncol")
  expect_error(f(sheet_views, s$to, ncol = 1.5), class = "flick_error_ncol")
  expect_error(f(sheet_views, s$to, name = "view"), class = "flick_error_name")
  expect_error(
    flk_sheet_tile(s$x, s$links[setdiff(names(s$links), "project")], sheet_views, s$to, name = "project"),
    class = "flick_error_name"
  )
  expect_error(f(sheet_views, s$to, format = "gif"), class = "flick_error_format")
  expect_error(f(sheet_views, s$to, background = "not a colour"), class = "flick_error_background")
  expect_error(flk_sheet_tile(s$x[1], s$links, sheet_views, s$to), class = "flick_error_x")
  expect_error(flk_sheet_tile(s$x, s$links[1], sheet_views, s$to), class = "flick_error_links")
})

test_that("without magick the call is refused, naming it", {
  s <- sheet_setup()
  local_mocked_bindings(pkg_available = function(pkg) FALSE)
  expect_error(flk_sheet_tile(s$x, s$links, sheet_views, s$to), class = "flick_error_missing")
})
