# Read what flick needs from a JPEG's bytes, in base R: the pixel size of its frame, and from
# its EXIF block the time taken and its offset, the GPS position, the camera and the
# orientation. Never raises: whatever cannot be read is NA, and why is in `problems`.
#
# The segments are walked by their lengths up to the start of the scan. A search of the bytes
# for a frame marker would also find the frame of the thumbnail an EXIF block can carry.
jpeg_meta <- function(b) {
  out <- list(
    width = NA_integer_, height = NA_integer_, datetime = NA_character_,
    offset = NA_character_, gps_lat = NA_real_, gps_lon = NA_real_, make = NA_character_,
    model = NA_character_, orientation = NA_integer_, problems = character()
  )
  n <- length(b)
  ff <- as.raw(0xff)
  exif_id <- as.raw(c(0x45, 0x78, 0x69, 0x66, 0x00, 0x00)) # "Exif\0\0"
  # Frame headers: C0 to CF, except C4 (Huffman tables), C8 (reserved) and CC (arithmetic).
  sof <- setdiff(0xc0:0xcf, c(0xc4, 0xc8, 0xcc))
  exif <- NULL
  frame <- FALSE
  ended <- FALSE
  broken <- FALSE
  malformed <- function() {
    out$problems <<- c(out$problems, "a JPEG segment is malformed")
    broken <<- TRUE
  }

  i <- 3L # just past the start-of-image marker
  repeat {
    if (i > n) {
      ended <- TRUE
      break
    }
    if (b[i] != ff) {
      malformed()
      break
    }
    while (i <= n && b[i] == ff) i <- i + 1L # fill bytes before a marker
    if (i > n) {
      ended <- TRUE
      break
    }
    marker <- as.integer(b[i])
    i <- i + 1L
    if (marker %in% c(0xd9, 0xda)) break # end of image, or the scan: no more headers
    if (marker %in% c(0x01, 0xd0:0xd7)) next # markers with no length
    if (i + 1L > n) {
      ended <- TRUE
      break
    }
    len <- as.integer(b[i]) * 256L + as.integer(b[i + 1L])
    if (len < 2L) {
      malformed()
      break
    }
    if (i + len - 1L > n) {
      ended <- TRUE
      break
    }
    seg <- b[seq.int(i + 2L, length.out = len - 2L)]
    if (marker == 0xe1 && is.null(exif) && length(seg) > 6L && identical(seg[1:6], exif_id)) {
      exif <- seg[-(1:6)]
    }
    if (marker %in% sof && !frame && length(seg) >= 5L) {
      h <- as.integer(seg[2]) * 256L + as.integer(seg[3])
      w <- as.integer(seg[4]) * 256L + as.integer(seg[5])
      if (w > 0L && h > 0L) {
        out$width <- w
        out$height <- h
      }
      frame <- TRUE
    }
    i <- i + len
  }

  if (ended && frame) {
    out$problems <- c(out$problems, "the file ends before its image data; it may be cut short")
  } else if (ended) {
    out$problems <- c(out$problems, "the file ends before its image frame; it may be cut short")
  } else if (!frame && !broken) {
    out$problems <- c(out$problems, "no image frame found")
  }

  if (is.null(exif)) {
    # Only a walk that reached the scan can say the file has no EXIF block.
    if (!ended && !broken) out$problems <- c(out$problems, "no EXIF block")
    return(out)
  }
  tags <- tryCatch(tiff_tags(exif), error = function(e) NULL)
  if (is.null(tags)) {
    out$problems <- c(out$problems, "the EXIF block is malformed")
    return(out)
  }
  out[names(tags$values)] <- tags$values
  out$problems <- c(out$problems, tags$problems)
  out
}

