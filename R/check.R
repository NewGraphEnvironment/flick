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
# with one character vector per row; each is held as its bytes (`text_native()`), made unique
# and sorted by its bytes (`sort_bytes()`), so neither depends on the locale or on how a reader
# marked a path, a missing path kept last rather than dropped.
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
  out$paths <- lapply(paths, function(p) sort_bytes(unique(text_native(as.character(p))), na.last = TRUE))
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

# A text column as character, held as its bytes (`text_native()`, so one value under two marks
# is one value in every locale), with a blank (empty or only spaces) read as missing: a CSV
# round trip (`write.csv(na = "")`, `data.table::fwrite()`) brings a missing value back as "".
# Blanks are found by bytes: `trimws()` aborts on text that is not valid in the locale.
check_text <- function(v) {
  v <- text_number(v)
  v[!is.na(v) & !nzchar(gsub("[[:space:]]", "", v, useBytes = TRUE))] <- NA_character_
  v
}

# A column as text, held as its bytes (`text_native()`). A number is written in full:
# `as.character()` writes a double such as 100000 as "1e+05", so a numeric site id would become
# a folder or a stored id that matches nothing. Only a plain double is formatted here: a classed
# one (a date, a time, `bit64::integer64`, whose bits are not the number) is left to its own
# `as.character()` method.
text_number <- function(v) {
  if (is.double(v) && !is.object(v)) {
    out <- rep(NA_character_, length(v))
    ok <- !is.na(v)
    out[ok] <- trimws(formatC(v[ok], digits = 15, format = "fg"))
    return(text_native(out))
  }
  text_native(as.character(v))
}
