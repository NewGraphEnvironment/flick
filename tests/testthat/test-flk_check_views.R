# flk_check_views() reports, for each site, the views a caller names that are missing or
# repeated. The old code wrote six views into its pattern, listed sites from folders, found a
# repeat by a column turning into a list, and turned site ids into numbers, so a site named
# with letters became NA and "007" became 7 (research/boundary.md). Here the views are an
# argument with no default, and a site id is text.

views_of <- function(y, problem) y[y$problem == problem, ]

test_that("a site with every view gives no row", {
  s <- views_setup(data.frame(
    file = c("photos/site_a/IMG_0001.JPG", "/IMG_0002.JPG"),
    site = "site_a", view = c("upstream", "downstream")
  ))
  y <- flk_check_views(s$x, s$links, views = c("upstream", "downstream"))
  expect_identical(y, flick:::flk_proto_checks(0L))
})

test_that("a missing view is a row with no paths", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"))
  y <- flk_check_views(s$x, s$links, views = c("upstream", "downstream", "outlet"))
  expect_identical(y$problem, c("view_missing", "view_missing"))
  expect_identical(y$view, c("downstream", "outlet"))
  expect_identical(y$site, c("site_a", "site_a"))
  expect_identical(y$project, c("example", "example"))
  expect_identical(lengths(y$paths), c(0L, 0L))
  expect_true(all(y$check == "views"))
})

test_that("a repeated view is a row with the paths of every file repeating it", {
  s <- views_setup(data.frame(
    file = c("photos/site_a/IMG_0001.JPG", "/IMG_0002.JPG", "/site_1(2).v2.JPG"),
    site = "site_a", view = "upstream"
  ))
  y <- flk_check_views(s$x, s$links, views = "upstream")
  expect_identical(y$problem, "view_repeated")
  expect_identical(y$view, "upstream")
  expect_length(y$paths[[1]], 3L)
  expect_true(all(file.exists(y$paths[[1]])))
})

test_that("one photo's bytes at two paths at one view is not a repeat", {
  photos <- photos_copy()
  dir.create(file.path(photos, "site_a", "again"))
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(photos, "site_a", "again"))
  s <- views_setup(
    data.frame(
      file = c("photos/site_a/IMG_0001.JPG", "again/IMG_0001.JPG"),
      site = "site_a", view = "upstream"
    ),
    photos
  )
  expect_identical(nrow(flk_check_views(s$x, s$links, views = "upstream")), 0L)
  # flk_index_link() gives that photo one link; links from two form records give it two, and
  # it is still one photo.
  expect_identical(nrow(s$links), 1L)
  two <- rbind(s$links, s$links)
  two$record_id <- c(1L, 2L)
  expect_identical(nrow(flk_check_views(s$x, two, views = "upstream")), 0L)
})

test_that("a site id that is not a number is reported under its own name", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "07a", view = "upstream"))
  y <- flk_check_views(s$x, s$links, views = "upstream", sites = c("07a", "007", "site_b"))
  empty <- views_of(y, "site_empty")
  expect_identical(empty$site, c("007", "site_b"))
  expect_identical(empty$project, c("example", "example"))
  expect_identical(lengths(empty$paths), c(0L, 0L))
  expect_false("07a" %in% y$site)
})

test_that("a site with no photos is one row, not one per view", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"))
  y <- flk_check_views(s$x, s$links, views = c("upstream", "downstream"), sites = "site_z")
  expect_identical(nrow(views_of(y, "site_empty")), 1L)
  expect_false("site_z" %in% views_of(y, "view_missing")$site)
  # Linked sites are checked whether or not `sites` names them.
  expect_identical(views_of(y, "view_missing")$site, "site_a")
})

test_that("a view the caller did not name, and a link with no site or no view, are rows", {
  s <- views_setup(data.frame(
    file = c("photos/site_a/IMG_0001.JPG", "/IMG_0002.JPG", "/site_1(2).v2.JPG"),
    site = c("site_a", NA, "site_b"),
    view = c("upstrem", "upstream", NA)
  ))
  y <- flk_check_views(s$x, s$links, views = "upstream")
  expect_identical(views_of(y, "view_unnamed")$view, "upstrem")
  expect_identical(views_of(y, "view_unnamed")$site, "site_a")
  expect_match(views_of(y, "no_site")$paths[[1]], "/IMG_0002.JPG$")
  expect_identical(views_of(y, "no_site")$view, "upstream")
  expect_match(views_of(y, "no_view")$paths[[1]], "site_1\\(2\\)\\.v2\\.JPG$")
  expect_identical(views_of(y, "no_view")$site, "site_b")
  # The misspelt view does not count as upstream, so upstream is missing at site_a.
  expect_identical(views_of(y, "view_missing")$site, c("site_a", "site_b"))
})

test_that("a view's paths are every path holding the bytes, a copy elsewhere included", {
  photos <- photos_copy()
  file.copy(file.path(photos, "site_a", "IMG_0001.JPG"), file.path(photos, "site_b"))
  s <- views_setup(
    data.frame(
      file = c("photos/site_a/IMG_0001.JPG", "/IMG_0002.JPG"),
      site = "site_a", view = "upstream"
    ),
    photos
  )
  y <- flk_check_views(s$x, s$links, views = "upstream")
  expect_length(y$paths[[1]], 3L)
  expect_true(any(endsWith(y$paths[[1]], "site_b/IMG_0001.JPG")))
})

test_that("views are matched as written, case and all", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "Upstream"))
  y <- flk_check_views(s$x, s$links, views = "upstream")
  expect_setequal(y$problem, c("view_missing", "view_unnamed"))
})

