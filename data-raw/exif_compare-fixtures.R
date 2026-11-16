# Run the exif package, the survey's provisional JPEG reader, on the JPEG fixtures and record
# what it reads against what ExifTool wrote (data-raw/logs/fixtures_make/). The question:
# does exif read the fixtures correctly? research/dependencies.md said flick would read the
# tags itself if it did not.
#
# Needs: exif (not a dependency of flick). Run from the repository root:
#   Rscript data-raw/exif_compare-fixtures.R

stopifnot(file.exists("DESCRIPTION"), requireNamespace("exif", quietly = TRUE))
photos <- file.path("inst", "testdata", "photos")
jpegs <- c(
  "site_a/IMG_0001.JPG", "resized/site_a/IMG_0001.JPG", "site_a/IMG_0002.JPG",
  "site_b/no_offset.jpg", "site_b/no_exif.jpg", "site_b/site_1(2).v2.JPG",
  "site_b/truncated.jpg", "site_b/not_an_image.jpg"
)

# What ExifTool wrote and read back, for the fields exif returns.
truth <- data.frame(
  file = jpegs,
  frame_w = c(32, 16, 24, 24, 20, 16, NA, NA),
  frame_h = c(24, 12, 18, 32, 10, 16, NA, NA),
  time = c("2024:07:14 10:32:05", "2024:07:14 10:32:05", "2024:07:14 10:40:00",
           "2023:01:02 03:04:05", NA, "2022:12:31 23:59:59", NA, NA),
  offset = c("-07:00", "-07:00", "-07:00", NA, NA, "+00:00", NA, NA),
  lat = c(54.3921, 54.3921, NA, -33.8568, NA, NA, NA, NA),
  lon = c(-126.6612, -126.6612, NA, 151.2153, NA, NA, NA, NA),
  stringsAsFactors = FALSE
)

# One file at a time: exif stops the whole vector at the first file it cannot parse.
one <- function(f) {
  # The error names the file by its absolute path; keep the log to the fixture's own path.
  r <- tryCatch(
    exif::read_exif(file.path(photos, f)),
    error = function(e) sub(": .*$", "", conditionMessage(e))
  )
  if (is.character(r)) return(data.frame(file = f, error = r, stringsAsFactors = FALSE))
  data.frame(
    file = f, error = NA_character_, width = r$image_width, height = r$image_height,
    time = r$origin_timestamp, lat = r$latitude, lon = r$longitude,
    offset_column = "offset" %in% tolower(names(r)) || any(grepl("offset", names(r))),
    stringsAsFactors = FALSE
  )
}
got <- do.call(rbind, lapply(jpegs, function(f) {
  x <- one(f)
  for (col in c("width", "height", "time", "lat", "lon", "offset_column")) if (!col %in% names(x)) x[[col]] <- NA
  x
}))

# And the whole vector at once, as a caller would.
whole <- tryCatch(
  {
    exif::read_exif(file.path(photos, jpegs))
    "read every file"
  },
  error = function(e) paste("stopped at", sub(".*/photos/", "", conditionMessage(e)))
)

cmp <- merge(truth, got, by = "file", suffixes = c("_true", "_exif"), sort = FALSE)
cmp <- cmp[match(jpegs, cmp$file), ]
same_time <- ifelse(
  is.na(cmp$time_true) & (is.na(cmp$time_exif) | !nzchar(cmp$time_exif)), "both none",
  ifelse(!is.na(cmp$time_exif) & cmp$time_true == cmp$time_exif, "same",
         paste0(cmp$time_true, " / exif ", cmp$time_exif))
)
same_time[is.na(same_time)] <- paste0(cmp$time_true[is.na(same_time)], " / exif none")
lines <- c(
  paste("exif", as.character(utils::packageVersion("exif")), "| R", getRversion()),
  paste("Whole vector of", length(jpegs), "files:", whole),
  "",
  sprintf(
    "%-30s %-32s frame %sx%s exif %sx%s | time %s | offset %s exif-has-column %s | lat %s exif %s | lon %s exif %s",
    cmp$file, ifelse(is.na(cmp$error), "", cmp$error),
    cmp$frame_w, cmp$frame_h, cmp$width, cmp$height, same_time,
    cmp$offset, cmp$offset_column, cmp$lat_true, cmp$lat_exif, cmp$lon_true, cmp$lon_exif
  )
)
log_dir <- file.path("data-raw", "logs", "exif_compare")
dir.create(log_dir, recursive = TRUE, showWarnings = FALSE)
log_file <- file.path(log_dir, paste0(format(Sys.Date(), "%Y%m%d"), "_exif_compare-fixtures.txt"))
writeLines(lines, log_file)
writeLines(lines)
