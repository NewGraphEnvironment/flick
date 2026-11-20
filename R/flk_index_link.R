#' Link photos to the site and view a rule names
#'
#' Turns rows from [flk_index_read()] into crate's `photo_links` table: one row for each
#' photo and the site and view it shows. Where a photo was taken and what it looks at are
#' never guessed from its name. The caller gives a rule, and every file the rule does not
#' place is reported by path.
#'
#' A link is to the photo's bytes, its `checksum`, so a file whose bytes sit at two paths
#' at one site is one link, and a photo placed at two sites is two. A file that could not be
#' read has no checksum, and an empty file or one that is not an image or video has no
#' `media_type`: neither is a photo, so each is reported and not linked. (Every empty file
#' has the same checksum, so linking them would join every empty file to every site.)
#'
#' Linking a photo to a form record (`form`, `source_version`, `record_id`) is matching a
#' form's photo references to files, which flick leaves to the package holding the photo
#' store: those columns are `NA` here.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`. Where it
#'   has a `media_type` column, rows with none are not linked.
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
#'   `flick_unlinkable` for rows that are not a readable photo (no checksum, or no media
#'   type).
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos, ext = "jpg")
#'
#' # A folder per site: the files outside site_a and site_b are reported, not guessed.
#' report <- function(w) {
#'   message(class(w)[1], ": ", paste(basename(w$paths), collapse = ", "))
#'   invokeRestart("muffleWarning")
#' }
#' links <- withCallingHandlers(
#'   flk_index_link(x, project = "example", rule = "/(?<site>site_[ab])/"),
#'   flick_unplaced = report,
#'   flick_unlinkable = report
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

  # Held as bytes, so a path under either mark is one path in every locale.
  path <- text_native(as.character(x$path))
  place <- if (is.character(rule)) link_by_pattern(path, rule) else link_by_table(path, rule)

  # Not a readable photo: no checksum, or (where the column exists) no media type.
  no_checksum <- is.na(x$checksum)
  if ("media_type" %in% names(x)) no_checksum <- no_checksum | is.na(x$media_type)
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
        "{sum(no_checksum)} file{?s} {?is/are} not a readable photo, so {?it is/they are} not linked.",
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
  out <- out[order_bytes(out$checksum, out$site, out$view), ]
  flk_conform(out, "photo_links")
}

# Site and view from a pattern's named groups. A group the pattern has but a match leaves
# empty, and every group of a path the pattern does not match, is NA.
link_by_pattern <- function(path, rule) {
  chk::chk_string(rule)
  # The rule as its bytes, marked to match each pass below: UTF-8 for paths valid in UTF-8
  # (a rule read in a C locale, from a script or `readLines()`, comes marked "unknown"), and
  # "bytes" for the rest. A rule that is not valid UTF-8 matches by bytes only.
  rule <- text_native(rule)
  rule_utf8 <- rule
  if (!is_ascii(rule) && validUTF8(rule)) Encoding(rule_utf8) <- "UTF-8"
  rule_bytes <- rule
  if (!is_ascii(rule)) Encoding(rule_bytes) <- "bytes"
  # Compile the pattern once on its own first: PCRE warns and then errors on a pattern it
  # cannot read, and neither should reach the caller as anything but this refusal.
  probe <- tryCatch(
    if (validUTF8(rule)) regexpr(rule_utf8, "", perl = TRUE) else regexpr(rule_bytes, "", perl = TRUE, useBytes = TRUE),
    error = function(e) e,
    warning = function(w) w
  )
  if (inherits(probe, "condition")) {
    # PCRE's message quotes the rule, so it is passed as a value, never as cli text: `{...}` in
    # it would be evaluated.
    why <- path_show(conditionMessage(probe))
    cli::cli_abort(
      c("{.arg rule} is not a regular expression R can read.", x = "{why}"),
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
  out <- list(site = rep(NA_character_, length(path)), view = rep(NA_character_, length(path)))
  # A path valid in UTF-8 is matched as UTF-8 (a copy marked so), so a rule written in UTF-8
  # reads it as text in every locale; one that is not valid UTF-8 is matched by its bytes, which
  # PCRE would otherwise refuse with a warning.
  utf8 <- !is.na(path) & validUTF8(path) & validUTF8(rule)
  for (by_bytes in c(FALSE, TRUE)) {
    k <- which(if (by_bytes) !utf8 & !is.na(path) else utf8)
    if (!length(k)) next
    p <- path[k]
    Encoding(p) <- if (by_bytes) "bytes" else "UTF-8"
    m <- regexpr(if (by_bytes) rule_bytes else rule_utf8, p, perl = TRUE, useBytes = by_bytes)
    start <- attr(m, "capture.start")
    len <- attr(m, "capture.length")
    for (g in groups) {
      v <- substring(p, start[, g], start[, g] + len[, g] - 1L)
      v[m == -1L | start[, g] == -1L | len[, g] < 1L] <- NA_character_
      out[[g]][k] <- text_native(v)
    }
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
  rule_path <- text_native(as.character(rule$path))
  dup <- unique(rule_path[duplicated(rule_path)])
  if (length(dup)) {
    cli::cli_abort(
      c("{.arg rule} names {length(dup)} path{?s} more than once.", x = "{.path {path_show(dup)}}"),
      class = c("flick_error_rule", "flick_error"), paths = dup
    )
  }
  i <- match(path, rule_path, incomparables = NA) # an unknown path names no row
  col <- function(name) {
    if (!name %in% names(rule)) return(rep(NA_character_, length(path)))
    v <- text_native(as.character(rule[[name]]))[i]
    v[!is.na(v) & !nzchar(v)] <- NA_character_
    v
  }
  list(site = col("site"), view = col("view"))
}
