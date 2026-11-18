# flick's rows are crate's photo tables (`photo_files`, `photo_links`, registered in crate
# 0.17.0). The source family is held here alone, so a rename in crate is a one-line change.
flk_crate_source <- "nge"

# One typed, zero-row frame for each table, so every column has its type even when no file
# gives it a value, and an empty result has the same columns as a full one. `crt_schema_conform()`
# checks that required columns are present and types the declared ones; it neither adds a
# missing optional column nor strips a class such as `fs_path`, so both are settled here.
flk_proto_files <- function(n = 0L) {
  tibble::tibble(
    path = character(n),
    checksum = rep(NA_character_, n),
    size = rep(NA_real_, n),
    time = .POSIXct(rep(NA_real_, n), tz = "UTC"),
    time_local = rep(NA_character_, n),
    time_offset = rep(NA_character_, n),
    gps_lon = rep(NA_real_, n),
    gps_lat = rep(NA_real_, n),
    width = rep(NA_integer_, n),
    height = rep(NA_integer_, n),
    media_type = rep(NA_character_, n),
    camera = rep(NA_character_, n),
    derived_from = rep(NA_character_, n),
    symlink = rep(NA_character_, n),
    orientation = rep(NA_integer_, n),
    problem = rep(NA_character_, n)
  )
}

flk_proto_links <- function(n = 0L) {
  tibble::tibble(
    checksum = character(n),
    project = character(n),
    form = rep(NA_character_, n),
    source_version = rep(NA_character_, n),
    record_id = rep(NA_integer_, n),
    site = rep(NA_character_, n),
    view = rep(NA_character_, n)
  )
}

flk_conform <- function(x, table) {
  crate::crt_schema_conform(x, flk_crate_source, table)
}
