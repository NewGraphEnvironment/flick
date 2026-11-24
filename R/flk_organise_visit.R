#' Link photos to the site of the visit they were taken during
#'
#' Assigns each photo to a site from a table of visits, by when it was taken, and returns
#' crate's `photo_links` rows, as [flk_index_link()] does, so the result can be checked with
#' [flk_check_views()] and placed with [flk_organise_rename()] before or instead of anything
#' else. Nothing is guessed: a photo outside every visit is not given to the nearest, a photo
#' in visits at two sites is given to neither, and a photo whose instant is not known is not
#' given one. Each is reported by path.
#'
#' The function reads the rows it is given and never the disk, so its answer is the same
#' wherever and whenever it runs.
#'
#' @section Time:
#' A visit runs from `start` to `end`, both included, and each must be an instant
#' (`POSIXct`), in any zone. Text and dates are refused rather than read in the machine's
#' zone. A visit with no start or no end is refused: no end is supplied.
#'
#' A photo's instant is its `time`, which [flk_index_read()] gives only where the file says
#' its offset from UTC. Many cameras write no offset; for those rows, `tz` names the zone the
#' camera's clock was set to, and `time_local` is read in it. A clock time that zone skips
#' (when clocks go forward) or passes twice (when they go back) gives no single instant, so
#' that photo is reported, not placed, unless both readings of a time passed twice fall in
#' the same one site. With no `tz`, a photo with no offset is reported.
#'
#' Instants are compared as instants, so visits and photos may be in different zones. A
#' `POSIXct` with no zone (as `as.POSIXct("2024-06-01 09:00")` makes) is refused, since R
#' made it in this machine's zone. [flk_index_read()] reads no time from most videos (it
#' reads no QuickTime `CreateDate`), so those rows are reported as untimed.
#'
#' @param x A data frame from [flk_index_read()], or any with `path`, `checksum` and `time`
#'   (`POSIXct`), and optionally `time_local` and `media_type`. Rows with no checksum, or
#'   where the column exists no media type, are not a readable photo and are not linked.
#' @param visits A data frame with one row per visit: `site`, and `start` and `end` as
#'   `POSIXct`.
#' @param project A string: the dataset the photos belong to.
#' @param tz A string, or `NULL`: the time zone (an Olson name such as
#'   `"America/Vancouver"`) the camera's clock was set to, used only for rows with no `time`.
#'
#' @return A [tibble::tibble] conformed to crate's `photo_links` table: one row per photo and
#'   the site of the visits it falls in, `view` `NA`, ordered by `checksum` and `site`. A
#'   photo in two visits of one site is linked to it once.
#'
#'   Classed warnings report what is not linked, each carrying the paths in its `paths` field:
#'   `flick_unlinkable` for rows that are not a readable photo, `flick_untimed` for photos
#'   with no instant (its `why` field says why for each path), `flick_unassigned` for photos
#'   in no visit, and `flick_ambiguous` for photos in visits at more than one site.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos, ext = c("jpg", "png"))
#' x[!is.na(x$time_local), c("time", "time_local", "time_offset")]
#'
#' # Visits written in the zone they were recorded in. The two overlap from 10:38 to 10:42,
#' # so a photo taken then could be from either site.
#' visits <- data.frame(
#'   site = c("upper", "lower"),
#'   start = as.POSIXct(c("2024-07-14 10:30", "2024-07-14 10:38"), tz = "America/Vancouver"),
#'   end = as.POSIXct(c("2024-07-14 10:42", "2024-07-14 10:50"), tz = "America/Vancouver")
#' )
#' report <- function(w) {
#'   message(class(w)[1], ": ", paste(basename(w$paths), collapse = ", "))
#'   invokeRestart("muffleWarning")
#' }
#' links <- withCallingHandlers(
#'   flk_organise_visit(x, visits, project = "example"),
#'   flick_unlinkable = report,
#'   flick_untimed = report,
#'   flick_unassigned = report,
#'   flick_ambiguous = report
#' )
#' links[c("checksum", "site")]
#' basename(x$path[match(links$checksum, x$checksum)])
flk_organise_visit <- function(x, visits, project, tz = NULL) {
  check_need(x, c("path", "checksum", "time"))
  check_need(visits, c("site", "start", "end"), "visits")
  chk::chk_string(project)
  chk::chk_not_any_na(project)
  if (!is.null(tz)) {
    chk::chk_string(tz)
    if (!tz %in% OlsonNames()) {
      cli::cli_abort(
        "{.arg tz} must be a time zone name such as {.val America/Vancouver}, not {.val {tz}}.",
        class = c("flick_error_tz", "flick_error")
      )
    }
  }
  time <- visit_instant(x$time, "time", "x", na_ok = TRUE)
  visits$start <- visit_instant(visits$start, "start", "visits")
  visits$end <- visit_instant(visits$end, "end", "visits")
  site <- check_text(visits$site)
  start <- as.numeric(visits$start)
  end <- as.numeric(visits$end)
  bad <- which(is.na(site) | is.na(start) | is.na(end) | (!is.na(start) & !is.na(end) & end < start))
  if (length(bad)) {
    cli::cli_abort(
      c(
        "{length(bad)} visit{?s} {?has/have} no site, start or end, or {?ends/end} before {?it starts/they start}.",
        x = "{cli::qty(length(bad))}Row{?s} {bad}.",
        i = "The rows are in the error's {.field rows} field."
      ),
      class = c("flick_error_visits", "flick_error"), rows = bad
    )
  }
  project <- text_native(project)

  path <- text_native(as.character(x$path))
  checksum <- check_text(x$checksum)
  unreadable <- is.na(checksum)
  if ("media_type" %in% names(x)) unreadable <- unreadable | is.na(check_text(x$media_type))

  # The instants each photo may have been taken at, in seconds: the file's own where it gives
  # one, else its clock read in `tz`. A clock time the zone passes twice has two readings, and
  # the photo is placed only where both give the same one site.
  instants <- as.list(as.numeric(time))
  why <- rep(NA_character_, length(path))
  local <- if ("time_local" %in% names(x)) check_text(x$time_local) else rep(NA_character_, length(path))
  clock <- which(is.na(as.numeric(time)) & !is.na(local))
  if (length(clock)) {
    if (is.null(tz)) {
      why[clock] <- "no UTC offset, and no tz given"
    } else {
      read <- visit_clock(local[clock], tz)
      instants[clock] <- read$instants
      why[clock] <- read$why
    }
  }
  timed <- which(!unreadable & vapply(instants, function(i) length(i) && !anyNA(i), logical(1)))
  sites_at <- function(i) unique(site[start <= i & i <= end])
  sites <- lapply(timed, function(k) {
    each <- lapply(instants[[k]], sites_at)
    if (length(each) > 1L && !setequal(each[[1]], each[[2]])) return(NULL)
    each[[1]]
  })
  twice <- timed[vapply(sites, is.null, logical(1))]
  why[twice] <- paste0(
    "the clock time occurs twice in ", tz, " (the clocks went back), and the two readings fall in different visits"
  )
  keep <- !timed %in% twice
  sites <- sites[keep]
  timed <- timed[keep]
  why[is.na(why) & !seq_along(path) %in% timed] <- "no time"
  untimed <- !unreadable & !seq_along(path) %in% timed
  n_sites <- lengths(sites)
  one <- timed[n_sites == 1L]

  visit_warn(path[unreadable], "flick_unlinkable",
             "{length(paths)} file{?s} {?is/are} not a readable photo, so {?it is/they are} not linked.")
  visit_warn(path[untimed], "flick_untimed",
             "{length(paths)} photo{?s} {?has/have} no instant, so {?it is/they are} not linked.",
             why = why[untimed])
  visit_warn(path[timed[n_sites == 0L]], "flick_unassigned",
             "{length(paths)} photo{?s} {?was/were} taken in no visit, and {?is/are} not linked.")
  visit_warn(path[timed[n_sites > 1L]], "flick_ambiguous",
             "{length(paths)} photo{?s} {?falls/fall} in visits at more than one site, and {?is/are} not linked.")

  out <- flk_proto_links(length(one))
  out$checksum <- checksum[one]
  out$project <- rep(project, length(one))
  out$site <- vapply(sites[n_sites == 1L], `[[`, character(1), 1L)
  out <- out[!duplicated(out[c("checksum", "site")]), ]
  out <- out[order_bytes(out$checksum, out$site), ]
  flk_conform(out, "photo_links")
}

