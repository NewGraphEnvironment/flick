# flk_organise_visit() links photos to the site of the visit they were taken during. The old
# code read one project's workbooks itself, gave the last visit an end of 23:00, broke on a
# photo in two visits, dropped videos without saying so and needed a global object
# (research/boundary.md). Here the visits are an argument, every photo left out is reported
# by path, and no zone is assumed. The function reads rows only, so most tests build them.

# Index-shaped rows for made-up files: one per path, each with its own checksum.
visit_rows <- function(path, time = NA, time_local = NA_character_, media_type = "image/jpeg") {
  n <- length(path)
  x <- flk_proto_files(n)
  x$path <- path
  x$checksum <- vapply(path, digest::digest, character(1), algo = "sha256", USE.NAMES = FALSE)
  x$size <- rep(1000, n)
  x$time <- as.POSIXct(rep_len(time, n), tz = "UTC")
  x$time_local <- rep_len(time_local, n)
  x$media_type <- rep_len(media_type, n)
  x
}

utc <- function(x) as.POSIXct(x, format = "%Y-%m-%d %H:%M:%S", tz = "UTC")

visits_two <- data.frame(
  site = c("site_a", "site_b"),
  start = utc(c("2024-06-01 09:00:00", "2024-06-01 13:00:00")),
  end = utc(c("2024-06-01 11:00:00", "2024-06-01 15:00:00"))
)

