#' Report files with the same bytes, and files with the same name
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
#' Copies are counted as files, not paths. Two paths that reach one file, a symbolic link
#' and the file it points to, or one folder listed twice, are that file, not two copies of
#' it: they are reported as `same_file`, so deleting one path as a duplicate does not take
#' the photo with it. Which file a path reaches is read from the file system when the check
#' runs; a path that no longer exists counts as a file of its own.
#'
#' Nothing is deleted or moved: what to do with a duplicate is the caller's decision.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`. A row
#'   with no checksum, or (where `x` has `size`) an empty file, is left out, since every
#'   empty file has the same checksum; [flk_check_read()] reports both. Every other row is
#'   compared, a file that is not a photo included.
#' @param ignore_case Logical. Compare names ignoring case, so `IMG_0001.JPG` and
#'   `img_0001.jpg` are one name.
#'
#' @return A [tibble::tibble] with one row per group of files, in the shape every
#'   `flk_check_*()` function returns, so their results bind with `rbind()`:
#'
#'   - `check`: `"duplicates"`.
#'   - `problem`: `"same_bytes"`, two or more files with one checksum; `"same_file"`, one
#'     file reached by two or more paths; or `"same_name"`, two or more paths with one file
#'     name and more than one checksum.
#'   - `key`: the checksum (`same_bytes`, `same_file`), or the name (`same_name`; lower case
#'     when `ignore_case`).
#'   - `paths`: a list column, every path in the group. A `same_bytes` group lists every
#'     path, so a file reached by two paths appears in both its `same_file` row and here.
#'   - `project`, `site`, `view`: `NA` for this check.
#'   - `detail`: one sentence saying what the files share.
#'
#'   A group of files with one name and one checksum is reported as `same_bytes` only. A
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

  path <- as.character(x$path)
  checksum <- as.character(x$checksum)
  keep <- !is.na(checksum)
  if ("size" %in% names(x)) keep <- keep & !(!is.na(x$size) & x$size == 0)
  path <- path[keep]
  checksum <- checksum[keep]
  name <- basename(path)
  if (ignore_case) name <- tolower(name)

  # The file each path reaches, by device and inode with links followed, so a link and its
  # target, or a folder listed twice, are one file. A path that cannot be read now (moved
  # since it was indexed) is a file of its own.
  file <- paste0("path:", path)
  if (length(path)) {
    info <- fs::file_info(path, fail = FALSE, follow = TRUE)
    known <- !is.na(info$device_id) & !is.na(info$inode)
    file[known] <- sprintf("%.0f:%.0f", info$device_id[known], info$inode[known])
  }

  # The groups of rows sharing a value of `by` for which `ok(rows)` is true.
  groups <- function(by, ok) {
    rows <- split(seq_along(path), by)
    rows <- unname(rows[vapply(rows, ok, logical(1))])
    list(
      rows = rows,
      paths = lapply(rows, function(i) path[i]),
      n_files = vapply(rows, function(i) length(unique(file[i])), integer(1)),
      n_paths = vapply(rows, function(i) length(unique(path[i])), integer(1)),
      n_sums = vapply(rows, function(i) length(unique(checksum[i])), integer(1))
    )
  }
  bytes <- groups(checksum, function(i) length(unique(file[i])) > 1L)
  same <- groups(file, function(i) length(unique(path[i])) > 1L)
  names_ <- groups(name, function(i) length(unique(path[i])) > 1L && length(unique(checksum[i])) > 1L)
  first <- function(g, v) vapply(g$rows, function(i) v[i[[1]]], character(1))

  out <- rbind(
    check_rows(
      "duplicates", rep("same_bytes", length(bytes$rows)), bytes$paths,
      detail = sprintf("%d files have the same bytes", bytes$n_files),
      key = first(bytes, checksum)
    ),
    check_rows(
      "duplicates", rep("same_file", length(same$rows)), same$paths,
      detail = sprintf("one file is reached by %d paths (a link, or a folder listed twice)", same$n_paths),
      key = first(same, checksum)
    ),
    check_rows(
      "duplicates", rep("same_name", length(names_$rows)), names_$paths,
      detail = sprintf(
        "%d files are named %s, with %d different checksums",
        names_$n_paths, first(names_, name), names_$n_sums
      ),
      key = first(names_, name)
    )
  )
  check_order(out)
}
