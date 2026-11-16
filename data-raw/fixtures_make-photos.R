# Make the photo fixtures in inst/testdata/photos/, which flick's tests, examples and README
# read.
#
# The images are tiny and drawn by magick. Every metadata tag is written by ExifTool, a
# reader and writer independent of flick, so flick's reader is checked against tags it did
# not write itself. ExifTool's read-back of every fixture goes to
# data-raw/logs/fixtures_make/, which is the record of what each file holds.
#
# Needs: magick, ExifTool on the PATH, and `sips` (macOS) for the HEIC fixture.
# Run from the repository root:  Rscript data-raw/fixtures_make-photos.R

stopifnot(file.exists("DESCRIPTION"), requireNamespace("magick", quietly = TRUE))
exiftool <- Sys.which("exiftool")
sips <- Sys.which("sips")
if (!nzchar(exiftool)) stop("ExifTool is not on the PATH")
if (!nzchar(sips)) stop("sips is not on the PATH; the HEIC fixture needs it")

out <- file.path("inst", "testdata", "photos")
unlink(out, recursive = TRUE)
dir.create(out, recursive = TRUE)

# Run ExifTool on one file and stop on any failure: `system2(stdout = TRUE)` only warns on a
# non-zero exit, so read the status off the result.
exif_write <- function(file, args) {
  res <- suppressWarnings(system2(
    exiftool, shQuote(c("-overwrite_original", "-q", "-q", args, file)),
    stdout = TRUE, stderr = TRUE
  ))
  status <- attr(res, "status")
  if (!is.null(status) && status != 0) stop("ExifTool failed on ", file, ":\n", paste(res, collapse = "\n"))
  invisible(file)
}

# A small image with content, so each JPEG has a real frame and scan.
draw <- function(width, height, seed) {
  img <- magick::image_resize(magick::image_read("rose:"), sprintf("%dx%d!", width, height))
  magick::image_modulate(img, hue = 100 + seed * 20)
}

write_jpeg <- function(img, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  magick::image_write(img, file, format = "jpeg", quality = 70)
  exif_write(file, "-all=") # start from no metadata at all
}

f <- function(...) file.path(out, ...)

# 1. An original with every tag flick reads: an offset, a position in BC (north, west),
#    a camera, orientation 6 (rotate 90 clockwise to view), and EXIF pixel sizes.
#    Little-endian (Intel) byte order.
orig <- f("site_a", "IMG_0001.JPG")
write_jpeg(draw(32, 24, 1), orig)
exif_write(orig, c(
  "-ExifByteOrder#=II",
  "-DateTimeOriginal=2024:07:14 10:32:05", "-OffsetTimeOriginal=-07:00",
  "-GPSLatitude=54.3921", "-GPSLatitudeRef=N", "-GPSLongitude=126.6612", "-GPSLongitudeRef=W",
  "-Make=Apple", "-Model=iPhone 13", "-Orientation#=6",
  "-ExifImageWidth=32", "-ExifImageHeight=24"
))

# 2. A resized copy of it with the same name in another folder. Its tags are copied from the
#    original, so its EXIF pixel sizes still say 32 x 24 while the frame is 16 x 12: the
#    case a reader taking sizes from EXIF gets wrong.
copy <- f("resized", "site_a", "IMG_0001.JPG")
write_jpeg(magick::image_resize(magick::image_read(orig), "16x12!"), copy)
exif_write(copy, c("-tagsFromFile", orig, "-all:all"))

# 2b. A JPEG carrying an EXIF thumbnail (40 x 30) larger than its own frame (24 x 18). The
#     thumbnail is a JPEG inside the EXIF block with a frame marker of its own, so a reader
#     that searches the bytes for a frame marker, rather than walking the segments, reports
#     the thumbnail's size.
thumbed <- f("site_a", "IMG_0002.JPG")
write_jpeg(draw(24, 18, 8), thumbed)
thumb <- tempfile(fileext = ".jpg")
magick::image_write(draw(40, 30, 9), thumb, format = "jpeg", quality = 50)
exif_write(thumbed, c(
  "-DateTimeOriginal=2024:07:14 10:40:00", "-OffsetTimeOriginal=-07:00",
  paste0("-ThumbnailImage<=", thumb)
))

# 3. A time with no offset, a position south and east, and big-endian (Motorola) byte order.
no_offset <- f("site_b", "no_offset.jpg")
write_jpeg(draw(24, 32, 2), no_offset)
exif_write(no_offset, c(
  "-ExifByteOrder#=MM",
  "-DateTimeOriginal=2023:01:02 03:04:05",
  "-GPSLatitude=33.8568", "-GPSLatitudeRef=S", "-GPSLongitude=151.2153", "-GPSLongitudeRef=E",
  "-Make=RECONYX", "-Model=HF2 PRO COVERT"
))

