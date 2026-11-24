#' Copy photos to folders and names built from columns
#'
#' Copies each photo to a folder and a name the caller builds from columns: the site, the
#' view, the date, anything the rows carry, and `stem`, the file's own name without its
#' extension. Every file is a row in the result, saying where it went or why it did not go:
#' nothing fails silently, and nothing is guessed.
#'
#' - **The extension is the file's own**, as its name has it: a png stays `.png`. `ext_case`
#'   changes its case and nothing else; a file whose bytes are not what its extension says is
#'   left so, since renaming does not convert.
#' - **Nothing is overwritten unless asked.** A target that already holds the same bytes is
#'   `present`, so a second run copies nothing. Another file there is `exists`, and is replaced
#'   only with `overwrite = TRUE`, and never when it is one of the photos in `x`, so
#'   reorganising photos in place cannot destroy one. A folder, a symbolic link or anything
#'   else at the target, or
#'   where a folder would go, is never written to or through.
#' - **Two photos never share a name.** Different photos given one name are all refused, as
#'   are names that differ only in case, which many file systems take as one; a name the file
#'   system takes to be one already placed in this run (by Unicode normalisation, say) is
#'   refused when it is reached, or is `same_bytes` when its bytes are the same. Bytes found
#'   at two paths and given one name are copied once: each path is tried in turn until one is
#'   placed.
#' - **Each copy is checked.** A file is copied to a temporary name beside its target, its
#'   SHA-256 compared with the row's checksum, and only then renamed into place, so a failed or
#'   changed copy leaves nothing behind. A source that changed since it was indexed fails.
#' - **Folders are made only for files copied into them.** A folder this call made is removed
#'   again if it is left empty. That, and its own temporary file, are the only things it ever
#'   removes: it copies, and never moves or deletes a photo.
#'
#' Unlike the `check` family, this reads the disk: it copies the files `path` names and checks
#' each copy against the checksum in its row.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`, and the
#'   columns `folder` and `name` use unless `links` brings them. Rows with no checksum, or where
#'   the column exists no media type, are not a readable photo and are not copied.
#' @param to A string: an existing folder to copy into.
#' @param folder Character, or `NULL`. Columns whose values are the folders under `to`, one
#'   level each, in order. `NULL` copies into `to` itself.
#' @param name Character. Columns whose values, joined by `sep`, make the file's name, before
#'   its extension. `"stem"` is the file's own name without its extension.
#' @param links A data frame from [flk_index_link()] or [flk_organise_visit()], or any with
#'   `checksum`, or `NULL`. When given, each link is a file to place, joined to `x` on
#'   `checksum`, and its columns can be named in `folder` and `name`. Bytes found at two paths
#'   are copied from the first by bytes. A checksum not in `x`, and a column in both, are
#'   refused.
#' @param sep A string joining the parts of a name.
#' @param ext_case One of `"asis"`, `"lower"` or `"upper"`: the case of the extension. Only
#'   ASCII letters change.
#' @param overwrite Logical. Replace another file at the target.
#'
#' @return A [tibble::tibble] with one row per file asked for (the rows of `x`, or of `links`),
#'   in their order:
#'
#'   - `from`: the path copied from.
#'   - `checksum`: its SHA-256.
#'   - `to`: the path it was given, or `NA` where no name could be built.
#'   - `status`: one of
#'     - `"copied"`, or `"overwritten"` where `overwrite = TRUE` replaced another file;
#'     - `"present"`: the target already holds these bytes;
#'     - `"exists"`: something else is at the target, or where a folder would go;
#'     - `"name_clash"`: different photos would be given this name, so none is;
#'     - `"same_bytes"`: these bytes, at another path, were placed by an earlier row;
#'     - `"no_name"`: a column used for the name or folder is missing;
#'     - `"bad_name"`: a value would reach another folder or is not portable in a file name
#'       (`/`, `\`, `:*?"<>|`, a control character, `.` or `..`, or a leading or trailing
#'       space). It is refused, not changed;
#'     - `"unreadable"`: the row is not a readable photo;
#'     - `"failed"`: the copy was not made, or did not match the checksum.
#'   - `detail`: one sentence, or `NA` for a copy.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos, ext = c("jpg", "png"))
#'
#' # A table names each photo's site and view. The original IMG_0001.JPG and its resized
#' # copy are both named for one view, so neither is given the name.
#' rule <- data.frame(
#'   path = file.path(photos, c(
#'     "site_a/IMG_0001.JPG", "resized/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG", "site_c/photo.png"
#'   )),
#'   site = "125000",
#'   view = c("upstream", "upstream", "downstream", "outlet")
#' )
#' links <- suppressWarnings(flk_index_link(x, "example", rule))
#'
#' to <- file.path(tempdir(), "flick-organised")
#' dir.create(to, showWarnings = FALSE)
#' y <- flk_organise_rename(x, to, links = links, name = c("site", "view"))
#' y$from <- basename(y$from)
#' y$to <- sub(paste0(to, "/"), "", y$to, fixed = TRUE)
#' y[c("from", "to", "status")]
#'
#' # A second run copies nothing.
#' flk_organise_rename(x, to, links = links, name = c("site", "view"))$status
#' unlink(to, recursive = TRUE)
flk_organise_rename <- function(x, to, folder = "site", name = c("stem", "view"), links = NULL,
                                sep = "_", ext_case = c("asis", "lower", "upper"), overwrite = FALSE) {
  check_need(x, c("path", "checksum"))
  if ("stem" %in% names(x)) {
    cli::cli_abort(
      "{.arg x} has a {.field stem} column, and {.val stem} names the file's own name.",
      class = c("flick_error_x", "flick_error")
    )
  }
  chk::chk_string(to)
  chk::chk_not_any_na(to)
  to <- text_native(to)
  if (!path_type_resolved(to) %in% "directory") {
    cli::cli_abort(
      c("{.arg to} must be an existing folder.", x = "{.path {path_show(to)}}"),
      class = c("flick_error_to", "flick_error"), paths = to
    )
  }
  if (nchar(to, type = "bytes") > 1L) to <- sub("/+$", "", to, useBytes = TRUE)
  if (!is.null(folder)) {
    chk::chk_character(folder)
    chk::chk_not_any_na(folder)
  }
  chk::chk_character(name)
  chk::chk_not_empty(name)
  chk::chk_not_any_na(name)
  chk::chk_string(sep)
  sep <- text_native(sep)
  if (name_unsafe(paste0("a", sep, "a"))) {
    cli::cli_abort(
      "{.arg sep} holds a character that cannot be in a portable file name.",
      class = c("flick_error_sep", "flick_error")
    )
  }
  ext_case <- match.arg(ext_case)
  chk::chk_flag(overwrite)

  rows <- if (is.null(links)) x else organise_join(x, links)
  for (arg in c("folder", "name")) {
    cols <- get(arg)
    absent <- setdiff(cols, c(names(rows), "stem"))
    if (length(absent)) {
      cli::cli_abort(
        "{.arg {arg}} names {.field {absent}}, not a column of the rows.",
        class = c(paste0("flick_error_", arg), "flick_error")
      )
    }
  }

  n <- nrow(rows)
  out <- flk_proto_organise(n)
  if (!n) return(out)
  path <- text_native(as.character(rows$path))
  checksum <- check_text(rows$checksum)
  out$from <- path
  out$checksum <- checksum
  ext <- path_ext_bytes(path)
  base <- basename(path)
  stem <- text_native(ifelse(nzchar(ext), sub("\\.[^.]+$", "", base, useBytes = TRUE), base))
  value <- function(col) if (col == "stem") stem else check_text(rows[[col]])
  status <- rep(NA_character_, n)
  detail <- rep(NA_character_, n)

  unreadable <- is.na(checksum)
  if ("media_type" %in% names(rows)) unreadable <- unreadable | is.na(check_text(rows$media_type))
  status[unreadable] <- "unreadable"
  detail[unreadable] <- "not a readable photo: it has no checksum or no media type"
  parts <- unique(c(folder, name))
  for (col in parts) {
    hit <- is.na(status) & is.na(value(col))
    status[hit] <- "no_name"
    detail[hit] <- paste0("it has no ", col)
  }
  for (col in parts) {
    hit <- is.na(status) & name_unsafe(value(col))
    status[hit] <- "bad_name"
    detail[hit] <- paste0(
      "its ", col, " would reach another folder or cannot be in a portable file name"
    )
  }

  ok <- is.na(status)
  file <- do.call(paste, c(lapply(name, value), sep = sep))
  ext_out <- switch(ext_case, asis = ext, lower = case_ascii(ext, upper = FALSE), upper = case_ascii(ext))
  file <- text_native(ifelse(nzchar(ext_out), paste0(file, ".", ext_out), file))
  levels <- lapply(folder, value)
  dir <- rep(to, n)
  for (v in levels) dir <- file.path(dir, v)
  target <- rep(NA_character_, n)
  target[ok] <- text_native(file.path(dir, file))[ok]

  # One name, by its letters in any case: different bytes refused, the same bytes placed once.
  lead <- seq_len(n)
  for (g in group_rows(fold_case(target), which(ok))) {
    if (length(g) < 2L) next
    if (length(unique(checksum[g])) > 1L) {
      status[g] <- "name_clash"
      detail[g] <- sprintf("%d different photos would be given this name", length(unique(checksum[g])))
    } else {
      # One photo's bytes at several paths: each row tries the first row's name and folders, in
      # turn, until one places them; the rest are then `same_bytes`.
      target[g[-1]] <- target[g[1]]
      lead[g[-1]] <- g[1]
    }
  }

  # The disk, row by row. A target that is one of the photos in `x` is never replaced.
  sources <- organise_id(text_native(as.character(x$path)))
  sources <- sources[!is.na(sources)]
  # One record of every target a photo was placed at in this call (copied, overwritten or
  # already present): its name folded to one case, the file the disk gives for it, and its
  # bytes. A later row is checked against both keys, so a name the file system takes as one
  # already placed is caught whatever rule makes them one.
  placed_key <- character()
  placed_id <- character()
  placed_sum <- character()
  placed_by <- character()
  made <- character()
  for (k in which(is.na(status))) {
    key <- fold_case(target[k])
    first <- match(key, placed_key)
    if (!is.na(first)) {
      status[k] <- "same_bytes"
      detail[k] <- paste0("the same bytes as ", placed_by[first], ", placed by that row")
      next
    }
    res <- organise_place(path[k], checksum[k], target[k], to, lapply(levels, `[`, lead[k]), overwrite)
    made <- c(made, res$made)
    if (identical(res$status, "file_seen")) {
      seen <- match(organise_id(target[k]), placed_id)
      if (is.na(seen)) {
        res <- organise_existing(path[k], checksum[k], target[k], overwrite, sources)
      } else if (identical(placed_sum[seen], checksum[k])) {
        res <- list(status = "same_bytes", detail = paste0(
          "the same bytes as ", placed_by[seen], ", placed by that row under a name the file system takes as this one"
        ))
      } else {
        res <- list(status = "name_clash", detail = paste0(
          "the file system takes this name to be the one given to ", placed_by[seen]
        ))
      }
    }
    status[k] <- res$status
    detail[k] <- if (is.null(res$detail)) NA_character_ else res$detail
    if (res$status %in% c("copied", "overwritten", "present")) {
      placed_key <- c(placed_key, key)
      placed_id <- c(placed_id, organise_id(target[k]))
      placed_sum <- c(placed_sum, checksum[k])
      placed_by <- c(placed_by, path[k])
    }
  }
  # A folder this call made and left empty is removed, deepest first.
  for (d in rev(made)) {
    if (!length(list.files(d, all.files = TRUE, no.. = TRUE))) {
      tryCatch(fs::dir_delete(path_fs(d)), error = function(e) NULL)
    }
  }

  out$to <- target
  out$status <- status
  out$detail <- detail
  out
}