test_that("a photo between two visits is unassigned, not given to the nearer one", {
  # 11:05 is five minutes after site_a's visit and two hours before site_b's.
  x <- visit_rows(c("a.jpg", "gap.jpg", "b.jpg"), utc(c(
    "2024-06-01 10:00:00", "2024-06-01 11:05:00", "2024-06-01 14:00:00"
  )))
  w <- NULL
  links <- withCallingHandlers(
    flk_organise_visit(x, visits_two, "example"),
    flick_unassigned = function(cnd) {
      w <<- cnd
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(w$paths, "gap.jpg")
  expect_identical(nrow(links), 2L)
  expect_identical(links$site[match(x$checksum[c(1, 3)], links$checksum)], c("site_a", "site_b"))
  expect_false(x$checksum[2] %in% links$checksum)
  expect_true(all(is.na(links$view)))
  expect_identical(unique(links$project), "example")
})

test_that("a photo in visits at two sites is ambiguous and not linked", {
  visits <- data.frame(
    site = c("site_a", "site_b"),
    start = utc(c("2024-06-01 09:00:00", "2024-06-01 10:00:00")),
    end = utc(c("2024-06-01 11:00:00", "2024-06-01 12:00:00"))
  )
  x <- visit_rows(c("both.jpg", "a.jpg"), utc(c("2024-06-01 10:30:00", "2024-06-01 09:30:00")))
  expect_warning(
    links <- flk_organise_visit(x, visits, "example"),
    class = "flick_ambiguous"
  )
  w <- tryCatch(flk_organise_visit(x, visits, "example"), flick_ambiguous = function(cnd) cnd)
  expect_identical(w$paths, "both.jpg")
  expect_identical(links$checksum, x$checksum[2])
})

test_that("a photo in two overlapping visits of one site is linked to it once", {
  visits <- data.frame(
    site = c("site_a", "site_a"),
    start = utc(c("2024-06-01 09:00:00", "2024-06-01 10:00:00")),
    end = utc(c("2024-06-01 11:00:00", "2024-06-01 12:00:00"))
  )
  x <- visit_rows("both.jpg", utc("2024-06-01 10:30:00"))
  expect_no_warning(links <- flk_organise_visit(x, visits, "example"))
  expect_identical(nrow(links), 1L)
  expect_identical(links$site, "site_a")
})

test_that("a visit holds its start and its end", {
  x <- visit_rows(c("start.jpg", "end.jpg"), utc(c("2024-06-01 09:00:00", "2024-06-01 11:00:00")))
  expect_no_warning(links <- flk_organise_visit(x, visits_two, "example"))
  expect_setequal(links$checksum, x$checksum)
  expect_identical(unique(links$site), "site_a")
})

test_that("visits in another zone are compared as instants", {
  # 03:00 in Vancouver (UTC-7 in June) is 10:00 UTC, inside site_a's visit.
  visits <- visits_two
  visits$start <- as.POSIXct(c("2024-06-01 02:00:00", "2024-06-01 06:00:00"), tz = "America/Vancouver")
  visits$end <- as.POSIXct(c("2024-06-01 04:00:00", "2024-06-01 08:00:00"), tz = "America/Vancouver")
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  links <- flk_organise_visit(x, visits, "example")
  expect_identical(links$site, "site_a")
})

test_that("a photo with no offset is untimed without tz and assigned with it", {
  # 03:00 on the camera's clock, set to Vancouver time, is 10:00 UTC.
  x <- visit_rows("clock.jpg", NA, "2024-06-01T03:00:00")
  w <- tryCatch(flk_organise_visit(x, visits_two, "example"), flick_untimed = function(cnd) cnd)
  expect_s3_class(w, "flick_untimed")
  expect_identical(w$paths, "clock.jpg")
  expect_match(w$why, "no UTC offset")
  links <- flk_organise_visit(x, visits_two, "example", tz = "America/Vancouver")
  expect_identical(links$site, "site_a")
  # In UTC the same clock reads 03:00 UTC, in no visit.
  expect_warning(flk_organise_visit(x, visits_two, "example", tz = "UTC"), class = "flick_unassigned")
})

test_that("a photo's own offset wins over tz", {
  # time is the instant the file gives; tz is only for rows without one.
  x <- visit_rows("own.jpg", utc("2024-06-01 14:00:00"), "2024-06-01T07:00:00")
  links <- flk_organise_visit(x, visits_two, "example", tz = "UTC")
  expect_identical(links$site, "site_b")
})

test_that("a clock time tz skips is untimed; one it passes twice is placed only if both readings agree", {
  # Vancouver's clocks went forward at 02:00 on 2024-03-10 and back at 02:00 on 2024-11-03,
  # so 01:30 on 2024-11-03 is 08:30 UTC (PDT) and again 09:30 UTC (PST).
  year <- data.frame(site = "site_a", start = utc("2024-01-01 00:00:00"), end = utc("2024-12-31 00:00:00"))
  x <- visit_rows(c("gap.jpg", "twice.jpg", "fine.jpg"), NA,
                  c("2024-03-10T02:30:00", "2024-11-03T01:30:00", "2024-06-01T12:00:00"))
  w <- tryCatch(
    flk_organise_visit(x, year, "example", tz = "America/Vancouver"),
    flick_untimed = function(cnd) cnd
  )
  expect_identical(w$paths, "gap.jpg")
  expect_match(w$why, "does not exist")
  # Both readings of 01:30 fall in the year-long visit, so the site is not in doubt.
  links <- suppressWarnings(flk_organise_visit(x, year, "example", tz = "America/Vancouver"))
  expect_setequal(links$checksum, x$checksum[2:3])
  # A visit ending at 09:00 UTC holds the first reading and not the second.
  split <- data.frame(site = "site_a", start = utc("2024-11-03 08:00:00"), end = utc("2024-11-03 09:00:00"))
  w <- tryCatch(
    flk_organise_visit(x[2, ], split, "example", tz = "America/Vancouver"),
    flick_untimed = function(cnd) cnd
  )
  expect_identical(w$paths, "twice.jpg")
  expect_match(w$why, "twice")
})

test_that("a video is assigned as a photo is", {
  x <- visit_rows("clip.mp4", utc("2024-06-01 10:00:00"), media_type = "video/mp4")
  links <- flk_organise_visit(x, visits_two, "example")
  expect_identical(links$site, "site_a")
})

test_that("a row with no time is untimed, and an unreadable row is unlinkable", {
  x <- visit_rows(c("none.jpg", "broken.jpg", "a.jpg"), utc(c(NA, NA, "2024-06-01 10:00:00")))
  x$checksum[2] <- NA
  untimed <- NULL
  unlinkable <- NULL
  links <- withCallingHandlers(
    flk_organise_visit(x, visits_two, "example"),
    flick_untimed = function(cnd) {
      untimed <<- cnd
      invokeRestart("muffleWarning")
    },
    flick_unlinkable = function(cnd) {
      unlinkable <<- cnd
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(untimed$paths, "none.jpg")
  expect_match(untimed$why, "no time")
  expect_identical(unlinkable$paths, "broken.jpg")
  expect_identical(links$checksum, x$checksum[3])
})

test_that("visits given as text are refused, so no zone is assumed", {
  visits <- visits_two
  visits$start <- c("2024-06-01 09:00:00", "2024-06-01 13:00:00")
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  expect_error(flk_organise_visit(x, visits, "example"), class = "flick_error_visits")
  # A Date is midnight UTC whatever the zone meant, so it is refused too.
  visits$start <- as.Date(c("2024-06-01", "2024-06-01"))
  expect_error(flk_organise_visit(x, visits, "example"), class = "flick_error_visits")
  # A POSIXct made with no zone was read in this machine's zone.
  visits$start <- as.POSIXct(c("2024-06-01 09:00:00", "2024-06-01 13:00:00"))
  expect_identical(attr(visits$start, "tzone"), "")
  expect_error(flk_organise_visit(x, visits, "example"), class = "flick_error_visits")
  y <- x
  y$time <- as.POSIXct(format(y$time))
  expect_error(flk_organise_visit(y, visits_two, "example"), class = "flick_error_x")
})

test_that("POSIXlt visits are read as instants", {
  visits <- visits_two
  visits$start <- as.POSIXlt(visits$start)
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  expect_identical(flk_organise_visit(x, visits, "example")$site, "site_a")
})

test_that("a visit with no end, or an end before its start, is refused by row", {
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  visits <- visits_two
  visits$end[2] <- NA
  e <- tryCatch(flk_organise_visit(x, visits, "example"), flick_error_visits = function(cnd) cnd)
  expect_s3_class(e, "flick_error_visits")
  expect_identical(e$rows, 2L)
  visits <- visits_two
  visits$end[1] <- utc("2024-06-01 08:00:00")
  e <- tryCatch(flk_organise_visit(x, visits, "example"), flick_error_visits = function(cnd) cnd)
  expect_identical(e$rows, 1L)
  visits <- visits_two
  visits$site[1] <- " "
  e <- tryCatch(flk_organise_visit(x, visits, "example"), flick_error_visits = function(cnd) cnd)
  expect_identical(e$rows, 1L)
})

test_that("arguments are checked", {
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  expect_error(flk_organise_visit(x["path"], visits_two, "example"), class = "flick_error_x")
  expect_error(flk_organise_visit(x, visits_two["site"], "example"), class = "flick_error_visits")
  expect_error(flk_organise_visit(x, visits_two, NA_character_))
  expect_error(flk_organise_visit(x, visits_two, "example", tz = "Mars/Olympus"), class = "flick_error_tz")
  y <- x
  y$time <- format(y$time)
  expect_error(flk_organise_visit(y, visits_two, "example"), class = "flick_error_x")
})

test_that("a non-ASCII site is kept as written in a C locale", {
  local_c_locale()
  site <- paste0("r", e_acute, "serve")
  visits <- data.frame(
    site = as_unknown(site),
    start = utc("2024-06-01 09:00:00"),
    end = utc("2024-06-01 11:00:00")
  )
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  links <- flk_organise_visit(x, visits, "example")
  expect_identical(charToRaw(links$site), charToRaw(site))
})

test_that("an empty result has photo_links' columns", {
  x <- visit_rows("gap.jpg", utc("2024-06-01 12:00:00"))
  links <- suppressWarnings(flk_organise_visit(x, visits_two, "example"))
  expect_identical(nrow(links), 0L)
  expect_identical(names(links), names(flk_proto_links()))
  links <- flk_organise_visit(x[0, ], visits_two, "example")
  expect_identical(names(links), names(flk_proto_links()))
})

test_that("rows from the fixtures are assigned by the time each file gives", {
  photos <- photos_copy()
  x <- flk_index_read(file.path(photos, "site_a"))
  t <- x$time[!is.na(x$time)][1]
  stopifnot(!is.na(t))
  visits <- data.frame(site = "site_a", start = t - 60, end = t + 60)
  links <- suppressWarnings(flk_organise_visit(x, visits, "example"))
  expect_true(nrow(links) >= 1L)
  expect_identical(unique(links$site), "site_a")
})

test_that("several bad visits are refused together, with their rows", {
  # cli takes a numeric substitution as the quantity for {?s}; two rows once broke the error.
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  visits <- rbind(visits_two, visits_two)
  visits$end[c(2, 3)] <- NA
  e <- tryCatch(flk_organise_visit(x, visits, "example"), error = function(cnd) cnd)
  expect_s3_class(e, "flick_error_visits")
  expect_identical(e$rows, c(2L, 3L))
  expect_match(conditionMessage(e), "Rows 2 and 3")
})

test_that("a numeric site is written in full, not in scientific notation", {
  visits <- visits_two
  visits$site <- c(100000, 2e6)
  x <- visit_rows("a.jpg", utc("2024-06-01 10:00:00"))
  expect_identical(flk_organise_visit(x, visits, "example")$site, "100000")
})

test_that("a clock time not written YYYY-MM-DDTHH:MM:SS is not a date, not a skipped time", {
  x <- visit_rows(c("frac.jpg", "zulu.jpg"), NA, c("2024-06-01T03:00:00.50", "2024-06-01T03:00:00Z"))
  w <- tryCatch(
    flk_organise_visit(x, visits_two, "example", tz = "America/Vancouver"),
    flick_untimed = function(cnd) cnd
  )
  expect_identical(w$paths, c("frac.jpg", "zulu.jpg"))
  expect_match(w$why, "not a date", all = TRUE)
})

test_that("a clock time strptime rolls over is not a date", {
  x <- visit_rows(c("midnight.jpg", "leap.jpg"), NA, c("2024-06-01T24:00:00", "2024-06-30T23:59:60"))
  w <- tryCatch(
    flk_organise_visit(x, visits_two, "example", tz = "America/Vancouver"),
    flick_untimed = function(cnd) cnd
  )
  expect_identical(w$paths, c("midnight.jpg", "leap.jpg"))
  expect_match(w$why, "not a date", all = TRUE)
})

test_that("a clock time that is not valid text is reported, not an abort", {
  skip_if_not_utf8()
  bad <- as_unknown(rawToChar(as.raw(c(0x32, 0x30, 0x32, 0x34, 0xff))))
  x <- visit_rows(c("bad.jpg", "fine.jpg"), NA, c(bad, "2024-06-01T03:00:00"))
  w <- NULL
  links <- withCallingHandlers(
    flk_organise_visit(x, visits_two, "example", tz = "America/Vancouver"),
    flick_untimed = function(cnd) {
      w <<- cnd
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(w$paths, "bad.jpg")
  expect_identical(links$checksum, x$checksum[2])
})
