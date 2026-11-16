# The checks a GPS position passes before it is given, shared by both readers (flick's own
# for JPEG, and ExifTool's for the rest), so a file says the same thing whichever reads it.
# `lat` and `lon` are signed where `hemisphere` is TRUE; where it is FALSE the file gave a
# position with no N/S or E/W, so no sign can be put on it. Returns the position to give,
# and per element a problem or NA.
gps_finish <- function(lat, lon, status, hemisphere) {
  n <- length(lat)
  problem <- rep(NA_character_, n)
  any_pos <- !is.na(lat) | !is.na(lon)
  void <- any_pos & !is.na(status) & status == "V"
  no_hemi <- any_pos & !void & !hemisphere
  partial <- any_pos & !void & !no_hemi & (is.na(lat) | is.na(lon))
  range <- any_pos & !void & !no_hemi & !partial & (abs(lat) > 90 | abs(lon) > 180)
  problem[void] <- "the GPS fix is marked void, so no position is given"
  problem[no_hemi] <- "the GPS position has no hemisphere (N/S, E/W), so none is given"
  problem[partial] <- "the GPS position is incomplete, so none is given"
  problem[range] <- "the GPS position is out of range, so none is given"
  drop <- void | no_hemi | partial | range
  lat[drop] <- NA_real_
  lon[drop] <- NA_real_
  list(lat = as.numeric(lat), lon = as.numeric(lon), problem = problem)
}
