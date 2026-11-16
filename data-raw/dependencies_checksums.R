# Do the ways of taking a file's SHA-256 give the same string? (#3)
#
#   Rscript data-raw/dependencies_checksums.R
#
# Offline. Unlike the measuring script it needs the packages it compares to be installed. One
# that is not is named and left out, and the script then ends with an error after writing what
# it could compare: "agree" is said only of all of them. It hashes the package's logo and 50 MB
# of bytes drawn with a fixed seed, and writes what it found to
# data-raw/logs/dependencies_measure/.
# research/dependencies.md, "Checksums", quotes this log.

ways <- list(
  "tools::sha256sum (base R, from 4.5.0)" = list(
    there = function() exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE),
    hash = function(path) unname(tools::sha256sum(path)), version = function() as.character(getRversion())
  ),
  "digest::digest" = list(
    there = function() requireNamespace("digest", quietly = TRUE),
    hash = function(path) digest::digest(path, algo = "sha256", file = TRUE),
    version = function() as.character(utils::packageVersion("digest"))
  ),
  "openssl::sha256" = list(
    there = function() requireNamespace("openssl", quietly = TRUE),
    hash = function(path) {
      con <- file(path, "rb")
      on.exit(close(con))
      as.character(openssl::sha256(con))
    },
    version = function() as.character(utils::packageVersion("openssl"))
  ),
  "secretbase::sha256" = list(
    there = function() requireNamespace("secretbase", quietly = TRUE),
    hash = function(path) secretbase::sha256(file = path),
    version = function() as.character(utils::packageVersion("secretbase"))
  ),
  "cli::hash_file_sha256" = list(
    there = function() requireNamespace("cli", quietly = TRUE),
    hash = function(path) cli::hash_file_sha256(path),
    version = function() as.character(utils::packageVersion("cli"))
  )
)

set.seed(20261116)
big <- tempfile(fileext = ".bin")
writeBin(as.raw(sample(0:255, 5e7, replace = TRUE)), big)
files <- c("man/figures/logo.png" = "man/figures/logo.png", "50 MB of seeded bytes" = big)
stopifnot(file.exists(files))

dir_log <- "data-raw/logs/dependencies_measure"
path_log <- file.path(dir_log, format(Sys.Date(), "%Y%m%d_dependencies_checksums_sha256.txt"))
unlink(path_log)
say <- function(...) {
  line <- paste0(...)
  cat(line, "\n", sep = "")
  cat(line, "\n", sep = "", file = path_log, append = TRUE)
}

here <- vapply(ways, function(way) isTRUE(way$there()), logical(1))
say("dependencies_checksums: ", sum(here), " of ", length(ways), " ways available, as of ", Sys.Date())
for (name in names(ways)) {
  say("  ", name, ": ", if (here[[name]]) paste("version", ways[[name]]$version()) else "not installed, left out")
}
if (sum(here) < 2) stop("fewer than two ways to compare")
bad <- character(0)
for (label in names(files)) {
  got <- vapply(ways[here], function(way) way$hash(files[[label]]), character(1))
  same <- length(unique(got)) == 1
  hex <- all(grepl("^[0-9a-f]{64}$", got))
  say(label, ": ", if (same) paste("all", length(got), "agree") else "THEY DIFFER",
      "; 64 lower-case hex characters: ", hex)
  say("  ", got[[1]])
  if (!same || !hex) bad <- c(bad, label)
}
unlink(big)
if (length(bad)) stop("the ways disagree, or one is not 64 lower-case hex, on: ", paste(bad, collapse = "; "))
if (!all(here)) {
  stop("compared ", sum(here), " of ", length(ways), " ways; left out: ", paste(names(ways)[!here], collapse = ", "))
}
say("checksums agree: all ", length(ways), " ways, on ", length(files), " files")
