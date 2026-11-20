# A path's bytes, read the same in every locale (#17; research/encoding.md).
#
# Base R passes a string marked "unknown" to the system as its bytes, in any locale; fs
# converts it from the native encoding, which in a C or POSIX locale turns a non-ASCII name
# into the text `<c3><a9>`. A string marked UTF-8 fails the other way: base R cannot
# translate it to C. So flick holds text as its bytes marked "unknown", hands base R that,
# and hands fs a copy marked UTF-8, which fs passes through unchanged. fs is asked only what
# type a path is and whether a folder opens; what a folder holds comes from `list.files()`,
# since fs's listing converts the names it returns.

# Whether each string is ASCII (NA stays NA).
is_ascii <- function(x) {
  out <- rep(NA, length(x))
  ok <- !is.na(x)
  out[ok] <- vapply(x[ok], function(s) all(charToRaw(s) < as.raw(0x80)), logical(1), USE.NAMES = FALSE)
  out
}

# Text as its bytes marked "unknown", as `list.files()` and `read.csv()` give it, so base R
# reads a path in any locale, and `unique()`, `match()` and `%in%` compare two copies of one
# value by their bytes (outside a UTF-8 locale R compares a UTF-8 copy and an "unknown" one as
# different). Text marked UTF-8 (from fs, jsonlite or a script) or "bytes" (from a
# `useBytes = TRUE` split) keeps its bytes; Latin-1 is converted to UTF-8 first, so its
# letters keep their meaning. Off Windows only: there a name is UTF-16 on disk and R's native
# encoding carries it; there only "bytes" is re-marked.
text_native <- function(x) {
  if (!length(x)) return(x)
  marked <- if (.Platform$OS.type == "windows") "bytes" else c("UTF-8", "bytes")
  if (.Platform$OS.type != "windows") {
    latin1 <- !is.na(x) & Encoding(x) == "latin1"
    if (any(latin1)) x[latin1] <- enc2utf8(x[latin1])
  }
  re <- !is.na(x) & Encoding(x) %in% marked
  if (any(re)) Encoding(x)[re] <- "unknown"
  x
}

# The copy of `path` to hand fs: non-ASCII strings marked "unknown" re-marked UTF-8, bytes
# unchanged, so fs passes the name on disk to the system. On Windows outside a UTF-8 locale an
# "unknown" string is in the native code page, which fs converts right, so it is left alone.
path_fs <- function(path) {
  if (!length(path)) return(path)
  if (.Platform$OS.type == "windows" && !isTRUE(l10n_info()[["UTF-8"]])) return(path)
  native <- !is.na(path) & Encoding(path) == "unknown" & !is_ascii(path)
  if (any(native)) Encoding(path)[native] <- "UTF-8"
  path
}

# Text as a message shows it. Outside a UTF-8 locale, and for text that is not valid UTF-8 in
# any locale, cli cannot translate it and warns before the error it was asked to raise, so
# such text is shown escaped (`d\303\251`); the condition carries the text itself in a field.
path_show <- function(path) {
  utf8 <- isTRUE(l10n_info()[["UTF-8"]])
  wide <- !is.na(path) & !is_ascii(path)
  if (utf8) wide <- wide & !validUTF8(path)
  path[wide] <- vapply(path[wide], function(p) {
    Encoding(p) <- "bytes"
    encodeString(p)
  }, character(1), USE.NAMES = FALSE)
  path
}

# Text folded to lower case, the same in every locale. Valid UTF-8 is folded as UTF-8 under a
# UTF-8 locale: outside one, Linux's `tolower()` folds only ASCII letters (macOS and Windows
# use R's own tables), so the locale's character type is switched to a UTF-8 one for the call
# and restored. Text that is not valid UTF-8, and all text where no UTF-8 locale can be set,
# has only its ASCII letters folded, since `tolower()` aborts on it in a UTF-8 locale.
# Returned as `text_native()` gives it.
fold_case <- function(x) {
  x <- text_native(as.character(x))
  wide <- !is.na(x) & !is_ascii(x)
  x[!wide] <- tolower(x[!wide])
  if (!any(wide)) return(x)
  valid <- wide & validUTF8(x)
  if (any(valid) && !isTRUE(l10n_info()[["UTF-8"]])) {
    old <- Sys.getlocale("LC_CTYPE")
    on.exit(Sys.setlocale("LC_CTYPE", old), add = TRUE)
    set <- FALSE
    for (loc in c("C.UTF-8", "en_US.UTF-8", "UTF-8")) {
      if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) {
        set <- isTRUE(l10n_info()[["UTF-8"]])
        if (set) break
      }
    }
    if (!set) valid[] <- FALSE
  }
  if (any(valid)) {
    v <- x[valid]
    Encoding(v) <- "UTF-8"
    x[valid] <- tolower(v)
  }
  ascii_only <- wide & !valid
  x[ascii_only] <- vapply(x[ascii_only], function(s) {
    r <- charToRaw(s)
    up <- r >= as.raw(0x41) & r <= as.raw(0x5a)
    r[up] <- as.raw(as.integer(r[up]) + 32L)
    rawToChar(r)
  }, character(1), USE.NAMES = FALSE)
  text_native(x)
}

# The extension of each path's last part, as `fs::path_ext()` gives it (the text after the
# last `.` of a name that does not start with one), read from the bytes, so a non-ASCII name
# is read in every locale and one that is not valid UTF-8 is not dropped.
path_ext_bytes <- function(path) {
  b <- basename(path)
  has <- !is.na(b) & grepl("^.+\\.[^.]+$", b, useBytes = TRUE) & !startsWith(b, ".")
  out <- rep("", length(b))
  out[has] <- sub("^.*\\.", "", b[has], useBytes = TRUE)
  out[is.na(b)] <- NA_character_
  out
}

# Indices of `x` grouped by value, compared by their bytes: `split()` builds a factor, which
# sorts its levels in the locale's collation and can abort on text not valid in it. Groups come
# in order of first appearance; NA is left out, as `split()` leaves it.
group_rows <- function(x, i = seq_along(x)) {
  v <- x[i]
  keep <- !is.na(v)
  i <- i[keep]
  v <- v[keep]
  unname(split(i, match(v, unique(v))))
}