# A classed warning listing `paths`, with any further fields; nothing when there are none.
visit_warn <- function(paths, class, message, ...) {
  if (!length(paths)) return(invisible())
  cli::cli_warn(
    c(message, i = "The paths are in the warning's {.field paths} field."),
    class = class, paths = paths, ...
  )
}

# The instants each clock time (`YYYY-MM-DDTHH:MM:SS`) names in `tz`, in seconds, with why
# where it names none. Each candidate instant is the clock time less an offset the zone uses a
# day either side, and a candidate counts only if it reads back as that clock time, so a time
# the zone skips has none and one it passes twice has two.
visit_clock <- function(local, tz) {
  fmt <- "%Y-%m-%dT%H:%M:%S"
  # Only text written exactly so is parsed, matched by bytes: strptime on the whole column would
  # abort on one value that is not valid in the locale.
  wall <- rep(NA_real_, length(local))
  shaped <- !is.na(local) & grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$", local, useBytes = TRUE)
  wall[shaped] <- as.numeric(as.POSIXct(local[shaped], format = fmt, tz = "UTC"))
  offset_at <- function(i) {
    p <- .POSIXct(i, tz = tz)
    as.numeric(as.POSIXct(format(p, fmt, tz = tz), format = fmt, tz = "UTC")) - i
  }
  instants <- vector("list", length(local))
  why <- rep(NA_character_, length(local))
  for (k in seq_along(local)) {
    # Written exactly so, and a real date and time: strptime ignores trailing text and rolls
    # 24:00:00 or a leap second over, so the parse must read back as the text.
    if (is.na(wall[k]) || format(.POSIXct(wall[k], tz = "UTC"), fmt, tz = "UTC") != local[k]) {
      why[k] <- "the time taken is not a date and time written YYYY-MM-DDTHH:MM:SS"
      next
    }
    offsets <- unique(c(offset_at(wall[k] - 86400), offset_at(wall[k]), offset_at(wall[k] + 86400)))
    candidates <- sort(unique(wall[k] - offsets))
    instants[[k]] <- candidates[format(.POSIXct(candidates, tz = tz), fmt, tz = tz) == local[k]]
    if (!length(instants[[k]])) {
      why[k] <- paste0("the clock time does not exist in ", tz, " (the clocks went forward)")
    }
  }
  list(instants = instants, why = why)
}