# Links joined to the rows of `x` on `checksum`: each link takes the first of its bytes' paths
# by bytes, and carries its own columns.
organise_join <- function(x, links) {
  check_need(links, "checksum", "links")
  if ("stem" %in% names(links)) {
    cli::cli_abort(
      "{.arg links} has a {.field stem} column, and {.val stem} names the file's own name.",
      class = c("flick_error_links", "flick_error")
    )
  }
  shared <- setdiff(intersect(names(x), names(links)), "checksum")
  if (length(shared)) {
    cli::cli_abort(
      "{.arg x} and {.arg links} both have {.field {shared}}, so which to use is not known.",
      class = c("flick_error_links", "flick_error")
    )
  }
  held <- check_text(x$checksum)
  sums <- check_text(links$checksum)
  stray <- unique(sums[is.na(sums) | !sums %in% held[!is.na(held)]])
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
  o <- order_bytes(text_native(as.character(x$path)))
  first <- o[!is.na(held[o]) & !duplicated(held[o])]
  rows <- x[first[match(sums, held[first])], , drop = FALSE]
  for (col in setdiff(names(links), "checksum")) rows[[col]] <- links[[col]]
  rownames(rows) <- NULL
  rows
}

# What is at `p`, read without following a link, as fs names it, or NA for nothing.
organise_type <- function(p) as.character(suppressWarnings(fs::file_info(path_fs(p), fail = FALSE)$type))

