# `x` sorted by its bytes, each string returned unchanged. The sort is radix, so the order
# does not depend on the locale. A radix sort refuses a non-ASCII string marked "unknown", as
# `list.files()`, `read.csv()` and `basename()` return one, when it comes first (R 4.5.2), so
# the order is taken from a copy in which those strings are marked "bytes" and compared as
# they are. They are not converted with `enc2utf8()`: outside a UTF-8 or Latin-1 locale that
# rewrites an e with an acute accent as the text `<c3><a9>`, and the path would name no file (#13).
sort_bytes <- function(x, na.last = NA) {
  key <- x
  unknown <- !is.na(key) & Encoding(key) == "unknown"
  if (any(unknown)) Encoding(key)[unknown] <- "bytes" # `Encoding<-` refuses a zero-length value
  x[order(key, method = "radix", na.last = na.last)]
}

# The order of rows by several text keys, each compared by its bytes as `sort_bytes()` does,
# so the order does not depend on the locale and an "unknown" non-ASCII key is not refused.
order_bytes <- function(...) {
  keys <- lapply(list(...), function(key) {
    unknown <- !is.na(key) & Encoding(key) == "unknown"
    if (any(unknown)) Encoding(key)[unknown] <- "bytes"
    key
  })
  do.call(order, c(keys, method = "radix"))
}
