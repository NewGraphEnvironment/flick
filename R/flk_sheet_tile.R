#' Tile the photos of each site into one image
#'
#' Writes one image for each site in `links`: a grid of panels, one per view the caller names,
#' in that order, each showing the photo linked to that view. Every site is a row in the
#' result, saying where its image went or why there is none, so one site that cannot be tiled
#' stops nothing.
#'
#' - **The views, their order and the layout are the caller's.** There is no default list of
#'   views. Panels fill `ncol` columns, row by row, or column by column with `by_row = FALSE`;
#'   a cell past the last view is left as background.
#' - **A missing or repeated view is reported, not hidden.** The views are checked with
#'   [flk_check_views()]: a site with a view no photo shows gets no image, unless
#'   `blank = TRUE`, which leaves that view's panel as background and says so in `detail`; a
#'   site that none of the views has a photo for gets no image either way. A
#'   view more than one photo shows always stops the site's image: which photo to show is the
#'   caller's to settle. A linked view not in `views` is not tiled.
#' - **Each photo keeps its shape.** It is turned upright by its EXIF orientation, scaled to fit
#'   inside `panel`, larger or smaller, and centred on a `background` panel, so a portrait stays
#'   a portrait beside a landscape.
#' - **The image holds no metadata** from the photos: it shows several moments and places, so
#'   it is written without the first photo's time, position or camera. Its row's `sources`
#'   names the photos it was made from, by checksum.
#' - **What stops a site is checked in order:** its views first, before any photo is read;
#'   then its name; then whether another site would be given that name. A site stopped by its
#'   views takes no name, so it clashes with none.
#' - **Nothing is overwritten unless asked**, and an image never replaces a photo in `x`. An
#'   image the same as one already at its target is `present`: a second run writes nothing. Each
#'   image is read back with [flk_index_read()] and checked before it is placed, and a photo
#'   that changed since it was indexed is not shown.
#'
#' Tiling decodes and encodes the photos, through the magick package, which must be installed.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`: where the
#'   linked photos are. Where it has `media_type`, a photo whose type is missing or not an image
#'   is not shown.
#' @param links A data frame from [flk_index_link()], or any with `checksum`, `site` and `view`
#'   (and optionally `project`). One image is made for each site, within each `project`; a link
#'   with no site is not tiled ([flk_check_views()] reports it). Every checksum in it must be in
#'   `x`. A photo whose bytes are at several paths in `x` is read from the first, by its bytes.
#' @param views Character. The views each image shows, in panel order, matched as written. No
#'   default.
#' @param to A string: an existing folder to write the images into. Required: there is no
#'   default.
#' @param ncol A whole number: the columns of the grid.
#' @param by_row Logical. Fill the grid row by row; `FALSE` fills it column by column.
#' @param panel Two whole numbers of pixels, `c(width, height)`: the box each photo is fitted
#'   into. The image is `ncol` panels wide.
#' @param blank Logical. Make the image of a site that lacks a view, leaving that view's panel
#'   as background.
#' @param name Character: the columns of `links` whose values, joined by `_`, name each image,
#'   from `"project"` and `"site"`.
#' @param format The image's format: `"jpeg"` (or `"jpg"`), `"png"`, `"tiff"` (or `"tif"`) or
#'   `"webp"`. Its extension is `jpg`, `png`, `tif` or `webp`.
#' @param quality `NULL` for the encoder's default, or a whole number from 1 to 100: the quality
#'   of a lossy format.
#' @param background A colour, by name or as hex: what fills the panels around each photo, blank
#'   panels and empty cells.
#' @param overwrite Logical. Replace another file at the target. A photo in `x` is never
#'   replaced.
#'
#' @return A [tibble::tibble] with one row per site in `links`, ordered by project and site:
#'
#'   - `project`, `site`: the site, as `links` gives it; `project` is `NA` where `links` has no
#'     such column.
#'   - `path`: where the image is, or would have gone; `NA` where it has no name.
#'   - `checksum`, `width`, `height`, `media_type`: the image's, as read back; `NA` where there
#'     is none.
#'   - `sources`: a list column. For each view, in panel order and named by view, the checksum
#'     of the photo shown; `NA` for a view with no photo, or more than one.
#'   - `status`: one of
#'     - `"written"`, or `"overwritten"` where `overwrite = TRUE` replaced another file;
#'     - `"present"`: the target already holds this image;
#'     - `"exists"`: something else is at the target, or the target is a photo in `x`;
#'     - `"view_repeated"`: a view is shown by more than one photo, so no image is made;
#'     - `"view_missing"`: a view has no photo and `blank = FALSE`, so no image is made;
#'     - `"no_name"`: a column `name` uses is missing for this site;
#'     - `"bad_name"`: a value would reach another folder or is not portable in a file name
#'       (`/`, `\`, `:*?"<>|`, a control character, `.` or `..`, or a leading or trailing
#'       space). It is refused, not changed;
#'     - `"name_clash"`: different sites would be given this name, so none is; or, where the
#'       names differ only in a way the file system ignores (two spellings of an accented
#'       letter, say), an earlier site's image was written under it, which stands;
#'     - `"unreadable"`: a photo is not a readable image, or magick could not read it;
#'     - `"failed"`: a photo changed since it was indexed, or the image was not made or not
#'       what was asked.
#'   - `detail`: one sentence, or `NA` for an image written with nothing to say.
#' @export
#'
#' @examplesIf requireNamespace("magick", quietly = TRUE)
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos)
#'
#' # Four photos of one site, each linked to a view.
#' rule <- data.frame(
#'   path = file.path(photos, c(
#'     "site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "site_b/no_offset.jpg", "site_c/photo.png"
#'   )),
#'   site = "site_a",
#'   view = c("upstream", "downstream", "inlet", "outlet")
#' )
#' # The rule places four of the fixtures' files; the link warns about the rest.
#' links <- suppressWarnings(flk_index_link(x, "example", rule))
#'
#' to <- file.path(tempdir(), "flick-sheets")
#' dir.create(to, showWarnings = FALSE)
#' views <- c("upstream", "downstream", "inlet", "outlet")
#' y <- flk_sheet_tile(x, links, views, to, panel = c(40, 30))
#' y[c("site", "width", "height", "status")]
#'
#' # The image names the photos it shows, panel by panel.
#' y$sources[[1]]
#'
#' # A view no photo shows is reported, and no image is made unless a blank panel is asked for.
#' y <- flk_sheet_tile(x, links, c(views, "road"), to, panel = c(40, 30))
#' y[c("site", "status", "detail")]
#' unlink(to, recursive = TRUE)
flk_sheet_tile <- function(x, links, views, to, ncol = 2, by_row = TRUE, panel = c(560, 420),
                           blank = FALSE, name = "site", format = "jpeg", quality = NULL,
                           background = "white", overwrite = FALSE) {
  check_need(x, c("path", "checksum"))
  check_need(links, c("checksum", "site", "view"), "links")
  to <- derive_to(if (missing(to)) NULL else to, !missing(to))
  ncol <- sheet_count(ncol, "ncol")
  panel <- sheet_panel(panel)
  chk::chk_flag(by_row)
  chk::chk_flag(blank)
  chk::chk_flag(overwrite)
  name <- sheet_name(name)
  if ("project" %in% name && !"project" %in% names(links)) {
    cli::cli_abort(
      "{.arg name} uses {.field project}, and {.arg links} has no such column.",
      class = c("flick_error_name", "flick_error")
    )
  }
  chk::chk_string(format)
  format <- derive_format(format)
  quality <- derive_quality(quality)
  chk::chk_string(background)
  derive_need("magick", "Making a sheet")
  sheet_background(background)

  # The views checked as flk_check_views() checks them, by that function: an image and a check
  # of the same rows cannot disagree on what a site lacks. It also refuses `views` that are not
  # text, name a view twice, or links whose checksums are not in `x`.
  checked <- flk_check_views(x, links, views)
  views <- text_native(views)

  path <- text_native(as.character(x$path))
  held <- check_text(x$checksum)
  type <- if ("media_type" %in% names(x)) check_text(x$media_type) else NULL
  sum_ <- check_text(links$checksum)
  site <- check_text(links$site)
  view <- check_text(links$view)
  # `project` as flk_check_views() spells it, so the two match; `named` as a name part is read,
  # a number written in full and a blank missing (`check_text()`), as `site` is.
  has_project <- "project" %in% names(links)
  project <- if (has_project) text_native(as.character(links$project)) else rep(NA_character_, length(sum_))
  named <- if (has_project) check_text(links$project) else rep(NA_character_, length(sum_))

  keep <- !is.na(site)
  keys <- unique(data.frame(project = project[keep], named = named[keep], site = site[keep]))
  keys <- keys[order_bytes(keys$project, keys$site), , drop = FALSE]
  n <- nrow(keys)
  out <- flk_proto_sheet(n)
  if (!n) return(out)
  out$project <- keys$project
  out$site <- keys$site
  status <- rep(NA_character_, n)
  detail <- rep(NA_character_, n)
  notes <- rep(NA_character_, n)

  # Each site's views: the one checksum shown in each panel, NA where there is none or more
  # than one; then what flk_check_views() found missing or repeated.
  for (i in seq_len(n)) {
    here <- project %in% keys$project[i] & site %in% keys$site[i]
    out$sources[[i]] <- stats::setNames(vapply(views, function(v) {
      s <- unique(sum_[here & view %in% v])
      if (length(s) == 1L) s else NA_character_
    }, character(1), USE.NAMES = FALSE), views)
    rows <- checked[checked$project %in% keys$project[i] & checked$site %in% keys$site[i], ]
    repeated <- rows$view[rows$problem == "view_repeated"]
    missing_ <- rows$view[rows$problem == "view_missing"]
    said <- c(
      if (length(repeated)) paste0("more than one photo shows view ", sheet_list(repeated)),
      if (length(missing_)) paste0("no photo shows view ", sheet_list(missing_))
    )
    if (length(repeated)) {
      status[i] <- "view_repeated"
      detail[i] <- paste(said, collapse = "; ")
    } else if (length(missing_) && (!blank || length(missing_) == length(views))) {
      # A site no named view shows has nothing to tile, blank or not.
      status[i] <- "view_missing"
      detail[i] <- paste(said, collapse = "; ")
    } else if (length(missing_)) {
      notes[i] <- paste0("no photo shows view ", sheet_list(missing_), ", so its panel is blank")
    }
  }

  # Each image's name, from the columns `name` gives.
  parts <- lapply(name, function(col) keys[[if (col == "project") "named" else col]])
  gone <- Reduce(`|`, lapply(parts, is.na))
  hit <- is.na(status) & gone
  status[hit] <- "no_name"
  detail[hit] <- paste0("the site has no ", paste(name, collapse = " or "), " to name its image by")
  unsafe <- Reduce(`|`, lapply(parts, name_unsafe))
  hit <- is.na(status) & unsafe
  status[hit] <- "bad_name"
  detail[hit] <- "a value in the image's name would reach another folder or is not portable in a file name"
  file <- paste0(do.call(paste, c(parts, sep = "_")), ".", derive_ext(format))
  target <- rep(NA_character_, n)
  ok <- !gone & !unsafe
  target[ok] <- text_native(file.path(to, file[ok]))
  for (g in group_rows(fold_case(target), which(is.na(status)))) {
    if (length(g) < 2L) next
    status[g] <- "name_clash"
    detail[g] <- sprintf("%d sites would be given this name", length(g))
  }

  sources <- organise_id(path)
  sources <- sources[!is.na(sources)]
  stage <- tempfile("flick-sheet-")
  if (!dir.create(stage)) {
    cli::cli_abort("A temporary folder to stage the images in could not be made.", class = "flick_error")
  }
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  placed_id <- character()
  geom <- list(ncol = ncol, by_row = by_row, panel = panel, background = background)

  for (i in which(is.na(status))) {
    # Anything that goes wrong in one site is that site's failure, never the call's.
    res <- tryCatch(
      sheet_one(out$sources[[i]], path, held, type, target[i], to, i, geom, format, quality,
                stage, overwrite, sources, placed_id),
      error = function(e) list(status = "failed", detail = paste0("the image could not be made: ", conditionMessage(e)))
    )
    unlink(list.files(stage, full.names = TRUE, all.files = TRUE, no.. = TRUE))
    status[i] <- res$status
    detail[i] <- if (is.null(res$detail)) NA_character_ else res$detail
    if (res$status %in% c("written", "overwritten", "present")) {
      for (col in c("checksum", "width", "height", "media_type")) out[[col]][i] <- res$back[[col]]
      placed_id <- c(placed_id, organise_id(target[i]))
    }
  }

  # A blank panel is said on every row whose image was made or tried.
  said <- !is.na(notes) & !status %in% c("view_repeated", "view_missing")
  detail[said] <- ifelse(is.na(detail[said]), notes[said], paste0(notes[said], "; ", detail[said]))
  out$path <- target
  out$status <- status
  out$detail <- detail
  out
}