# The tags flick reads from a TIFF structure (an EXIF block holds one): IFD0, the Exif IFD
# and the GPS IFD. The thumbnail's IFD1 is not followed. Every offset is checked against the
# block, and a read past it raises an error the caller turns into a problem.
tiff_tags <- function(t) {
  n <- length(t)
  need <- function(off, len) {
    if (is.na(off) || off < 0 || off + len > n) stop("offset outside the EXIF block")
  }
  need(0, 8)
  le <- if (identical(t[1:2], as.raw(c(0x49, 0x49)))) {
    TRUE
  } else if (identical(t[1:2], as.raw(c(0x4d, 0x4d)))) {
    FALSE
  } else {
    stop("unknown byte order")
  }
  bytes <- function(off, k) {
    need(off, k)
    x <- as.numeric(t[off + seq_len(k)])
    if (le) x else rev(x)
  }
  u16 <- function(off) sum(bytes(off, 2) * 256^(0:1))
  u32 <- function(off) sum(bytes(off, 4) * 256^(0:3))
  if (u16(2) != 42) stop("not a TIFF structure")

  type_size <- c(1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8, 4) # TIFF types 1 to 13 (13: an IFD offset)
  read_ifd <- function(off) {
    count <- u16(off)
    need(off + 2, count * 12)
    entries <- list()
    for (k in seq_len(count)) {
      e <- off + 2 + (k - 1) * 12
      type <- u16(e + 2)
      if (type < 1 || type > 13) next
      n_val <- u32(e + 4)
      size <- type_size[type] * n_val
      entries[[as.character(u16(e))]] <- list(
        type = type, count = n_val, at = if (size <= 4) e + 8 else u32(e + 8)
      )
    }
    entries
  }
  ascii <- function(entry) {
    if (is.null(entry) || entry$type != 2) return(NA_character_)
    need(entry$at, entry$count)
    r <- t[entry$at + seq_len(entry$count)]
    nul <- match(as.raw(0), r, nomatch = length(r) + 1L)
    r <- r[seq_len(nul - 1L)]
    s <- rawToChar(r)
    if (!validUTF8(s)) s <- iconv(s, "latin1", "UTF-8")
    s <- trimws(s)
    if (is.na(s) || !nzchar(s)) NA_character_ else s
  }
  short <- function(entry) {
    if (is.null(entry) || entry$type != 3 || entry$count < 1) return(NA_real_)
    u16(entry$at)
  }
  pointer <- function(entry) {
    if (is.null(entry) || !entry$type %in% c(4, 13) || entry$count < 1) return(NA_real_)
    u32(entry$at)
  }
  rationals <- function(entry, k) {
    if (is.null(entry) || entry$type != 5 || entry$count < k) return(rep(NA_real_, k))
    vapply(seq_len(k) - 1, function(j) {
      num <- u32(entry$at + 8 * j)
      den <- u32(entry$at + 8 * j + 4)
      if (den == 0) NA_real_ else num / den
    }, numeric(1))
  }

  values <- list()
  problems <- character()
  ifd0 <- read_ifd(u32(4))
  values$make <- ascii(ifd0[["271"]])
  values$model <- ascii(ifd0[["272"]])
  o <- short(ifd0[["274"]])
  values$orientation <- if (!is.na(o) && o >= 1 && o <= 8) as.integer(o) else NA_integer_

  exif_at <- pointer(ifd0[["34665"]])
  if (!is.na(exif_at)) {
    exif_ifd <- read_ifd(exif_at)
    values$datetime <- ascii(exif_ifd[["36867"]]) # DateTimeOriginal
    values$offset <- ascii(exif_ifd[["36881"]]) # OffsetTimeOriginal
  }

  gps_at <- pointer(ifd0[["34853"]])
  if (!is.na(gps_at)) {
    gps <- read_ifd(gps_at)
    deg <- function(x) sum(x * c(1, 1 / 60, 1 / 3600))
    lat <- deg(rationals(gps[["2"]], 3))
    lon <- deg(rationals(gps[["4"]], 3))
    lat_ref <- ascii(gps[["1"]])
    lon_ref <- ascii(gps[["3"]])
    status <- ascii(gps[["9"]])
    if (!is.na(lat) || !is.na(lon)) {
      if (identical(status, "V")) {
        problems <- c(problems, "the GPS fix is marked void, so no position is given")
      } else if (!lat_ref %in% c("N", "S") || !lon_ref %in% c("E", "W")) {
        problems <- c(problems, "the GPS position has no hemisphere (N/S, E/W), so none is given")
      } else if (is.na(lat) || is.na(lon)) {
        problems <- c(problems, "the GPS position is incomplete, so none is given")
      } else {
        lat <- if (lat_ref == "S") -lat else lat
        lon <- if (lon_ref == "W") -lon else lon
        if (abs(lat) > 90 || abs(lon) > 180) {
          problems <- c(problems, "the GPS position is out of range, so none is given")
        } else {
          values$gps_lat <- lat
          values$gps_lon <- lon
        }
      }
    }
  }
  list(values = values, problems = problems)
}
