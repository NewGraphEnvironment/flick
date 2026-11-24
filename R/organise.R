# The rows `flk_organise_rename()` returns: one per file it was asked to place, saying where it
# went or why it did not go. The shape is flick's own, not a crate table: it reports what was
# done, and a caller who wants the copies as rows reads them with `flk_index_read()`.
flk_proto_organise <- function(n = 0L) {
  tibble::tibble(
    from = character(n),
    checksum = rep(NA_character_, n),
    to = rep(NA_character_, n),
    status = character(n),
    detail = rep(NA_character_, n)
  )
}

# Text with its ASCII letters raised to upper case (or lowered), by bytes, every other byte
# unchanged, so the result does not depend on the locale, as `toupper()` and `tolower()` on
# non-ASCII text do.
case_ascii <- function(x, upper = TRUE) {
  x <- text_native(as.character(x))
  ok <- !is.na(x)
  from <- if (upper) as.raw(c(0x61, 0x7a)) else as.raw(c(0x41, 0x5a))
  shift <- if (upper) -32L else 32L
  x[ok] <- vapply(x[ok], function(s) {
    r <- charToRaw(s)
    hit <- r >= from[1] & r <= from[2]
    r[hit] <- as.raw(as.integer(r[hit]) + shift)
    rawToChar(r)
  }, character(1), USE.NAMES = FALSE)
  text_native(x)
}

# Whether each value is unsafe as one part of a file name: it would reach another folder (`/`,
# `\`, `.`, `..`), is not portable (`:*?"<>|`, which Windows refuses), holds a control
# character, or begins or ends with a space, which a file system or a later reader may drop.
# Read by bytes, so the answer does not depend on the locale. NA is not unsafe; it is missing.
name_unsafe <- function(x) {
  out <- rep(FALSE, length(x))
  ok <- !is.na(x)
  v <- x[ok]
  control <- vapply(v, function(s) {
    r <- charToRaw(s)
    any(r < as.raw(0x20) | r == as.raw(0x7f))
  }, logical(1), USE.NAMES = FALSE)
  out[ok] <- control |
    grepl('[/\\\\:*?"<>|]', v, useBytes = TRUE) |
    grepl("^[ ]|[ ]$", v, useBytes = TRUE) |
    v %in% c(".", "..")
  out
}
