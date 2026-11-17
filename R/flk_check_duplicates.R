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
#' runs. A path that no longer exists, in a group where another path does, is not a copy:
#' it is left out of the group's `paths` and counted in its `detail`. Where no path in a
#' group exists on this machine (rows read elsewhere), each path stands for a file.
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
#'   - `paths`: a list column, every path in the group that exists (see above). A
#'     `same_bytes` group lists every such path, so a file reached by two paths appears in
#'     both its `same_file` row and here.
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
  # target, or a folder listed twice, are one file. NA where the path cannot be read now.
  file <- rep(NA_character_, length(path))
  if (length(path)) {
    info <- fs::file_info(path, fail = FALSE, follow = TRUE)
    known <- !is.na(info$device_id) & !is.na(info$inode)
    file[known] <- sprintf("%.0f:%.0f", info$device_id[known], info$inode[known])
  }
  here <- !is.na(file)

  # Every count and path list below comes from `members()`. In a group where any path is on
  # this machine, a path that is gone is no copy, so it is left out and counted in `gone`;
  # where none is (rows read elsewhere), each path stands for its file.
  members <- function(i) if (any(here[i])) i[here[i]] else i
  file_of <- function(i) ifelse(here[i], file[i], paste0("path:", path[i]))
  n_files <- function(i) length(unique(file_of(members(i))))
  # The groups sharing a value of `by` for which `ok(members)` holds.
  groups <- function(by, ok) {
    rows <- unname(split(seq_along(path), by))
    rows <- rows[vapply(rows, function(i) ok(members(i)), logical(1))]
    kept <- lapply(rows, members)
    list(
      kept = kept,
      paths = lapply(kept, function(i) path[i]),
      files = vapply(kept, function(i) length(unique(file_of(i))), integer(1)),
      paths_n = vapply(kept, function(i) length(unique(path[i])), integer(1)),
      sums = vapply(kept, function(i) length(unique(checksum[i])), integer(1)),
      gone = vapply(seq_along(rows), function(k) {
        length(setdiff(unique(path[rows[[k]]]), path[kept[[k]]]))
      }, integer(1))
    )
  }
  bytes <- groups(checksum, function(i) n_files(i) > 1L)
  # Paths reaching one file: only paths on this machine can be known to.
  same <- groups(ifelse(here, file, paste0("path:", path)), function(i) all(here[i]) && length(unique(path[i])) > 1L)
  names_ <- groups(name, function(i) n_files(i) > 1L && length(unique(checksum[i])) > 1L)
  first <- function(g, v) vapply(g$kept, function(i) v[i[[1]]], character(1))
  gone <- function(g) {
    ifelse(g$gone == 0L, "", sprintf(
      "; %d other path%s listed no longer exist%s", g$gone,
      ifelse(g$gone == 1L, "", "s"), ifelse(g$gone == 1L, "s", "")
    ))
  }

  out <- rbind(
    check_rows(
      "duplicates", rep("same_bytes", length(bytes$kept)), bytes$paths,
      detail = paste0(sprintf("%d files have the same bytes", bytes$files), gone(bytes)),
      key = first(bytes, checksum)
    ),
    check_rows(
      "duplicates", rep("same_file", length(same$kept)), same$paths,
      detail = sprintf("one file is reached by %d paths (a link, or a folder listed twice)", same$paths_n),
      key = first(same, checksum)
    ),
    check_rows(
      "duplicates", rep("same_name", length(names_$kept)), names_$paths,
      detail = paste0(sprintf(
        "%d files are named %s, with %d different checksums",
        names_$files, first(names_, name), names_$sums
      ), gone(names_)),
      key = first(names_, name)
    )
  )
  check_order(out)
}
