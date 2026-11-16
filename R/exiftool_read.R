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
# than one group holds, so the reader chooses, not ExifTool's priority.
exiftool_run <- function(paths, tags) {
  suppressMessages(exiftoolr::exif_read(paths, tags = tags, args = c("-n", "-G1", "-a"), quiet = TRUE))
}

# The path flick hands ExifTool. exiftoolr passes paths one per line in an argument file,
# where ExifTool reads a line starting with `-` as an option (`-Comment=x` writes to the
# other files) and one starting with `#` as a comment. An absolute path starts with neither.
# It keeps the file's own name: `normalizePath()` is applied to the directory only.
exiftool_arg <- function(paths) {
  file.path(normalizePath(dirname(paths), mustWork = FALSE), basename(paths))
}

# A path as ExifTool reports it back in `SourceFile`, for matching: `/` as the separator.
exiftool_key <- function(paths) gsub("\\\\", "/", path.expand(paths))

# One ExifTool call for every path. Returns one row per path, in order, with the raw fields
# the callers turn into columns, and a problem where ExifTool returned nothing for a file.
# GPS comes from ExifTool's Composite tags, which carry the hemisphere's sign.
exiftool_meta <- function(paths) {
  n <- length(paths)
  na_chr <- rep(NA_character_, n)
  out <- data.frame(
    datetime = na_chr, offset = na_chr, gps_lat = rep(NA_real_, n),
    gps_lon = rep(NA_real_, n), make = na_chr, model = na_chr,
    orientation = rep(NA_integer_, n), width = rep(NA_integer_, n),
    height = rep(NA_integer_, n), problem = na_chr, stringsAsFactors = FALSE
  )
  if (n == 0L) return(out)
  # A line break in a path would split it across two lines of the argument file.
  unsafe <- grepl("[\r\n]", paths)
  out$problem[unsafe] <- "the path holds a line break, so it is not passed to ExifTool"
  if (all(unsafe)) return(out)
  args <- exiftool_arg(paths[!unsafe])
  tags <- c(
    "DateTimeOriginal", "OffsetTimeOriginal", "GPSLatitude", "GPSLongitude", "GPSLatitudeRef",
    "GPSLongitudeRef", "GPSStatus", "Make", "Model", "Orientation", "ImageWidth", "ImageHeight"
  )
  res <- tryCatch(exiftool_run(args, tags), error = function(e) e)
  if (inherits(res, "error")) {
    out$problem[!unsafe] <- paste("ExifTool failed:", conditionMessage(res))
    return(out)
  }
  i <- rep(NA_integer_, n)
  if (is.data.frame(res) && "SourceFile" %in% names(res)) {
    i[!unsafe] <- match(exiftool_key(args), exiftool_key(as.character(res$SourceFile)), incomparables = NA)
  }
  out$problem[!unsafe & is.na(i)] <- "ExifTool returned nothing for this file"

  # A tag from the first of `groups` that holds it, then from any other group.
  pick <- function(tag, groups = character(), as = as.character) {
    cols <- grep(paste0(":", tag, "$"), names(res), value = TRUE)
    cols <- c(intersect(paste0(groups, ":", tag), cols), setdiff(cols, paste0(groups, ":", tag)))
    v <- rep(NA, n)
    for (cl in cols) {
      got <- res[[cl]][i]
      fill <- is.na(v) & !is.na(got)
      v[fill] <- got[fill]
    }
    suppressWarnings(as(v))
  }
  out$datetime <- pick("DateTimeOriginal", c("ExifIFD", "XMP-exif"))
  out$offset <- pick("OffsetTimeOriginal", "ExifIFD")
  out$make <- pick("Make", "IFD0")
  out$model <- pick("Model", "IFD0")
  o <- pick("Orientation", "IFD0", as.integer)
  out$orientation <- ifelse(!is.na(o) & o >= 1L & o <= 8L, o, NA_integer_)
  out$width <- pick("ImageWidth", "File", as.integer)
  out$height <- pick("ImageHeight", "File", as.integer)

  # Position: EXIF's GPS block carries an unsigned value and a hemisphere; ExifTool's
  # Composite tag signs it, and exists only when the hemisphere does. XMP carries it signed.
  one <- function(col, as = as.character) {
    if (col %in% names(res)) suppressWarnings(as(res[[col]][i])) else as(rep(NA, n))
  }
  raw_lat <- one("GPS:GPSLatitude", as.numeric)
  raw_lon <- one("GPS:GPSLongitude", as.numeric)
  hemisphere <- one("GPS:GPSLatitudeRef") %in% c("N", "S") & one("GPS:GPSLongitudeRef") %in% c("E", "W")
  from_gps <- !is.na(raw_lat) | !is.na(raw_lon)
  lat <- ifelse(from_gps, ifelse(hemisphere, one("Composite:GPSLatitude", as.numeric), raw_lat),
                one("XMP-exif:GPSLatitude", as.numeric))
  lon <- ifelse(from_gps, ifelse(hemisphere, one("Composite:GPSLongitude", as.numeric), raw_lon),
                one("XMP-exif:GPSLongitude", as.numeric))
  pos <- gps_finish(lat, lon, one("GPS:GPSStatus"), !from_gps | hemisphere)
  out$gps_lat <- pos$lat
  out$gps_lon <- pos$lon
  out$problem <- ifelse(is.na(out$problem), pos$problem, out$problem)
  out
}
