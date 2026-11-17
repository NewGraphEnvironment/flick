#' Report the files that were not fully read
#'
#' Turns the rows of [flk_index_read()] into one problem row for each listed file whose bytes or
#' metadata were not read: a file that could not be opened, an empty file, a file that is
#' not an image or video, and a photo whose metadata is missing or could not be read. Every
#' such file is a row, so a file is never left out of a report because it failed.
#'
#' @param x A data frame from [flk_index_read()], or any with `path` and `checksum`. Its
#'   `size`, `media_type` and `problem` columns are used where it has them.
#'
#' @return A [tibble::tibble] with one row per row of `x` not fully read, in the shape every
#'   `flk_check_*()` function returns, so their results bind with `rbind()`:
#'
#'   - `check`: `"read"`.
#'   - `problem`: `"unreadable"` (no checksum: the bytes could not be read), `"empty"`
#'     (no bytes), `"not_a_photo"` (no media type: not a recognised image or video), or
#'     `"metadata"` (a photo whose `problem` says what was not read).
#'   - `project`, `site`, `view`, `key`: `NA` for this check.
#'   - `paths`: a list column, the file's path.
#'   - `detail`: the `problem` text from [flk_index_read()], or a sentence where `x` has
#'     none.
#'
#'   A row of `x` is reported once, under the first of those codes that applies. One file
#'   listed under two paths (a link, or a folder listed twice) is two rows here;
#'   [flk_check_duplicates()] reports the paths as one file. Rows are ordered by `problem`,
#'   then path. Nothing is printed, moved or deleted.
#' @export
#'
#' @examples
#' photos <- system.file("testdata", "photos", package = "flick")
#' x <- flk_index_read(photos)
#' y <- flk_check_read(x)
#' y$file <- basename(unlist(y$paths))
#' y[c("problem", "file", "detail")]
flk_check_read <- function(x) {
  check_need(x, c("path", "checksum"))
  path <- as.character(x$path)
  n <- length(path)
  col <- function(name, na) if (name %in% names(x)) x[[name]] else rep(na, n)
  size <- as.double(col("size", NA_real_))
  media_type <- check_text(col("media_type", "known"))
  said <- check_text(col("problem", NA_character_))
  checksum <- check_text(x$checksum)

  problem <- rep(NA_character_, n)
  problem[!is.na(said)] <- "metadata"
  problem[is.na(media_type)] <- "not_a_photo"
  problem[!is.na(size) & size == 0] <- "empty"
  problem[is.na(checksum)] <- "unreadable"

  fallback <- c(
    unreadable = "the file could not be read",
    empty = "the file is empty",
    not_a_photo = "not a recognised image or video",
    metadata = "the metadata could not be read"
  )
  keep <- !is.na(problem)
  detail <- ifelse(is.na(said[keep]), unname(fallback[problem[keep]]), said[keep])
  out <- check_rows("read", problem[keep], as.list(path[keep]), detail)
  check_order(out)
}
