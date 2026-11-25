# Writing metadata through ExifTool, by way of exiftoolr, for the `derive` family. ExifTool only
# ever edits a file flick staged itself in the session's temporary folder, under an ASCII name
# it chose, so no path a caller gave reaches it: exiftoolr writes paths into an argument file
# unescaped, where a line starting with `-` is an option, and outside a UTF-8 locale it rewrites
# a non-ASCII path (research/exiftool.md).

# The one ExifTool write call, alone, so a test can stand in for it. Returns NULL, or why the
# file was not written.
exiftool_write <- function(path, args) {
  if (!grepl("^/|^[A-Za-z]:[/\\\\]", path) || !all(is_ascii(path)) || grepl("[\r\n]", path)) {
    return(paste0(
      "the temporary file ExifTool would edit is not at an absolute ASCII path (",
      path_show(path), "), so it is not passed to ExifTool"
    ))
  }
  said <- character()
  res <- withCallingHandlers(
    tryCatch(
      exiftoolr::exif_call(
        args = c("-charset", "filename=utf8", "-overwrite_original", "-q", "-q", args),
        path = path, quiet = TRUE
      ),
      error = function(e) {
        said <<- c(said, conditionMessage(e))
        NULL
      }
    ),
    warning = function(w) {
      said <<- c(said, conditionMessage(w))
      invokeRestart("muffleWarning")
    },
    message = function(m) invokeRestart("muffleMessage")
  )
  status <- attr(res, "status")
  if (is.null(res) || (!is.null(status) && status != 0)) {
    return(paste0("ExifTool did not write the file", if (length(said)) paste0(": ", said[1])))
  }
  NULL
}

# The extension a staged file of this media type is given, so ExifTool, which refuses to write a
# file whose extension names another format, takes it as what it is.
media_ext <- function(type) {
  ext <- c(
    "image/jpeg" = "jpg", "image/png" = "png", "image/tiff" = "tif", "image/webp" = "webp",
    "image/heic" = "heic", "image/heif" = "heif", "image/avif" = "avif"
  )
  out <- unname(ext[type])
  out[is.na(out)] <- "img"
  out
}
