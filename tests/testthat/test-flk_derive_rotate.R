# flk_derive_rotate() writes a turned copy of each photo. The old code found the photo by a piece
# of its name, so a second photo whose name held the same text was turned too or instead; turned
# by any angle, which grows the canvas and fills its corners; and wrote the copy beside the photo
# with a prefix (research/boundary.md). Here the photo is given by its row's path, the turn is a
# multiple of 90 degrees from the photo as it is viewed, and the copy goes where the caller says.

rotate_setup <- function(env = parent.frame()) {
  skip_if_not_installed("magick")
  photos <- photos_copy(env)
  to <- withr::local_tempdir(.local_envir = env)
  list(photos = photos, to = to, x = flk_index_read(photos))
}

# The pixels of an image as a raw array, to compare two images exactly.
pixels <- function(img) magick::image_data(img, channels = "rgb")

test_that("a quarter turn swaps the sides, and the pixels are the photo's turned", {
  s <- rotate_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG") # 24 x 18, no orientation
  y <- flk_derive_rotate(x, s$to, 90, format = "png")
  expect_identical(y$status, "copied")
  expect_identical(c(y$width, y$height), c(18L, 24L))
  want <- magick::image_rotate(magick::image_read(x$path), 90)
  expect_identical(pixels(magick::image_read(y$path)), pixels(want))
})

test_that("the turn is from the photo as it is viewed, not as it is stored", {
  s <- rotate_setup()
  # Stored 32 x 24 with orientation 6: viewed, 24 x 32. A quarter turn of that is 32 x 24, upright.
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_rotate(x, s$to, 90, format = "png")
  expect_identical(c(y$width, y$height), c(32L, 24L))
  upright <- magick::image_orient(magick::image_read(x$path))
  expect_identical(pixels(magick::image_read(y$path)), pixels(magick::image_rotate(upright, 90)))
})

test_that("a half turn keeps the sides, and -90 is 270", {
  s <- rotate_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  y <- flk_derive_rotate(x, s$to, 180)
  expect_identical(c(y$width, y$height), c(24L, 18L))
  a <- flk_derive_rotate(x, file.path(s$to), -90, format = "png", overwrite = TRUE)
  b <- flk_derive_rotate(x, withr::local_tempdir(), 270, format = "png")
  expect_identical(a$checksum, b$checksum)
})

test_that("a turned copy carries its original's checksum and metadata, and keeps its name", {
  s <- rotate_setup()
  x <- row_of(s$x, "/photos/site_a/IMG_0001.JPG")
  y <- flk_derive_rotate(x, s$to, 180)
  expect_identical(y$derived_from, x$checksum)
  expect_identical(basename(y$path), "IMG_0001.JPG")
  expect_identical(y$time_local, x$time_local)
  expect_equal(c(y$gps_lat, y$gps_lon), c(x$gps_lat, x$gps_lon))
  expect_identical(y$orientation, 1L)
})

test_that("the photo is the row's path, never a piece of a name", {
  s <- rotate_setup()
  # Two photos whose names share text: only the one given is turned.
  x <- row_of(s$x, "site_b/no_offset.jpg")
  y <- flk_derive_rotate(x, s$to, 90)
  expect_identical(nrow(y), 1L)
  expect_identical(y$from, x$path)
  expect_identical(list.files(s$to), "no_offset.jpg")
})

test_that("an angle that is not a multiple of 90 is refused, as is no folder", {
  s <- rotate_setup()
  x <- row_of(s$x, "site_a/IMG_0002.JPG")
  for (bad in list(45, NA, c(90, 180), "90", Inf, 90.5)) {
    expect_error(flk_derive_rotate(x, s$to, bad), class = "flick_error_angle")
  }
  expect_error(flk_derive_rotate(x, angle = 90), class = "flick_error_to")
  expect_identical(list.files(s$to), character())
})

test_that("one unreadable photo among good ones is a row, and the good ones are turned", {
  s <- rotate_setup()
  x <- rbind(row_of(s$x, "site_b/truncated.jpg"), row_of(s$x, "site_a/IMG_0002.JPG"))
  y <- flk_derive_rotate(x, s$to, 90)
  expect_identical(y$status, c("unreadable", "copied"))
})