test_that("links from several projects are checked apart", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"))
  other <- s$links
  other$project <- "other"
  links <- rbind(s$links, other)
  y <- flk_check_views(s$x, links, views = c("upstream", "outlet"))
  expect_identical(y$project, c("example", "other"))
  expect_error(
    flk_check_views(s$x, links, views = "upstream", sites = "site_b"),
    class = "flick_error_sites"
  )
})

test_that("no links and no sites give no rows; no links and a site give that site", {
  x <- flk_index_read(photos_copy())
  links <- flick:::flk_proto_links(0L)
  expect_identical(flk_check_views(x, links, views = "upstream"), flick:::flk_proto_checks(0L))
  y <- flk_check_views(x, links, views = "upstream", sites = "site_a")
  expect_identical(y$problem, "site_empty")
  expect_true(is.na(y$project))
})

test_that("bad arguments are refused", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"))
  expect_error(flk_check_views(s$x, s$links))
  expect_error(flk_check_views(s$x, s$links, views = character(0)))
  expect_error(flk_check_views(s$x, s$links, views = NA_character_))
  expect_error(flk_check_views(s$x, s$links, views = 1))
  expect_error(flk_check_views(s$x, s$links, views = c("a", "a")), class = "flick_error_views")
  expect_error(flk_check_views(s$x, s$links, views = "a", sites = 7))
  expect_error(flk_check_views(s$x, s$links, views = "a", sites = c("b", "b")), class = "flick_error_sites")
  expect_error(flk_check_views(s$x, s$links[c("checksum", "site")], views = "a"), class = "flick_error_links")
  # A link to bytes no row of x holds: its paths cannot be named.
  stray <- s$links
  stray$checksum <- strrep("0", 64)
  expect_error(flk_check_views(s$x, stray, views = "upstream"), class = "flick_error_links")
})

test_that("the family's three results bind together", {
  s <- views_setup(data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"))
  all <- rbind(
    flk_check_read(s$x), flk_check_duplicates(s$x),
    flk_check_views(s$x, s$links, views = c("upstream", "outlet"))
  )
  expect_setequal(unique(all$check), c("read", "duplicates", "views"))
  expect_identical(names(all), names(flick:::flk_proto_checks(0L)))
  expect_type(all$paths, "list")
})

test_that("a blank site or view, as a CSV round trip writes one, is missing", {
  s <- views_setup(data.frame(
    file = c("photos/site_a/IMG_0001.JPG", "/IMG_0002.JPG"),
    site = "site_a", view = c("upstream", "downstream")
  ))
  links <- s$links
  links$site[links$view == "downstream"] <- ""
  links$view[links$view == "upstream"] <- ""
  y <- flk_check_views(s$x, links, views = c("upstream", "downstream"))
  expect_true(all(c("no_site", "no_view") %in% y$problem))
  expect_false("" %in% c(y$site, y$view))
  stray <- s$links
  stray$checksum[1] <- ""
  expect_error(flk_check_views(s$x, stray, views = "upstream"), class = "flick_error_links")
})

test_that("rows read back from a CSV, under a non-ASCII folder, give the same rows", {
  skip_if_not_utf8()
  s <- views_setup(
    data.frame(file = "photos/site_a/IMG_0001.JPG", site = "site_a", view = "upstream"),
    photos = photos_copy_non_ascii()
  )
  # A second photo at the same view, so the row has paths to sort.
  extra <- data.frame(path = row_of(s$x, "/site_a/IMG_0002.JPG")$path, site = "site_a", view = "upstream")
  links <- rbind(s$links, suppressWarnings(flk_index_link(s$x, "example", extra)))
  back <- csv_round_trip(s$x)
  expect_true(all(Encoding(back$path) == "unknown"))
  y <- flk_check_views(back, links, views = c("upstream", "downstream"))
  expect_identical(y, flk_check_views(s$x, links, views = c("upstream", "downstream")))
  expect_identical(sort(y$problem), c("view_missing", "view_repeated"))
})

test_that("in a C locale, a site and a view under two marks are one site and one view", {
  site <- two_marks(paste0("site_", e_acute))
  view <- two_marks(paste0("amont_", e_acute))
  x <- data.frame(path = c("/p/a.jpg", "/p/b.jpg"), checksum = c("aa", "bb"))
  links <- data.frame(
    checksum = c("aa", "bb"), project = "example",
    site = c(site$unknown, site$utf8), view = c(view$unknown, view$utf8)
  )
  local_c_locale()
  expect_no_warning(y <- flk_check_views(x, links, views = enc2utf8(paste0("amont_", e_acute))))
  expect_identical(y$problem, "view_repeated")
  expect_identical(lengths(y$paths), 2L)
})

test_that("a site that is not valid UTF-8 is checked like any other", {
  x <- data.frame(path = "/p/a.jpg", checksum = "aa")
  links <- data.frame(checksum = "aa", project = "example", site = name_not_utf8(), view = "up")
  expect_no_warning(y <- flk_check_views(x, links, views = c("up", "down")))
  expect_identical(y$problem, "view_missing")
})

test_that("in a C locale, a view or site named twice under two marks is refused", {
  v <- two_marks(paste0("d", e_acute))
  s <- two_marks(paste0("s", e_acute))
  x <- data.frame(path = "/p/a.jpg", checksum = "aa")
  links <- data.frame(checksum = "aa", project = "e", site = "s", view = "up")
  local_c_locale()
  expect_error(flk_check_views(x, links, views = c("up", v$utf8, v$unknown)), class = "flick_error_views")
  expect_error(flk_check_views(x, links, views = "up", sites = c(s$utf8, s$unknown)), class = "flick_error_sites")
})
