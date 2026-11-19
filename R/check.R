# The rows every `check` function returns: one per problem, with the files it concerns in a
# list column, so the results of the family bind together with `rbind()`. The shape is
# flick's own, not a crate table: a check is a report a caller acts on, not stored data
# (owner, 2026-11-17, #5).
flk_proto_checks <- function(n = 0L) {
  tibble::tibble(
    check = character(n),
    problem = character(n),
    project = rep(NA_character_, n),
    site = rep(NA_character_, n),
    view = rep(NA_character_, n),
    key = rep(NA_character_, n),
    paths = rep(list(character()), n),
    detail = character(n)
  )
}

# Problem rows from parallel vectors, recycled to the length of `problem`. `paths` is a list
# with one character vector per row; each is made unique and sorted (radix, so the order does
# not depend on the locale), a missing path kept last rather than dropped. Paths are marked
# UTF-8 first: a radix sort refuses a non-ASCII path marked "unknown", as `read.csv()` returns
# one.
check_rows <- function(check, problem, paths, detail,
                       project = NA_character_, site = NA_character_,
                       view = NA_character_, key = NA_character_) {
  n <- length(problem)
  out <- flk_proto_checks(n)
  if (!n) return(out)
  stopifnot(is.list(paths), length(paths) == n)
  out$check <- rep_len(check, n)
  out$problem <- problem
  out$project <- rep_len(as.character(project), n)
  out$site <- rep_len(as.character(site), n)
  out$view <- rep_len(as.character(view), n)
  out$key <- rep_len(as.character(key), n)
  out$paths <- lapply(paths, function(p) sort(unique(enc2utf8(as.character(p))), method = "radix", na.last = TRUE))
  out$detail <- rep_len(as.character(detail), n)
  out
}

# Rows in one order: by check, problem, project, site, view and key, then the first path.
check_order <- function(x) {
  first <- vapply(x$paths, function(p) if (length(p)) p[[1]] else NA_character_, character(1))
  o <- order(x$check, x$problem, x$project, x$site, x$view, x$key, first, method = "radix")
  x <- x[o, ]
  rownames(x) <- NULL
  x
}

# Refuse an `x` (or another argument) that is not a data frame holding `cols`.
check_need <- function(x, cols, arg = "x") {
  if (!is.data.frame(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be a data frame, not {.cls {class(x)}}.",
      class = c(paste0("flick_error_", arg), "flick_error")
    )
  }
  for (col in cols) {
    if (!col %in% names(x)) {
      cli::cli_abort(
        "{.arg {arg}} has no {.field {col}} column.",
        class = c(paste0("flick_error_", arg), "flick_error")
      )
    }
  }
  invisible(x)
}

# A text column as character, with a blank (empty or only spaces) read as missing: a CSV
# round trip (`write.csv(na = "")`, `data.table::fwrite()`) brings a missing value back as "".
check_text <- function(v) {
  v <- as.character(v)
  v[!is.na(v) & !nzchar(trimws(v))] <- NA_character_
  v
}