# 4. No EXIF block at all.
write_jpeg(draw(20, 10, 3), f("site_b", "no_exif.jpg"))

# 5. A name holding `(`, `)` and `.`, an upper-case extension, and a time in UTC itself.
odd <- f("site_b", "site_1(2).v2.JPG")
write_jpeg(draw(16, 16, 4), odd)
exif_write(odd, c("-DateTimeOriginal=2022:12:31 23:59:59", "-OffsetTimeOriginal=+00:00"))

# 6. Not an image: text under a photo's extension.
writeLines("This is not a photo.", f("site_b", "not_an_image.jpg"))

# 7. An empty file.
invisible(file.create(f("site_b", "empty.jpg")))

# 8. A JPEG cut short inside its EXIF block.
bytes <- readBin(orig, "raw", file.size(orig))
app1 <- which(bytes[-length(bytes)] == as.raw(0xff) & bytes[-1] == as.raw(0xe1))[1]
writeBin(bytes[seq_len(app1 + 40)], f("site_b", "truncated.jpg"))

# 9. PNG bytes under a `.jpg` name: the media type comes from the bytes.
#    ExifTool refuses to write a PNG under a `.jpg` name, so strip it under its own first.
png_tmp <- tempfile(fileext = ".png")
magick::image_write(draw(12, 8, 5), png_tmp, format = "png")
exif_write(png_tmp, "-all=")
stopifnot(file.copy(png_tmp, f("site_b", "png_named.jpg")))

# 10. A PNG and a HEIC with tags, for the ExifTool backend.
png <- f("site_c", "photo.png")
dir.create(dirname(png), showWarnings = FALSE)
magick::image_write(draw(30, 20, 6), png, format = "png")
exif_write(png, c(
  "-all=", "-DateTimeOriginal=2021:06:07 08:09:10", "-OffsetTimeOriginal=+05:30",
  "-Make=Example", "-Model=PNG Writer"
))

heic <- f("site_c", "photo.heic")
heic_src <- tempfile(fileext = ".jpg")
magick::image_write(draw(64, 48, 7), heic_src, format = "jpeg")
res <- system2(sips, c("-s", "format", "heic", shQuote(heic_src), "--out", shQuote(heic)),
               stdout = TRUE, stderr = TRUE)
if (!file.exists(heic)) stop("sips did not write the HEIC fixture:\n", paste(res, collapse = "\n"))
exif_write(heic, c(
  "-DateTimeOriginal=2025:03:04 05:06:07", "-OffsetTimeOriginal=-08:00",
  "-GPSLatitude=49.2827", "-GPSLatitudeRef=N", "-GPSLongitude=123.1207", "-GPSLongitudeRef=W",
  "-Make=Apple", "-Model=iPhone 15", "-Orientation#=1"
))

# Read every fixture back with ExifTool, numerically, as the record of what each holds.
files <- sort(list.files(out, recursive = TRUE, full.names = TRUE), method = "radix")
log_dir <- file.path("data-raw", "logs", "fixtures_make")
dir.create(log_dir, recursive = TRUE, showWarnings = FALSE)
tags <- c("-FileType", "-MIMEType", "-ExifByteOrder", "-ImageWidth", "-ImageHeight",
          "-ExifImageWidth", "-ExifImageHeight", "-DateTimeOriginal", "-OffsetTimeOriginal",
          "-GPSLatitude", "-GPSLongitude", "-Make", "-Model", "-Orientation",
          "-ThumbnailLength")
readback <- suppressWarnings(system2(
  exiftool, c("-n", "-G1", "-s", tags, shQuote(files)), stdout = TRUE, stderr = TRUE
))
log_file <- file.path(log_dir, paste0(format(Sys.Date(), "%Y%m%d"), "_fixtures_make-photos_readback.txt"))
writeLines(c(
  paste("ExifTool", system2(exiftool, "-ver", stdout = TRUE)),
  paste("magick", as.character(utils::packageVersion("magick")),
        "| ImageMagick", magick::magick_config()$version),
  "",
  sprintf("%8d  %s  %s", file.size(files), unname(tools::md5sum(files)), files),
  "",
  readback
), log_file)
message("Wrote ", length(files), " fixtures (", sum(file.size(files)), " bytes) and ", log_file)
