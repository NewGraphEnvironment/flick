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
  args <- c("-n", "-G1", "-a", "-api", "structformat=jsonq")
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
  absolute <- grepl("^(/|[A-Za-z]:[/\\\\]|\\\\\\\\)", p)
  ifelse(absolute, p, file.path(getwd(), p))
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
  # A line break in what ExifTool is handed would split it across two lines of the
  # argument file; and exiftoolr stops the whole call for one path that is gone.
  arg <- exiftool_arg(paths)
  unsafe <- grepl("[\r\n]", arg)
  out$problem[unsafe] <- "the path holds a line break, so it is not passed to ExifTool"
  gone <- !unsafe & !file.exists(paths)
  out$problem[gone] <- "the file is gone"
  unsafe <- unsafe | gone
  if (all(unsafe)) return(out)
  args <- arg[!unsafe]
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
    i[!unsafe] <- match(exiftool_key(args), exiftool_key(as.character(res$SourceFile)), incomparables = NA)
  }
  out$problem[!unsafe & is.na(i)] <- "ExifTool returned nothing for this file"

  # One column, by its full name.
  one <- function(col, as = as.character) {
    if (col %in% names(res)) suppressWarnings(as(res[[col]][i])) else as(rep(NA, n))
  }
  # A tag from the first of `groups` that holds it, then from any other group; with the
  # group each value came from.
  pick_from <- function(tag, groups = character()) {
    cols <- grep(paste0(":", tag, "$"), names(res), value = TRUE)
    cols <- c(intersect(paste0(groups, ":", tag), cols), setdiff(cols, paste0(groups, ":", tag)))
    v <- rep(NA_character_, n)
    from <- rep(NA_character_, n)
    for (cl in cols) {
      got <- as.character(res[[cl]][i])
      fill <- is.na(v) & !is.na(got) & nzchar(got)
      v[fill] <- got[fill]
      from[fill] <- sub(":.*$", "", cl)
    }
    list(value = v, group = from)
  }
  pick <- function(tag, groups = character(), as = as.character) {
    suppressWarnings(as(pick_from(tag, groups)$value))
  }
  # The time and its offset come as a pair: OffsetTimeOriginal belongs to EXIF's
  # DateTimeOriginal. Any other time (XMP's, or a video's CreationDate) carries its own
  # offset in the string or none. A video's QuickTime CreateDate is UTC by the standard but
  # local by many cameras, so it is not read.
  taken <- pick_from("DateTimeOriginal", c("ExifIFD", "XMP-exif"))
  created <- pick_from("CreationDate", c("Keys", "ItemList", "UserData"))
  out$datetime <- ifelse(is.na(taken$value), created$value, taken$value)
  offset <- one("ExifIFD:OffsetTimeOriginal")
  out$offset <- ifelse(!is.na(taken$group) & taken$group == "ExifIFD", offset, NA_character_)
  out$make <- pick("Make", c("IFD0", "Keys", "QuickTime"))
  out$model <- pick("Model", c("IFD0", "Keys", "QuickTime"))
  o <- pick("Orientation", "IFD0", as.integer)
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