# The file each path leads to once links are followed, as device and inode, so two paths to one
# file (a link, a hard link, another spelling) are one; NA where nothing is there.
organise_id <- function(p) {
  if (!length(p)) return(character())
  real <- suppressWarnings(normalizePath(p, mustWork = FALSE))
  info <- suppressWarnings(fs::file_info(path_fs(real), fail = FALSE))
  id <- paste(as.character(info$device_id), as.character(info$inode))
  id[is.na(info$inode)] <- NA_character_
  id
}

organise_what <- function(type) if (type == "symlink") "symbolic link" else gsub("_", " ", type, fixed = TRUE)

# Make each folder level under `to` that is missing, then copy unless something is at the
# target. Returns a status, or `"file_seen"` where a regular file is there, and the folders it
# made.
organise_place <- function(from, checksum, target, to, levels, overwrite) {
  made <- character()
  dir <- to
  for (v in levels) {
    dir <- file.path(dir, v)
    type <- organise_type(dir)
    if (is.na(type)) {
      if (!dir.create(dir, showWarnings = FALSE)) {
        return(list(status = "failed", detail = paste0("the folder ", dir, " could not be made"), made = made))
      }
      made <- c(made, dir)
    } else if (type != "directory") {
      return(list(
        status = "exists", made = made,
        detail = paste0("a ", organise_what(type), " is at ", dir, ", where a folder would go")
      ))
    }
  }
  type <- organise_type(target)
  if (is.na(type)) return(c(organise_copy(from, checksum, target, "copied"), list(made = made)))
  if (type == "file") return(list(status = "file_seen", made = made))
  list(status = "exists", detail = paste0("a ", organise_what(type), " is at the target"), made = made)
}