# The rows `flk_sheet_tile()` returns: one per site, saying where its image went or why there is
# none. The shape is flick's own, not a crate table: crate's `photo_files` holds one
# `derived_from`, and an image made from several photos has several (owner, 2026-11-26, #8).
flk_proto_sheet <- function(n = 0L) {
  tibble::tibble(
    project = rep(NA_character_, n),
    site = rep(NA_character_, n),
    path = rep(NA_character_, n),
    checksum = rep(NA_character_, n),
    width = rep(NA_integer_, n),
    height = rep(NA_integer_, n),
    media_type = rep(NA_character_, n),
    sources = rep(list(character()), n),
    status = character(n),
    detail = rep(NA_character_, n)
  )
}

# One site's image: read each photo once, check it is the one indexed, turn it upright, fit it
# into its panel, lay out the grid, encode it with no metadata, stage and read it back, check it,
# and place it.
sheet_one <- function(shown, path, held, type, target, to, i, geom, format, quality, stage,
                      overwrite, sources, placed_id) {
  pw <- geom$panel[1]
  ph <- geom$panel[2]
  blank <- function() magick::image_blank(pw, ph, color = geom$background)
  panels <- vector("list", length(shown))
  for (j in seq_along(shown)) {
    s <- shown[[j]]
    if (is.na(s)) {
      panels[[j]] <- blank()
      next
    }
    # One photo's bytes at several paths: the first path, by its bytes.
    at <- which(held %in% s & !is.na(path))
    v <- names(shown)[j]
    if (!length(at)) return(list(status = "unreadable", detail = paste0("the photo of view ", v, " has no path")))
    k <- at[order_bytes(path[at])][1]
    if (!is.null(type) && (is.na(type[k]) || !startsWith(type[k], "image/"))) {
      return(list(status = "unreadable", detail = paste0(
        "the photo of view ", v, " is not a readable image: ", if (is.na(type[k])) "it has no media type" else type[k]
      )))
    }
    bytes <- tryCatch(
      readBin(path[k], "raw", file.size(path[k])),
      error = function(e) NULL, warning = function(w) NULL
    )
    if (is.null(bytes)) return(list(status = "failed", detail = paste0("the photo of view ", v, " could not be read")))
    if (!identical(digest::digest(bytes, algo = "sha256", serialize = FALSE), s)) {
      return(list(status = "failed", detail = paste0(
        "the photo of view ", v, " changed since it was indexed: its checksum is not the row's"
      )))
    }
    img <- tryCatch(
      magick::image_read(bytes),
      error = function(e) NULL
    )
    if (is.null(img)) {
      return(list(status = "unreadable", detail = paste0("magick could not read the photo of view ", v)))
    }
    img <- derive_upright(img[1])
    info <- magick::image_info(img)[1, ]
    dims <- resize_dims(info$width, info$height, geom$panel, keep_shape = TRUE, enlarge = TRUE)
    img <- magick::image_resize(img, sprintf("%dx%d!", dims[1], dims[2]))
    img <- magick::image_background(img, geom$background, flatten = TRUE)
    panels[[j]] <- magick::image_extent(img, sprintf("%dx%d", pw, ph), gravity = "center", color = geom$background)
  }

  nrow <- ceiling(length(panels) / geom$ncol)
  cells <- matrix(seq_len(nrow * geom$ncol), nrow, geom$ncol, byrow = geom$by_row)
  rows <- lapply(seq_len(nrow), function(r) {
    imgs <- lapply(cells[r, ], function(k) if (k <= length(panels)) panels[[k]] else blank())
    magick::image_append(do.call(c, imgs))
  })
  tile <- magick::image_append(do.call(c, rows), stack = TRUE)
  tile <- magick::image_strip(tile)
  bytes <- derive_encode(tile, format, quality)

  staged <- file.path(stage, paste0(i, ".", derive_ext(format)))
  writeBin(bytes, staged)
  sum <- digest::digest(bytes, algo = "sha256", serialize = FALSE)
  back <- suppressWarnings(flk_index_read(staged))
  if (!identical(back$checksum, sum)) {
    return(list(status = "failed", detail = "the image read back is not the bytes made"))
  }
  got <- magick::image_info(magick::image_read(bytes))[1, ]
  want <- c(geom$ncol * pw, nrow * ph)
  if (!identical(c(got$width, got$height), as.integer(want))) {
    return(list(status = "failed", detail = sprintf(
      "the image read back is %d x %d, not the %d x %d made", got$width, got$height, want[1], want[2]
    )))
  }
  if (!identical(back$media_type, derive_media_type(format))) {
    return(list(status = "failed", detail = paste0(
      "the image read back is ", back$media_type, ", not ", derive_media_type(format)
    )))
  }

  res <- organise_place(staged, sum, target, to, list(), overwrite)
  if (identical(res$status, "file_seen")) {
    res <- if (organise_id(target) %in% placed_id) {
      list(status = "name_clash", detail = paste(
        "the file system takes this name to be the one an earlier site's image was written under,",
        "and that image stands"
      ))
    } else {
      organise_existing(staged, sum, target, overwrite, sources)
    }
  }
  if (identical(res$status, "copied")) res$status <- "written"
  res$back <- back
  res[c("status", "detail", "back")]
}

