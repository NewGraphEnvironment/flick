# EXIF writes the time a photo was taken as `YYYY:MM:DD HH:MM:SS`, in the camera's local
# time, and its offset from UTC, when it writes one, apart as `+HH:MM`. These turn the two
# into crate's three columns: `time_local` (`YYYY-MM-DDTHH:MM:SS`), `time_offset`, and `time`,
# the instant in UTC, which exists only where the offset does. No zone is ever assumed.
#
# Each returns its values and, per element, a problem or NA. A field a camera left blank
# (spaces and colons, or all zeros) is missing, not a problem.

exif_blank <- function(x) is.na(x) | grepl("^[0: ]*$", x)

# A time string may carry subseconds and, from XMP or a QuickTime file, its own offset
# (`2021:06:07 08:09:10.35-07:00`, or `Z`). Both are recognised; the offset is returned as
# `offset` for the caller to use where the file has no OffsetTimeOriginal. Any other text
# after the time makes the whole string unreadable, rather than being dropped.
exif_time_local <- function(x) {
  out <- rep(NA_character_, length(x))
  problem <- rep(NA_character_, length(x))
  offset <- rep(NA_character_, length(x))
  blank <- exif_blank(x)
  pattern <- paste0(
    "^([0-9]{4}):([0-9]{2}):([0-9]{2})[ T]([0-9]{2}:[0-9]{2}:[0-9]{2})",
    "(\\.[0-9]+)?([+-][0-9]{2}:[0-9]{2}|Z)? *$"
  )
  whole <- !is.na(x) & grepl(pattern, x)
  iso <- ifelse(whole, sub(pattern, "\\1-\\2-\\3T\\4", x), NA_character_)
  own <- ifelse(whole, sub(pattern, "\\6", x), "")
  own[own == "Z"] <- "+00:00"
  parsed <- as.POSIXct(iso, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  valid <- !blank & !is.na(parsed) & format(parsed, "%Y-%m-%dT%H:%M:%S") == iso
  valid <- !is.na(valid) & valid
  out[valid] <- iso[valid]
  bad <- !blank & !valid
  problem[bad] <- paste0("the time taken is not a date (", x[bad], ")")
  offset[valid & nzchar(own)] <- own[valid & nzchar(own)]
  list(value = out, problem = problem, offset = offset)
}

exif_time_offset <- function(x) {
  out <- rep(NA_character_, length(x))
  problem <- rep(NA_character_, length(x))
  blank <- is.na(x) | grepl("^[ :]*$", x)
  ok <- !blank & grepl("^[+-][0-9]{2}:[0-9]{2}$", x)
  hh <- suppressWarnings(as.integer(substr(x, 2, 3)))
  mm <- suppressWarnings(as.integer(substr(x, 5, 6)))
  ok <- ok & !is.na(hh) & !is.na(mm) & hh <= 14L & mm < 60L
  out[ok] <- x[ok]
  bad <- !blank & !ok
  problem[bad] <- paste0("the UTC offset is not readable (", x[bad], ")")
  list(value = out, problem = problem)
}

# The instant: local time less the offset. NA wherever either is missing.
exif_time_utc <- function(time_local, time_offset) {
  local <- as.POSIXct(time_local, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  sign <- ifelse(substr(time_offset, 1, 1) == "-", -1, 1)
  secs <- sign * (as.numeric(substr(time_offset, 2, 3)) * 3600 + as.numeric(substr(time_offset, 5, 6)) * 60)
  .POSIXct(as.numeric(local) - secs, tz = "UTC")
}

# Make and model as one string, as the file names them; a model that already starts with
# its make (`Canon EOS R5` under make `Canon`) is not given the make twice.
exif_camera <- function(make, model) {
  # Held as bytes, so `paste()` below joins a UTF-8 half and an "unknown" one the same way in
  # every locale (outside UTF-8 it would write the unknown half's bytes as `<c3><a9>`).
  make <- text_native(trimws(make))
  model <- text_native(trimws(model))
  make[!is.na(make) & !nzchar(make)] <- NA_character_
  model[!is.na(model) & !nzchar(model)] <- NA_character_
  # Folded the same in every locale, so a camera's name in the rows does not depend on it.
  repeats <- !is.na(make) & !is.na(model) & startsWith(fold_case(model), fold_case(make))
  out <- paste(make, model)
  out[is.na(make)] <- model[is.na(make)]
  out[is.na(model)] <- make[is.na(model)]
  out[repeats] <- model[repeats]
  out
}
