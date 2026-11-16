# What a file is, from its first bytes rather than its name: an IANA media type, or NA when
# the bytes are none flick recognises. `h` is the file's first bytes (64 are enough). For a
# PNG the pixel size sits in the header too, so it is returned here and needs no other reader.
media_sniff <- function(h) {
  out <- list(type = NA_character_, width = NA_integer_, height = NA_integer_)
  at <- function(off, bytes) {
    bytes <- if (is.character(bytes)) charToRaw(bytes) else as.raw(bytes)
    length(h) >= off + length(bytes) && identical(h[off + seq_along(bytes)], bytes)
  }
  u32be <- function(off) sum(as.numeric(h[off + 1:4]) * 256^(3:0))

  if (at(0, c(0xff, 0xd8, 0xff))) {
    out$type <- "image/jpeg"
  } else if (at(0, c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a))) {
    out$type <- "image/png"
    if (at(12, "IHDR") && length(h) >= 24) {
      w <- u32be(16)
      ht <- u32be(20)
      if (w > 0 && ht > 0 && w <= .Machine$integer.max && ht <= .Machine$integer.max) {
        out$width <- as.integer(w)
        out$height <- as.integer(ht)
      }
    }
  } else if (at(0, c(0x49, 0x49, 0x2a, 0x00)) || at(0, c(0x4d, 0x4d, 0x00, 0x2a))) {
    out$type <- "image/tiff"
  } else if (at(0, "GIF87a") || at(0, "GIF89a")) {
    out$type <- "image/gif"
  } else if (at(0, "RIFF") && at(8, "WEBP")) {
    out$type <- "image/webp"
  } else if (at(0, "RIFF") && at(8, "AVI ")) {
    out$type <- "video/x-msvideo"
  } else if (at(4, "ftyp") && length(h) >= 12) {
    out$type <- ftyp_type(h)
  }
  out
}

# An ISO base media file (HEIC, HEIF, AVIF, MP4, MOV) names its kind in its `ftyp` box: a
# major brand, then compatible brands. `mif1` alone is shared by HEIC and AVIF, so the
# compatible brands decide.
ftyp_type <- function(h) {
  box <- sum(as.numeric(h[1:4]) * 256^(3:0))
  end <- min(length(h), if (box >= 16) box else length(h))
  starts <- c(9L, if (end >= 20) seq.int(17L, end - 3L, by = 4L))
  brands <- vapply(starts, function(i) {
    b <- h[i:(i + 3L)]
    if (any(b == as.raw(0))) "" else rawToChar(b)
  }, character(1))
  major <- brands[1]
  heic <- c("heic", "heix", "heim", "heis")
  mp4 <- c("isom", "iso2", "iso4", "iso5", "iso6", "mp41", "mp42", "avc1", "M4V ", "dash")
  if (major %in% heic) return("image/heic")
  if (major == "avif") return("image/avif")
  if (major == "qt  ") return("video/quicktime")
  if (any(brands %in% heic)) return("image/heic")
  if ("avif" %in% brands) return("image/avif")
  if (any(brands %in% c("hevc", "hevx"))) return("image/heic-sequence")
  if (any(brands %in% c("mif1", "msf1"))) return("image/heif")
  if (any(brands %in% mp4)) return("video/mp4")
  NA_character_
}
