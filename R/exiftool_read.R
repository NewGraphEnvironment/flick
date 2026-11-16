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

# The ExifTool call, alone, so a test can stand in for it.
exiftool_run <- function(paths, tags) {
  suppressMessages(exiftoolr::exif_read(paths, tags = tags, args = "-n", quiet = TRUE))
}

# A path as ExifTool reports it back in `SourceFile`: exiftoolr expands `~`, and ExifTool
# writes `/` as the separator. Used on both sides of the match, never in the output.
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
  tags <- c(
    "DateTimeOriginal", "OffsetTimeOriginal", "Composite:GPSLatitude", "Composite:GPSLongitude",
    "Make", "Model", "Orientation", "ImageWidth", "ImageHeight"
  )
  res <- tryCatch(exiftool_run(paths, tags), error = function(e) e)
  if (inherits(res, "error")) {
    out$problem <- paste("ExifTool failed:", conditionMessage(res))
    return(out)
  }
  i <- match(exiftool_key(paths), exiftool_key(as.character(res$SourceFile)), incomparables = NA)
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