# A column of instants as POSIXct, refusing what is not one: text and dates (which R reads as
# the machine's zone or UTC midnight), and a POSIXct with no zone, which R made in the
# machine's zone. POSIXlt is converted. With `na_ok`, a column that is all missing, whatever
# its type, is missing instants (a CSV round trip of an all-NA column is logical).
visit_instant <- function(v, col, arg, na_ok = FALSE) {
  if (inherits(v, "POSIXlt")) v <- as.POSIXct(v)
  if (na_ok && !inherits(v, "POSIXct") && all(is.na(v))) return(.POSIXct(rep(NA_real_, length(v)), tz = "UTC"))
  zone <- attr(v, "tzone")
  if (!inherits(v, "POSIXct") || is.null(zone) || !nzchar(zone[[1]])) {
    what <- if (inherits(v, "POSIXct")) "has no time zone, so R read it in this machine's zone" else
      paste0("is ", class(v)[1], ", not POSIXct")
    cli::cli_abort(
      c(
        paste0("{.field {col}} in {.arg {arg}} ", what, "."),
        i = "Give instants with their zone, e.g. {.code as.POSIXct(t, tz = \"America/Vancouver\")}."
      ),
      class = c(paste0("flick_error_", arg), "flick_error")
    )
  }
  v
}
