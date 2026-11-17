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
#'   - `problem`: `"same_bytes"`, two or more paths with one checksum; or `"same_name"`, two
#'     or more paths with one file name and more than one checksum.
#'   - `key`: the checksum, or the name (lower case when `ignore_case`).
#'   - `paths`: a list column, every path in the group.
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

  # One group per value of `by` with two or more distinct paths and, for names, more than one
  # checksum.
  groups <- function(by, min_checksums) {
    paths <- split(path, by)
    sums <- split(checksum, by)
    hit <- vapply(paths, function(p) length(unique(p)) > 1L, logical(1)) &
      vapply(sums, function(s) length(unique(s)) >= min_checksums, logical(1))
    list(key = names(paths)[hit], paths = unname(paths[hit]), sums = unname(sums[hit]))
  }
  bytes <- groups(checksum, 1L)
  names_ <- groups(name, 2L)

  out <- rbind(
    check_rows(
      "duplicates", rep("same_bytes", length(bytes$key)), bytes$paths,
      detail = sprintf("%d files have the same bytes", lengths(lapply(bytes$paths, unique))),
      key = bytes$key
    ),
    check_rows(
      "duplicates", rep("same_name", length(names_$key)), names_$paths,
      detail = sprintf(
        "%d files are named %s, with %d different checksums",
        lengths(lapply(names_$paths, unique)), names_$key, lengths(lapply(names_$sums, unique))
      ),
      key = names_$key
    )
  )
  check_order(out)
}