# A regular file already at the target: the same bytes are present; other bytes are kept
# unless `overwrite`, and never replaced when the file is one of the photos in `x` (`sources`),
# which a reorganisation in place would otherwise destroy before its own row copied it.
organise_existing <- function(from, checksum, target, overwrite, sources) {
  there <- tryCatch(digest::digest(target, algo = "sha256", file = TRUE), error = function(e) NA_character_)
  if (identical(there, checksum)) return(list(status = "present", detail = "the target already holds these bytes"))
  if (!overwrite) return(list(status = "exists", detail = "another file is at the target"))
  if (organise_id(target) %in% sources) {
    return(list(status = "exists", detail = "the file at the target is one of the photos in x, so it is not replaced"))
  }
  organise_copy(from, checksum, target, "overwritten")
}

# Copy to a temporary name beside the target, check the copy's checksum, and rename it into
# place. On any failure the temporary file is removed and nothing is at the target that was
# not there before.
organise_copy <- function(from, checksum, target, done) {
  tmp <- file.path(dirname(target), paste0(".flick-", basename(tempfile("")), ".tmp"))
  said <- character()
  copied <- withCallingHandlers(
    tryCatch(file.copy(from, tmp, overwrite = FALSE, copy.date = TRUE), error = function(e) {
      said <<- c(said, conditionMessage(e))
      FALSE
    }),
    warning = function(w) {
      said <<- c(said, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  fail <- function(why) {
    if (file.exists(tmp)) unlink(tmp)
    list(status = "failed", detail = why)
  }
  if (!isTRUE(copied)) {
    return(fail(paste0("the copy could not be made", if (length(said)) paste0(": ", said[1]))))
  }
  sum <- tryCatch(digest::digest(tmp, algo = "sha256", file = TRUE), error = function(e) NA_character_)
  if (!identical(sum, checksum)) {
    return(fail(paste(
      "the copy's checksum is not the row's:",
      "the file changed since it was indexed, or the copy is incomplete"
    )))
  }
  if (!file.rename(tmp, target)) return(fail("the copy could not be moved into place"))
  list(status = done, detail = NULL)
}
