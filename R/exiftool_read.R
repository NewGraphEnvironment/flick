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

# One ExifTool call for every path. Returns one row per path, in order, with the raw fields
# the callers turn into columns, and a problem where ExifTool returned nothing for a file.
# GPS comes from ExifTool's Composite tags, which carry the hemisphere's sign.
exiftool_meta <- function(paths) {
  n <- length(paths)
  out <- data.frame(
    datetime = rep(NA_character_, n), offset = NA_character_, gps_lat = NA_real_,
    gps_lon = NA_real_, make = NA_character_, model = NA_character_,
    orientation = NA_integer_, width = NA_integer_, height = NA_integer_,
    problem = NA_character_, stringsAsFactors = FALSE
  )
  if (n == 0L) return(out)
  tags <- c(
    "DateTimeOriginal", "OffsetTimeOriginal", "Composite:GPSLatitude", "Composite:GPSLongitude",
    "Make", "Model", "Orientation", "ImageWidth", "ImageHeight"
  )
  res <- tryCatch(
    suppressMessages(exiftoolr::exif_read(paths, tags = tags, args = "-n", quiet = TRUE)),
    error = function(e) e
  )
  if (inherits(res, "error")) {
    out$problem <- paste("ExifTool failed:", conditionMessage(res))
    return(out)
  }
  i <- match(paths, res$SourceFile)
  out$problem[is.na(i)] <- "ExifTool returned nothing for this file"
  col <- function(name, as) {
    v <- if (name %in% names(res)) res[[name]][i] else rep(NA, n)
    as(v)
  }
  num <- function(v) suppressWarnings(as.numeric(v))
  int <- function(v) suppressWarnings(as.integer(v))
  out$datetime <- col("DateTimeOriginal", as.character)
  out$offset <- col("OffsetTimeOriginal", as.character)
  out$gps_lat <- col("GPSLatitude", num)
  out$gps_lon <- col("GPSLongitude", num)
  out$make <- col("Make", as.character)
  out$model <- col("Model", as.character)
  o <- col("Orientation", int)
  out$orientation <- ifelse(!is.na(o) & o >= 1L & o <= 8L, o, NA_integer_)
  out$width <- col("ImageWidth", int)
  out$height <- col("ImageHeight", int)
  bad_pos <- (!is.na(out$gps_lat) & abs(out$gps_lat) > 90) | (!is.na(out$gps_lon) & abs(out$gps_lon) > 180)
  out$gps_lat[bad_pos] <- NA_real_
  out$gps_lon[bad_pos] <- NA_real_
  out$problem[bad_pos] <- "the GPS position is out of range, so none is given"
  out
}
