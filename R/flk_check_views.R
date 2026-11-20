#' Report the views each site is missing or has more than once
#'
#' For each site, compares the views its photos are linked to with the views the caller
#' names, and reports a site with no photos, a view with no photo, and a view shown by more
#' than one photo. Which views a site should have is always the caller's: there is no
#' default list. A site is reported by its id as written, so `"07a"` and `"007"` stay
#' themselves.
#'
#' The sites checked are those named in `sites` and every site in `links`. Links are
#' checked within each `project`.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`: where
#'   the linked photos are.
#' @param links A data frame from [flk_index_link()], or any with `checksum`, `site` and
#'   `view` (and optionally `project`). Every checksum in it must be in `x`.
#' @param views Character. The views every site should have, matched as written, case
#'   included. No default.
#' @param sites Character, or `NULL`. Sites that should have photos, so a site with none is
#'   reported. Only for links from one project, or none.
#'
#' @return A [tibble::tibble] with one row per problem, in the shape every `flk_check_*()`
#'   function returns, so their results bind with `rbind()`:
#'
#'   - `check`: `"views"`.
#'   - `problem`: one of
#'     - `"site_empty"`: a site in `sites` with no linked photo (one row, not one per view);
#'     - `"view_missing"`: a site with photos and none of this view;
#'     - `"view_repeated"`: more than one photo (different bytes) at one site and view;
#'     - `"view_unnamed"`: a linked view not in `views`, a misspelling say;
#'     - `"no_site"`: photos linked to a view and no site;
#'     - `"no_view"`: photos linked to a site and no view.
#'   - `project`, `site`, `view`: where the problem is. `project` is `NA` for a `site_empty`
#'     row when `links` is empty.
#'   - `key`: `NA` for this check.
#'   - `paths`: a list column. The paths of every file in `x` holding the photos concerned,
#'     a copy of the same bytes somewhere else included, since links name bytes, not paths.
#'     Empty for `site_empty` and `view_missing`.
#'   - `detail`: one sentence.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos, ext = "jpg")
#'
#' # A table names each photo's site and view; here two photos show one view at site_a.
#' rule <- data.frame(
#'   path = file.path(photos, c("site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG")),
#'   site = "site_a",
#'   view = "upstream"
#' )
#' links <- suppressWarnings(flk_index_link(x, "example", rule))
#'
#' y <- flk_check_views(x, links, views = c("upstream", "downstream"), sites = c("site_a", "007"))
#' y[c("problem", "site", "view", "detail")]
flk_check_views <- function(x, links, views, sites = NULL) {
  check_need(x, c("path", "checksum"))
  check_need(links, c("checksum", "site", "view"), "links")
  chk::chk_character(views)
  chk::chk_not_empty(views)
  chk::chk_not_any_na(views)
  # Held as bytes before the duplicate checks, so one value under two marks is refused in
  # every locale, not only where R compares the marks as equal.
  views <- text_native(views)
  if (anyDuplicated(views)) {
    cli::cli_abort("{.arg views} names a view more than once.", class = c("flick_error_views", "flick_error"))
  }
  if (!is.null(sites)) {
    chk::chk_character(sites)
    chk::chk_not_any_na(sites)
    sites <- text_native(sites)
    if (anyDuplicated(sites)) {
      cli::cli_abort("{.arg sites} names a site more than once.", class = c("flick_error_sites", "flick_error"))
    }
  }

  path <- text_native(as.character(x$path))
  held <- check_text(x$checksum)
  sum_ <- check_text(links$checksum)
  site <- check_text(links$site)
  view <- check_text(links$view)
  project <- if ("project" %in% names(links)) {
    text_native(as.character(links$project))
  } else {
    rep(NA_character_, length(sum_))
  }

  stray <- unique(sum_[is.na(sum_) | !sum_ %in% held[!is.na(held)]])
  if (length(stray)) {
    cli::cli_abort(
      c(
        paste(
          "{length(stray)} checksum{?s} in {.arg links} {?is/are} not in {.arg x},",
          "so {?its/their} files cannot be named."
        ),
        i = "Check {.arg links} against the rows it was made from."
      ),
      class = c("flick_error_links", "flick_error")
    )
  }
  projects <- unique(project)
  if (!is.null(sites) && length(projects) > 1L) {
    cli::cli_abort(
      "{.arg sites} applies to one project, and {.arg links} holds {length(projects)}.",
      class = c("flick_error_sites", "flick_error")
    )
  }

  paths_of <- function(sums) path[held %in% sums]
  rows <- list()
  add <- function(problem, paths, detail, project, site = NA_character_, view = NA_character_) {
    rows[[length(rows) + 1L]] <<- check_rows(
      "views", problem, list(paths), detail, project = project, site = site, view = view
    )
  }

  # Links missing a site or a view, grouped by project and what they do have.
  photos_are <- function(s) sprintf("%d photo%s", length(s), if (length(s) == 1L) " is" else "s are")
  for (p in projects) {
    in_p <- project %in% p
    for (v in unique(view[in_p & is.na(site) & !is.na(view)])) {
      s <- unique(sum_[in_p & is.na(site) & view %in% v])
      detail <- sprintf("%s linked to view %s and no site", photos_are(s), v)
      add("no_site", paths_of(s), detail, p, view = v)
    }
    for (st in unique(site[in_p & !is.na(site) & is.na(view)])) {
      s <- unique(sum_[in_p & site %in% st & is.na(view)])
      detail <- sprintf("%s linked to site %s and no view", photos_are(s), st)
      add("no_view", paths_of(s), detail, p, site = st)
    }
  }

  # Each site: those named, and every linked site, in each project.
  checked <- unique(data.frame(project = project[!is.na(site)], site = site[!is.na(site)]))
  if (!is.null(sites)) {
    p0 <- if (length(projects)) projects else NA_character_
    checked <- unique(rbind(checked, data.frame(project = rep(p0, length(sites)), site = sites)))
  }
  for (i in seq_len(nrow(checked))) {
    p <- checked$project[i]
    st <- checked$site[i]
    here <- project %in% p & site %in% st
    if (!any(here)) {
      add("site_empty", character(), "no photo is linked to this site", p, site = st)
      next
    }
    for (v in unique(view[here & !is.na(view) & !view %in% views])) {
      s <- unique(sum_[here & view %in% v])
      add("view_unnamed", paths_of(s), sprintf("view %s is not one of the views given", v), p, st, v)
    }
    for (v in views) {
      s <- unique(sum_[here & view %in% v])
      if (!length(s)) {
        add("view_missing", character(), sprintf("no photo shows view %s", v), p, st, v)
      } else if (length(s) > 1L) {
        add("view_repeated", paths_of(s), sprintf("%d different photos show view %s", length(s), v), p, st, v)
      }
    }
  }

  out <- if (length(rows)) do.call(rbind, rows) else flk_proto_checks(0L)
  check_order(out)
}
