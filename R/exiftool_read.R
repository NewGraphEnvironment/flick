# The metadata of files flick does not read itself (PNG, TIFF, HEIC, AVIF, video), through
# ExifTool by way of exiftoolr. Both are optional: without them these rows keep their path,
# checksum, size and media type, and `problem` says what to install.

exiftool_available <- function() {
  requireNamespace("exiftoolr", quietly = TRUE) &&
    isTRUE(tryCatch({
      suppressMessages(exiftoolr::exif_version(quiet = TRUE))
      TRUE
    }, error = function(e) FALSE))
}

exiftool_missing <- function(media_type) {
  paste0(
    "metadata not read: ", media_type, " is read through ExifTool; ",
    "install ExifTool and the exiftoolr package"
  )
}

# The ExifTool call, alone, so a test can stand in for it. `-G1` names each tag by its
# group (`ExifIFD:DateTimeOriginal`, `Composite:GPSLatitude`) and `-a` keeps a tag that more
# than one group holds, so the reader chooses, not ExifTool's priority. `structformat=jsonq`
# quotes every value, so a model named `1.10` is not read back as the number 1.1. exiftoolr
# warns when ExifTool prints nothing; those files are reported as returning nothing.
exiftool_run <- function(paths, tags) {
  # exiftoolr writes its argument file in UTF-8; ExifTool reads file names in the system's
  # character set unless told, which on Windows is not UTF-8.
  args <- c("-n", "-G1", "-a", "-api", "structformat=jsonq", "-charset", "filename=utf8")
  suppressWarnings(suppressMessages(
    exiftoolr::exif_read(paths, tags = tags, args = args, quiet = TRUE)
  ))
}

# The path flick hands ExifTool. exiftoolr passes paths one per line in an argument file,
# where ExifTool reads a line starting with `-` as an option (`-Comment=x` writes to the
# other files) and one starting with `#` as a comment. An absolute path starts with neither.
# A relative path is joined to the working directory as written, with no link resolved, so
# the string checked for line breaks is the string ExifTool receives.
exiftool_arg <- function(paths) {
  p <- path.expand(paths)
  absolute <- grepl("^(/|[A-Za-z]:[/\\\\]|\\\\\\\\)", p, useBytes = TRUE)
  ifelse(absolute, p, file.path(getwd(), p))
}

# What ExifTool is handed for each path: the path itself, or, off Windows, a link named
# `<n>.<ext>` to it in a temporary folder (`dir`, removed by the caller) for a non-ASCII path
# outside a UTF-8 locale, which exiftoolr would rewrite, and for a path that is not valid
# UTF-8 in any locale, which ExifTool would echo back into JSON that may not parse. `failed`
# marks a path whose link could not be made.
exiftool_alias <- function(arg, use) {
  out <- list(arg = arg, dir = character(), failed = logical(length(arg)))
  if (.Platform$OS.type == "windows") return(out)
  wide <- use & !is_ascii(arg) & (!isTRUE(l10n_info()[["UTF-8"]]) | !validUTF8(arg))
  if (!any(wide)) return(out)
  out$dir <- tempfile("flick-exiftool-")
  if (!dir.create(out$dir)) {
    out$failed <- wide
    return(out)
  }
  ext <- sub("^.*\\.([A-Za-z0-9]+)$", "\\1", basename(arg), useBytes = TRUE)
  ext <- ifelse(is_ascii(ext) & ext != basename(arg), paste0(".", ext), "")
  for (k in which(wide)) {
    link <- file.path(out$dir, paste0(k, ext[k]))
    if (isTRUE(suppressWarnings(file.symlink(arg[k], link)))) out$arg[k] <- link else out$failed[k] <- TRUE
  }
  out
}

# A path as ExifTool reports it back in `SourceFile`, for matching. On Windows ExifTool
# writes `/` for `\\`; elsewhere a backslash is a character of the file name, and rewriting it
# would give `a\\b.png` and `a/b.png` one key.
exiftool_key <- function(paths) {
  if (.Platform$OS.type == "windows") gsub("\\\\", "/", paths) else paths
}

