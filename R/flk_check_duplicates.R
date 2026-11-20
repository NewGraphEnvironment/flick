#' Report paths with the same bytes, and paths with the same name
#'
#' Two files are duplicates when their bytes are the same, which their SHA-256 checksums
#' say, whatever their names, folders or the times their metadata gives. Two photos taken in
#' the same second by the same camera are different photos when their bytes differ, so a
#' burst keeps every frame.
#'
#' Files that share a name and differ in bytes are reported separately: an original and a
#' resized copy that kept its name, say. Nothing is wrong with either file, but anything
#' that finds a photo by its name cannot tell them apart.
#'
#' The check reads only the rows, never the disk, so it gives the same answer wherever and
#' whenever it runs. It counts paths. One path written two ways, such as a folder listed
#' both as `photos/site_a` and `photos/site_a/.`, is joined from its text and reported as
#' `same_path`, not as a copy: only `.` segments and repeated `/` are removed. What the
#' text cannot show is not joined: a path through `..` (which leads elsewhere when the folder
#' before it is a link), the same file written once as a relative and once as an absolute
#' path, and a file reached through a folder that is itself a link (one given to
#' [flk_index_read()] as a link, say) are each a second path with the same bytes. Before
#' deleting a path as a duplicate, check it is not the one kept under another name.
#'
#' A symbolic link to a file, whose row [flk_index_read()] marks with the link's `symlink`,
#' holds no bytes of its own, so it is not a copy: it is left out of `same_bytes`, and a link
#' and its target alone give no row. It is still a path, so it can be written two ways
#' (`same_path`) and share a name (`same_name`). A link may lead to one of a `same_bytes`
#' row's paths, and deleting that path leaves the link leading to nothing, so the row's
#' `detail` counts the links with its bytes; their rows' `symlink` say where each leads. Rows
#' from elsewhere with no `symlink` column are all read as files.
#'
#' Nothing is deleted or moved: what to do with a duplicate is the caller's decision.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`. A row
#'   with no checksum, or (where `x` has `size`) an empty file, is left out, since every
#'   empty file has the same checksum; [flk_check_read()] reports both. Every other row is
#'   compared, a file that is not a photo included. Where `x` has `symlink`, a row with one
#'   is a link, not a copy.
#' @param ignore_case Logical. Compare names ignoring case, so `IMG_0001.JPG` and
#'   `img_0001.jpg` are one name. Case is folded the same in every locale; a name whose bytes
#'   are not valid UTF-8 has only its ASCII letters folded.
#'
#' @return A [tibble::tibble] with one row per group of paths, in the shape every
#'   `flk_check_*()` function returns, so their results bind with `rbind()`:
#'
#'   - `check`: `"duplicates"`.
#'   - `problem`: `"same_bytes"`, two or more paths that are not links with one checksum;
#'     `"same_path"`, one
#'     path written two or more ways; or `"same_name"`, two or more paths with one file name
#'     and more than one checksum.
#'   - `key`: the checksum (`same_bytes`, `same_path`), or the name (`same_name`; lower case
#'     when `ignore_case`).
#'   - `paths`: a list column, every path in the group, as written in `x`. A path written two
#'     ways is in its `same_path` row and, under each spelling, in any other row it belongs to.
#'   - `project`, `site`, `view`: `NA` for this check.
#'   - `detail`: one sentence saying what the paths share. Its counts are of paths, one path
#'     written two ways counted once.
#'
#'   A group of paths with one name and one checksum is never a `same_name` row; it is a
#'   `same_bytes` row when two of its paths are files, not links. A
#'   `same_name` group lists every path with that name, so two of them may share bytes and
#'   also be a `same_bytes` row. Rows are ordered by `problem`, then `key`.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos)
#'
#' # The original IMG_0001.JPG and its resized copy share a name, not their bytes.
#' y <- flk_check_duplicates(x)
#' y[c("problem", "key", "detail")]
#' sub(paste0(photos, "/"), "", y$paths[[1]], fixed = TRUE)
#'
#' # A copy under another name has the same bytes.
#' dir <- file.path(tempdir(), "flick-example")
#' dir.create(dir, showWarnings = FALSE)
#' file.copy(file.path(photos, "site_a", "IMG_0002.JPG"), file.path(dir, "renamed.jpg"))
#' x2 <- flk_index_read(c(file.path(photos, "site_a"), dir))
#' flk_check_duplicates(x2)[c("problem", "detail")]
#' unlink(dir, recursive = TRUE)
flk_check_duplicates <- function(x, ignore_case = TRUE) {
  check_need(x, c("path", "checksum"))
  chk::chk_flag(ignore_case)

  # Held as bytes, so one path under two marks is one path in every locale.
  path <- text_native(as.character(x$path))
  checksum <- check_text(x$checksum)
  keep <- !is.na(checksum)
  if ("size" %in% names(x)) keep <- keep & !(!is.na(x$size) & x$size == 0)
  # A symbolic link holds no bytes of its own (its `symlink` says where it leads), so it is
  # never a copy. With no `symlink` column every path is a file. A path is a link if any of its
  # rows says so, those left out below included: rows from two readings can disagree when a
  # file was replaced by a link between them (one that leads nowhere, say), and a link
  # counted as a copy is the unsafe way round. A missing path marks no other.
  link <- if ("symlink" %in% names(x)) !is.na(check_text(x$symlink)) else logical(nrow(x))
  all_where <- path_tidy(path)
  link <- all_where %in% all_where[link & !is.na(all_where)]
  path <- path[keep]
  checksum <- checksum[keep]
  link <- link[keep]
  name <- basename(path)
  if (ignore_case) name <- fold_case(name)

  # Where each path leads, from its text alone, so one folder listed twice under two
  # spellings gives one path. Every count below is of `where`.
  where <- path_tidy(path)

  # The groups sharing a value of `by` for which `ok(rows)` holds, with what each sentence
  # counts. With `files`, symbolic links are left out first.
  groups <- function(by, ok, files = FALSE) {
    i <- if (files) which(!link) else seq_along(path)
    rows <- group_rows(by, i)
    rows <- rows[vapply(rows, ok, logical(1))]
    count <- function(f) vapply(rows, f, integer(1))
    list(
      rows = rows,
      paths = lapply(rows, function(i) path[i]),
      places = count(function(i) length(unique(where[i]))),
      spellings = count(function(i) length(unique(path[i]))),
      sums = count(function(i) length(unique(checksum[i])))
    )
  }
  bytes <- groups(checksum, function(i) length(unique(where[i])) > 1L, files = TRUE)
  # One path written several ways; with two checksums it is two snapshots of a path, not
  # one, so it is not joined.
  same <- groups(where, function(i) length(unique(path[i])) > 1L && length(unique(checksum[i])) == 1L)
  names_ <- groups(name, function(i) length(unique(where[i])) > 1L && length(unique(checksum[i])) > 1L)
  first <- function(g, v) vapply(g$rows, function(i) v[i[[1]]], character(1))

  # The links with each group's bytes: deleting a path one of them leads to leaves it leading
  # to nothing, so the sentence says they are there.
  linked <- vapply(first(bytes, checksum), function(k) {
    length(unique(where[link & checksum == k]))
  }, integer(1), USE.NAMES = FALSE)
  out <- rbind(
    check_rows(
      "duplicates", rep("same_bytes", length(bytes$rows)), bytes$paths,
      detail = paste0(
        sprintf("%d paths have the same bytes", bytes$places),
        ifelse(linked == 0L, "", sprintf(
          "; %d symbolic link%s %s them too", linked,
          ifelse(linked == 1L, "", "s"), ifelse(linked == 1L, "has", "have")
        ))
      ),
      key = first(bytes, checksum)
    ),
    check_rows(
      "duplicates", rep("same_path", length(same$rows)), same$paths,
      detail = sprintf("one path is written %d ways (a folder listed twice, say)", same$spellings),
      key = first(same, checksum)
    ),
    check_rows(
      "duplicates", rep("same_name", length(names_$rows)), names_$paths,
      detail = sprintf(
        "%d paths are named %s, with %d different checksums",
        names_$places, first(names_, name), names_$sums
      ),
      key = first(names_, name)
    )
  )
  check_order(out)
}

# A path's text with `.` segments and repeated `/` removed, keeping a leading `/` and every
# `..`: `x/..` leads elsewhere when `x` is a link, which the text cannot show.
path_tidy <- function(p) {
  parts <- strsplit(p, "/", fixed = TRUE, useBytes = TRUE)
  out <- vapply(parts, function(s) paste(s[nzchar(s) & s != "."], collapse = "/"), character(1))
  out <- text_native(out)
  out <- ifelse(startsWith(p, "/"), paste0("/", out), out)
  out[is.na(p)] <- NA_character_
  out
}
