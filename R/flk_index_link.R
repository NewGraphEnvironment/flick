#' Link photos to the site and view a rule names
#'
#' Turns rows from [flk_index_read()] into crate's `photo_links` table: one row for each
#' photo and the site and view it shows. Where a photo was taken and what it looks at are
#' never guessed from its name. The caller gives a rule, and every file the rule does not
#' place is reported by path.
#'
#' A link is to the photo's bytes, its `checksum`, so a file whose bytes sit at two paths
#' at one site is one link, and a photo placed at two sites is two. A file that could not be
#' read has no checksum, so it is reported and not linked.
#'
#' Linking a photo to a form record (`form`, `source_version`, `record_id`) is matching a
#' form's photo references to files, which flick leaves to the package holding the photo
#' store: those columns are `NA` here.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`.
#' @param project A string: the dataset the photos belong to.
#' @param rule Either a regular expression (Perl syntax) matched against `path`, with named
#'   groups `site` and/or `view` that capture them, or a data frame with a `path` column and
#'   a `site` and/or `view` column naming them. A table is joined on `path` exactly as
#'   written, and a pattern reads `path` as given, so write either to the paths as
#'   [flk_index_read()] lists them.
#'
#' @return A [tibble::tibble] conformed to crate's `photo_links` table: `checksum`,
#'   `project`, `form`, `source_version`, `record_id`, `site`, `view`, one row per photo and
#'   place, ordered by `checksum`, `site` and `view`.
#'
#'   Two classed warnings report what is not linked, each carrying the paths in its `paths`
#'   field: `flick_unplaced` for files the rule gives neither a site nor a view, and
#'   `flick_unlinkable` for rows with no checksum.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos, ext = "jpg")
#'
#' # A folder per site: the files outside site_a and site_b are reported, not guessed.
#' links <- withCallingHandlers(
#'   flk_index_link(x, project = "example", rule = "/(?<site>site_[ab])/"),
#'   flick_unplaced = function(w) {
#'     message("Not placed: ", paste(basename(w$paths), collapse = ", "))
#'     invokeRestart("muffleWarning")
#'   }
#' )
#' links[, c("checksum", "site", "view")]
#'
#' # A table that names each photo's site and view.
#' rule <- data.frame(
#'   path = x$path[basename(x$path) == "IMG_0002.JPG"],
#'   site = "125000",
#'   view = "upstream"
#' )
#' suppressWarnings(flk_index_link(x, "example", rule))
flk_index_link <- function(x, project, rule) {
  chk::chk_data(x)
  for (col in c("path", "checksum")) {
    if (!col %in% names(x)) {
      cli::cli_abort("{.arg x} has no {.field {col}} column.", class = c("flick_error_x", "flick_error"))
    }
  }
  chk::chk_string(project)
  chk::chk_not_any_na(project)

  path <- as.character(x$path)
  place <- if (is.character(rule)) link_by_pattern(path, rule) else link_by_table(path, rule)

  no_checksum <- is.na(x$checksum)
  placed <- !is.na(place$site) | !is.na(place$view)
  unplaced <- path[!placed & !no_checksum]
  if (length(unplaced)) {
    cli::cli_warn(
      c(
        "{length(unplaced)} file{?s} {?is/are} not placed by the rule, and not linked.",
        i = "The paths are in the warning's {.field paths} field."
      ),
      class = "flick_unplaced", paths = unplaced
    )
  }
  if (any(no_checksum)) {
    cli::cli_warn(
      c(
        "{sum(no_checksum)} file{?s} {?has/have} no checksum, so {?it is/they are} not linked.",
        i = "The paths are in the warning's {.field paths} field; {.field problem} says why."
      ),
      class = "flick_unlinkable", paths = path[no_checksum]
    )
  }

  keep <- placed & !no_checksum
  out <- flk_proto_links(sum(keep))
  out$checksum <- as.character(x$checksum[keep])
  out$project <- rep(project, sum(keep))
  out$site <- place$site[keep]
  out$view <- place$view[keep]
  out <- out[!duplicated(out[c("checksum", "site", "view")]), ]
  out <- out[order(out$checksum, out$site, out$view, method = "radix"), ]
  flk_conform(out, "photo_links")
}

# Site and view from a pattern's named groups. A group the pattern has but a match leaves
# empty, and every group of a path the pattern does not match, is NA.
link_by_pattern <- function(path, rule) {
  chk::chk_string(rule)
  # Compile the pattern once on its own first: PCRE warns and then errors on a pattern it
  # cannot read, and neither should reach the caller as anything but this refusal.
  probe <- tryCatch(
    regexpr(rule, "", perl = TRUE),
    error = function(e) e,
    warning = function(w) w
  )
  if (inherits(probe, "condition")) {
    cli::cli_abort(
      c("{.arg rule} is not a regular expression R can read.", x = conditionMessage(probe)),
      class = c("flick_error_rule", "flick_error")
    )
  }
  groups <- intersect(c("site", "view"), attr(probe, "capture.names"))
  if (!length(groups)) {
    cli::cli_abort(
      c(
        "{.arg rule} has no named group {.code site} or {.code view}.",
        i = "Name what each group captures, e.g. {.code /(?<site>[^/]+)/}."
      ),
      class = c("flick_error_rule", "flick_error")
    )
  }
  m <- regexpr(rule, path, perl = TRUE)
  start <- attr(m, "capture.start")
  len <- attr(m, "capture.length")
  out <- list(site = rep(NA_character_, length(path)), view = rep(NA_character_, length(path)))
  for (g in groups) {
    v <- substring(path, start[, g], start[, g] + len[, g] - 1L)
    v[m == -1L | start[, g] == -1L | len[, g] < 1L] <- NA_character_
    out[[g]] <- v
  }
  out
}

# Site and view from a table, joined on the path exactly as written.
link_by_table <- function(path, rule) {
  if (!is.data.frame(rule)) {
    cli::cli_abort(
      "{.arg rule} must be a regular expression or a data frame, not {.cls {class(rule)}}.",
      class = c("flick_error_rule", "flick_error")
    )
  }
  if (!"path" %in% names(rule) || !any(c("site", "view") %in% names(rule))) {
    cli::cli_abort(
      "A table {.arg rule} needs a {.field path} column and a {.field site} or {.field view} column.",
      class = c("flick_error_rule", "flick_error")
    )
  }
  rule_path <- as.character(rule$path)
  dup <- unique(rule_path[duplicated(rule_path)])
  if (length(dup)) {
    cli::cli_abort(
      c("{.arg rule} names {length(dup)} path{?s} more than once.", x = "{.path {dup}}"),
      class = c("flick_error_rule", "flick_error")
    )
  }
  i <- match(path, rule_path, incomparables = NA) # an unknown path names no row
  col <- function(name) {
    if (!name %in% names(rule)) return(rep(NA_character_, length(path)))
    v <- as.character(rule[[name]])[i]
    v[!is.na(v) & !nzchar(v)] <- NA_character_
    v
  }
  list(site = col("site"), view = col("view"))
}