# exiftoolr asks ExifTool for `-b`, under which a value that is not valid UTF-8 comes back
# as `base64:` and its bytes; exiftoolr does not decode it. Decode it as the JPEG reader
# reads text: UTF-8 where valid, otherwise Latin-1.
exiftool_text <- function(v) {
  v <- as.character(v)
  b64 <- !is.na(v) & startsWith(v, "base64:")
  v[b64] <- vapply(v[b64], function(x) {
    s <- tryCatch(rawToChar(jsonlite::base64_dec(substring(x, 8))), error = function(e) NA_character_)
    if (!is.na(s) && !validUTF8(s)) s <- iconv(s, "latin1", "UTF-8")
    s
  }, character(1), USE.NAMES = FALSE)
  v
}

# One ExifTool call for every path. Returns one row per path, in order, with the raw fields
# the callers turn into columns, and a problem where ExifTool returned nothing for a file.
# GPS comes from ExifTool's Composite tags, which carry the hemisphere's sign.
exiftool_meta <- function(paths, media_types = rep(NA_character_, length(paths))) {
  n <- length(paths)
  na_chr <- rep(NA_character_, n)
  out <- data.frame(
    datetime = na_chr, offset = na_chr, gps_lat = rep(NA_real_, n),
    gps_lon = rep(NA_real_, n), make = na_chr, model = na_chr,
    orientation = rep(NA_integer_, n), width = rep(NA_integer_, n),
    height = rep(NA_integer_, n), problem = na_chr, stringsAsFactors = FALSE
  )
  if (n == 0L) return(out)
  # A line break in what ExifTool is handed would split it across two lines of the
  # argument file; and exiftoolr stops the whole call for one path that is gone.
  arg <- exiftool_arg(paths)
  unsafe <- grepl("[\r\n]", arg, useBytes = TRUE)
  out$problem[unsafe] <- "the path holds a line break, so it is not passed to ExifTool"
  # exiftoolr stops the whole call for a path that is missing or is a directory.
  gone <- !unsafe & (!file.exists(paths) | dir.exists(paths))
  out$problem[gone] <- "the file is gone"
  unsafe <- unsafe | gone
  # Outside a UTF-8 locale exiftoolr cannot pass a non-ASCII path (research/encoding.md), so
  # ExifTool is handed an ASCII-named link to it in a temporary folder.
  alias <- exiftool_alias(arg, !unsafe)
  on.exit(unlink(alias$dir, recursive = TRUE), add = TRUE)
  out$problem[alias$failed] <- paste0(
    "the path is not ASCII and no ASCII link to it could be made, so it is not passed to ",
    "ExifTool; in a locale that is not UTF-8 (now ", Sys.getlocale("LC_CTYPE"), "), set one"
  )
  unsafe <- unsafe | alias$failed
  if (all(unsafe)) return(out)
  args <- alias$arg[!unsafe]
  tags <- c(
    "DateTimeOriginal", "OffsetTimeOriginal", "CreationDate", "GPSLatitude", "GPSLongitude",
    "GPSLatitudeRef", "GPSLongitudeRef", "GPSStatus", "Make", "Model", "Orientation",
    "ImageWidth", "ImageHeight"
  )
  res <- tryCatch(exiftool_run(args, tags), error = function(e) e)
  if (inherits(res, "error")) {
    out$problem[!unsafe] <- paste("ExifTool failed:", conditionMessage(res))
    return(out)
  }
  i <- rep(NA_integer_, n)
  if (is.data.frame(res) && "SourceFile" %in% names(res)) {
    i[!unsafe] <- match(
      text_native(exiftool_key(args)), text_native(exiftool_key(as.character(res$SourceFile))),
      incomparables = NA
    )
  }
  out$problem[!unsafe & is.na(i)] <- "ExifTool returned nothing for this file"

  # One column, by its full name.
  one <- function(col, as = as.character) {
    if (col %in% names(res)) suppressWarnings(as(res[[col]][i])) else as(rep(NA, n))
  }
  # A tag from the first of `groups` that holds it, then from any other group; with the
  # group each value came from.
  # A blank placeholder (spaces, or a camera's zeroed date) is no value, so it never hides
  # one from a later group.
  pick_from <- function(tag, groups = character(), only = FALSE, blank = function(v) {
    is.na(v) | !nzchar(trimws(v))
  }) {
    cols <- grep(paste0(":", tag, "$"), names(res), value = TRUE)
    first <- intersect(paste0(groups, ":", tag), cols)
    cols <- if (only) first else c(first, setdiff(cols, first))
    v <- rep(NA_character_, n)
    from <- rep(NA_character_, n)
    for (cl in cols) {
      got <- exiftool_text(res[[cl]][i])
      fill <- is.na(v) & !blank(got)
      v[fill] <- got[fill]
      from[fill] <- sub(":.*$", "", cl)
    }
    list(value = v, group = from)
  }
  pick <- function(tag, groups = character(), as = as.character, only = FALSE) {
    suppressWarnings(as(pick_from(tag, groups, only)$value))
  }
  # The time and its offset come as a pair: OffsetTimeOriginal belongs to EXIF's
  # DateTimeOriginal. Any other time (XMP's, or a video's CreationDate) carries its own
  # offset in the string or none. A video's QuickTime CreateDate is UTC by the standard but
  # local by many cameras, so it is not read.
  taken <- pick_from("DateTimeOriginal", c("ExifIFD", "XMP-exif"), blank = exif_blank)
  created <- pick_from("CreationDate", c("Keys", "ItemList", "UserData"), blank = exif_blank)
  out$datetime <- ifelse(is.na(taken$value), created$value, taken$value)
  offset <- one("ExifIFD:OffsetTimeOriginal")
  out$offset <- ifelse(!is.na(taken$group) & taken$group == "ExifIFD", offset, NA_character_)
  out$make <- pick("Make", c("IFD0", "Keys", "QuickTime"))
  out$model <- pick("Model", c("IFD0", "Keys", "QuickTime"))
  # Orientation is IFD0's alone (IFD1's belongs to the thumbnail). A HEIF or AVIF file
  # carries its own rotation in the container, which decoders apply, so its EXIF orientation
  # does not say how the decoded image must be turned, and is not given.
  o <- pick("Orientation", "IFD0", as.integer, only = TRUE)
  o[media_types %in% c("image/heic", "image/heif", "image/heic-sequence", "image/avif")] <- NA_integer_
  out$orientation <- ifelse(!is.na(o) & o >= 1L & o <= 8L, o, NA_integer_)
  out$width <- pick("ImageWidth", c("File", "IFD0", "PNG", "QuickTime", "Track1"), as.integer)
  out$height <- pick("ImageHeight", c("File", "IFD0", "PNG", "QuickTime", "Track1"), as.integer)

  # Position: EXIF's GPS block carries an unsigned value and a hemisphere; ExifTool's
  # Composite tag signs it, and exists only when the hemisphere does. Without a GPS block,
  # the Composite tag is the signed position from elsewhere (a video's GPSCoordinates), and
  # XMP carries its own signed.
  raw_lat <- one("GPS:GPSLatitude", as.numeric)
  raw_lon <- one("GPS:GPSLongitude", as.numeric)
  hemisphere <- one("GPS:GPSLatitudeRef") %in% c("N", "S") & one("GPS:GPSLongitudeRef") %in% c("E", "W")
  from_gps <- !is.na(raw_lat) | !is.na(raw_lon)
  coalesce <- function(a, b) ifelse(is.na(a), b, a)
  comp_lat <- one("Composite:GPSLatitude", as.numeric)
  comp_lon <- one("Composite:GPSLongitude", as.numeric)
  lat <- ifelse(from_gps, ifelse(hemisphere, comp_lat, raw_lat),
                coalesce(comp_lat, one("XMP-exif:GPSLatitude", as.numeric)))
  lon <- ifelse(from_gps, ifelse(hemisphere, comp_lon, raw_lon),
                coalesce(comp_lon, one("XMP-exif:GPSLongitude", as.numeric)))
  pos <- gps_finish(lat, lon, one("GPS:GPSStatus"), !from_gps | hemisphere)
  out$gps_lat <- pos$lat
  out$gps_lon <- pos$lon
  out$problem <- ifelse(is.na(out$problem), pos$problem, out$problem)
  out
}