# A count checked: one whole number, at least 1.
sheet_count <- function(v, arg) {
  ok <- is.numeric(v) && length(v) == 1L && is.finite(v) && v >= 1 && v == round(v)
  if (!ok) {
    cli::cli_abort(
      "{.arg {arg}} must be one whole number, at least 1.",
      class = c(paste0("flick_error_", arg), "flick_error")
    )
  }
  as.integer(v)
}

# `panel` checked: two whole numbers of pixels, at least 1.
sheet_panel <- function(panel) {
  ok <- is.numeric(panel) && length(panel) == 2L && all(is.finite(panel)) &&
    all(panel >= 1) && all(panel == round(panel))
  if (!ok) {
    cli::cli_abort(
      "{.arg panel} must be two whole numbers of pixels, {.code c(width, height)}, each at least 1.",
      class = c("flick_error_panel", "flick_error")
    )
  }
  as.integer(panel)
}

# `name` checked: one or both of "project" and "site", each once.
sheet_name <- function(name) {
  ok <- is.character(name) && length(name) >= 1L && !anyNA(name) &&
    all(name %in% c("project", "site")) && !anyDuplicated(name)
  if (!ok) {
    cli::cli_abort(
      "{.arg name} must name {.val project}, {.val site} or both, each once.",
      class = c("flick_error_name", "flick_error")
    )
  }
  name
}

# Refuse a colour ImageMagick does not know.
sheet_background <- function(background) {
  made <- tryCatch(magick::image_blank(1, 1, color = background), error = function(e) NULL)
  ok <- !is.na(background) && !is.null(made)
  if (!ok) {
    cli::cli_abort(
      "{.arg background} must be a colour ImageMagick knows, not {.val {background}}.",
      class = c("flick_error_background", "flick_error")
    )
  }
  invisible(background)
}

# Views listed in a sentence: "a", "a and b", "a, b and c".
sheet_list <- function(v) {
  if (length(v) < 2L) return(v)
  paste(paste(v[-length(v)], collapse = ", "), "and", v[length(v)])
}
