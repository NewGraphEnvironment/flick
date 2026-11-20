# A path's bytes, read the same in every locale (#17; research/encoding.md).
#
# Base R passes a string marked "unknown" to the system as its bytes, in any locale; fs
# converts it from the native encoding, which in a C or POSIX locale turns a non-ASCII name
# into the text `<c3><a9>`. A string marked UTF-8 fails the other way: base R cannot
# translate it to C. So flick holds a path as its bytes marked "unknown", hands base R that,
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

# Paths as their bytes marked "unknown", as `list.files()` gives them, so base R reads them in
# any locale. A path marked UTF-8 (from fs, a script, or `"é"`) keeps its bytes. Off
# Windows only: there a name is UTF-16 on disk and R's native encoding carries it.
path_native <- function(path) {
  if (.Platform$OS.type == "windows" || !length(path)) return(path)
  utf8 <- !is.na(path) & Encoding(path) == "UTF-8"
  if (any(utf8)) Encoding(path)[utf8] <- "unknown"
  path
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

# Paths as a message shows them. Outside a UTF-8 locale cli cannot translate a non-ASCII path
# and warns before the error it was asked to raise, so such a path is shown escaped
# (`d\303\251`); the condition carries the paths themselves in a field.
path_show <- function(path) {
  if (isTRUE(l10n_info()[["UTF-8"]])) return(path)
  wide <- !is.na(path) & !is_ascii(path)
  path[wide] <- vapply(path[wide], function(p) {
    Encoding(p) <- "bytes"
    encodeString(p)
  }, character(1), USE.NAMES = FALSE)
  path
}

# A key for comparing text by its bytes, whatever marks it: `unique()`, `match()`, `%in%` and
# `split()` on two marks of one value count it twice outside a UTF-8 locale, and abort on a
# string that is not valid in the locale. The key is only compared, never shown.
bytes_key <- function(x) {
  x <- as.character(x)
  if (!length(x)) return(x)
  wide <- !is.na(x) & Encoding(x) != "bytes" & !is_ascii(x)
  if (any(wide)) {
    x[wide] <- vapply(x[wide], function(s) {
      if (Encoding(s) == "latin1") s <- enc2utf8(s)
      Encoding(s) <- "bytes"
      s
    }, character(1), USE.NAMES = FALSE)
  }
  x
}

# Text folded to lower case as a comparison key, the same in every locale: valid UTF-8 is
# folded as UTF-8 (`tolower()` of a copy marked UTF-8 folds `É` in a C locale as in a UTF-8
# one), and text that is not valid UTF-8 has only its ASCII letters folded, since
# `tolower()` aborts on it in a UTF-8 locale. A key: compared, never shown.
fold_key <- function(x) {
  x <- as.character(x)
  wide <- !is.na(x) & !is_ascii(x)
  x[!wide] <- tolower(x[!wide])
  if (any(wide)) {
    x[wide] <- vapply(x[wide], function(s) {
      if (Encoding(s) == "latin1") s <- enc2utf8(s)
      if (validUTF8(s)) {
        Encoding(s) <- "UTF-8"
        return(tolower(s))
      }
      r <- charToRaw(s)
      up <- r >= as.raw(0x41) & r <= as.raw(0x5a)
      r[up] <- as.raw(as.integer(r[up]) + 32L)
      rawToChar(r)
    }, character(1), USE.NAMES = FALSE)
  }
  bytes_key(x)
}

# The extension of each path's last part, as `fs::path_ext()` gives it (the text after the
# last `.` of a name that does not start with one), read from the bytes, so a non-ASCII name
# is read in every locale.
path_ext_bytes <- function(path) {
  b <- basename(path)
  has <- !is.na(b) & grepl("^.+\\.[^.]+$", b, useBytes = TRUE) & !startsWith(b, ".")
  out <- rep("", length(b))
  out[has] <- sub("^.*\\.", "", b[has], useBytes = TRUE)
  out[is.na(b)] <- NA_character_
  out
}
