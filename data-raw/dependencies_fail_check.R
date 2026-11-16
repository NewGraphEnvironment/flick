# Make each read in data-raw/dependencies_measure.R fail for real, and hold the checks' model of
# a failed read to what the script then wrote (#3).
# Adapted on 2026-11-16 from the survey scripts of a sibling package of ours, which ran the
# first survey of this kind. The main differences from that copy are in research/dependencies.md.
#
#   Rscript data-raw/dependencies_fail_check.R
#
# Needs the network: it runs the measuring script thirteen times on three candidates, into
# temporary directories. Nothing under research/ is touched.
#
# For each read it compares, column by column, the row the script wrote with the row
# `read_failures` in dependencies_rule.R predicts from an untouched run (a read with no entry
# there is predicted to change none of the rule's inputs), prints what the rule and the tables
# make of it, and stops on any difference. dependencies_rule_check.R feeds the same model to the
# rule offline, so the two together say: a read that fails is never taken for a pass.

source("data-raw/dependencies_rule.R")

# On CRAN with a recent release and a repo; on CRAN with an old release and a repo; our own.
pkgs <- c("digest", "exifr", "crate")
# The name each read goes by in the measuring script's try_read() calls.
reads <- c(
  repo = "^repo ", DESCRIPTION = "^DESCRIPTION of ", commits = "^commits of ", tree = "^tree of ",
  releases = "^releases of ", tags = "^tags of ", issues = "^issues of ", coverage = "^coverage of ",
  "r-universe" = "^r-universe for ", downloads = "^downloads of "
)
stopifnot(all(names(read_failures) %in% names(reads)))
# Reads that write a line in the log and no column.
log_only <- c("the GitHub rate limit", "repos of")
# Every try_read() in the measuring script is one or the other: the list above is checked
# against the script's own text, so a read added there cannot go unforced here.
script <- paste(readLines("data-raw/dependencies_measure.R"), collapse = "\n")
sites <- regmatches(script, gregexpr('try_read\\((paste\\()?"[^"]+"', script))[[1]]
sites <- sub('^try_read\\((paste\\()?"', "", sub('"$', "", sites))
# Every call was parsed: a try_read() whose name is not a plain string would be missed above.
stopifnot(length(sites) > 0, length(sites) == lengths(regmatches(script, gregexpr("try_read\\(", script))))
known <- vapply(sites, function(site) {
  site %in% log_only || any(vapply(reads, grepl, logical(1), x = paste0(site, " x")))
}, logical(1))
if (!all(known)) {
  stop("the measuring script has a read this check does not force: ", paste(sites[!known], collapse = ", "))
}
unused <- names(reads)[!vapply(reads, function(pat) any(grepl(pat, paste0(sites, " x"))), logical(1))]
if (length(unused)) {
  stop("this check forces a read the measuring script does not make: ", paste(unused, collapse = ", "))
}
# What the tables must print for a read that failed, cell by cell: the column (1 is the package),
# the text, and the rows the read fills that cell in. Six reads print the same words, so asking
# only whether the words appear somewhere would let one read's cell vouch for another's.
# A cell can hold two reads' results, joined by "; " (test files and coverage; packages installed
# and what else is needed). `part` names which one: that part must read exactly `text`, and the
# cell's other parts must read as they did untouched. With no `part` the whole cell is `text`.
# `starts` asks only that the part begin with `text`: what else a package needs is listed after
# "compiled: not read" in the same part, for a candidate that needs something.
# Releases and tags have no cell.
shown <- function(col, text, where = "all", part = NA, starts = FALSE) {
  list(col = col, text = text, where = where, part = part, starts = starts)
}
shows <- list(
  repo = list(
    shown(5, "no repo read"), shown(6, "no repo read"), shown(7, "no repo read"),
    # Off CRAN the repo is the only source, so its licence, its dependencies and r-universe go too.
    shown(3, "not read", "off CRAN"), shown(4, "not read", "off CRAN"), shown(8, "not read", "off CRAN")
  ),
  DESCRIPTION = list(shown(4, "not read", "off CRAN"), shown(8, "not read", "off CRAN")),
  commits = list(shown(5, "not read")),
  tree = list(
    shown(6, "not read", part = 1), shown(8, "compiled: not read", "off CRAN", part = 2, starts = TRUE)
  ),
  issues = list(shown(7, "not read")),
  coverage = list(shown(6, "not read", part = 2)),
  "r-universe" = list(shown(3, "not read", "off CRAN")),
  downloads = list(shown(3, "not read", "on CRAN"))
)
# How many of the candidates each read is made for: all of them, but download counts are asked
# of CRAN alone.
asked_of <- function(name, on_cran) if (name == "downloads") sum(on_cran) else length(on_cran)
parts_of <- function(cell) strsplit(cell, "; ", fixed = TRUE)[[1]]
holds <- function(want, now, was) {
  if (is.na(want$part)) {
    return(identical(now, want$text) && !identical(was, want$text))
  }
  now <- parts_of(now)
  was <- parts_of(was)
  reads <- function(x) if (want$starts) startsWith(x, want$text) else identical(x, want$text)
  length(now) == length(was) && length(now) >= want$part && reads(now[want$part]) &&
    !reads(was[want$part]) && identical(now[-want$part], was[-want$part])
}
cell_of <- function(lines, pkg, col) {
  parts <- lapply(strsplit(lines, "|", fixed = TRUE), trimws)
  hit <- which(vapply(parts, function(x) identical(x[2], pkg), logical(1)))
  if (length(hit) != 1) stop("the tables script printed ", length(hit), " rows for ", pkg)
  parts[[hit]][col + 1]
}

measure <- function(fail, pkgs) {
  dir <- tempfile("dependencies_fail_")
  env <- c(DEPENDENCIES_ONLY = paste(pkgs, collapse = ","), DEPENDENCIES_OUT = dir, DEPENDENCIES_FAIL = fail)
  status <- system2("Rscript", "data-raw/dependencies_measure.R",
                    env = paste0(names(env), "=", shQuote(env)), stdout = FALSE, stderr = FALSE)
  if (status != 0) stop("the measuring script stopped with status ", status, " when '", fail, "' failed")
  log <- readLines(list.files(file.path(dir, "data-raw/logs/dependencies_measure"), full.names = TRUE))
  tab <- utils::read.csv(file.path(dir, "research/dependencies.csv"), na.strings = "", stringsAsFactors = FALSE)
  stopifnot(setequal(tab$package, pkgs))
  list(tab = tab[match(pkgs, tab$package), ], forced = sum(grepl("made to fail", log)), dir = dir)
}
text <- function(x) if (is.null(x) || length(x) == 0 || is.na(x)) "" else as.character(x)
cells <- function(dir) {
  out <- suppressWarnings(system2(
    "python3", c("data-raw/dependencies_tables.py", "--rows"),
    env = paste0("DEPENDENCIES_CSV=", shQuote(file.path(dir, "research/dependencies.csv"))), stdout = TRUE
  ))
  # With stdout = TRUE a failure is an attribute and a warning, not an error.
  if (!is.null(attr(out, "status"))) stop("the tables script stopped with status ", attr(out, "status"))
  out <- out[startsWith(out, "|")]
  if (length(out) == 0) stop("the tables script printed no rows")
  out
}

base <- measure("", pkgs)
stopifnot(base$forced == 0)
as_of <- as.Date(base$tab$measured_on[1])
cat("untouched run of", paste(pkgs, collapse = ", "), "\n")
base_cells <- cells(base$dir)
cat(paste0("  ", base_cells), sep = "\n")
stopifnot(length(base_cells) == length(pkgs), !any(grepl("not read|no repo read", base_cells)))

wrong <- character(0)
for (name in names(reads)) {
  got <- measure(reads[[name]], pkgs)
  cat("\n", name, ": made to fail ", got$forced, " time(s)\n", sep = "")
  if (got$forced == 0) wrong <- c(wrong, paste(name, "never failed: the pattern matches no read"))
  asked <- asked_of(name, as.logical(base$tab$on_cran))
  if (got$forced != asked) {
    wrong <- c(wrong, sprintf("%s: made to fail %d time(s), where %d candidate(s) are asked", name, got$forced, asked))
  }
  model <- if (is.null(read_failures[[name]])) identity else read_failures[[name]]
  for (i in seq_along(pkgs)) {
    predicted <- model(as.list(base$tab[i, , drop = FALSE]))
    differ <- rule_inputs[vapply(rule_inputs, function(col) {
      text(predicted[[col]]) != text(got$tab[[col]][i])
    }, logical(1))]
    res <- rule_apply(predicted, as_of)
    same_rule <- res$out == text(got$tab$rule_out[i]) && res$untested == text(got$tab$rule_untested[i])
    if (length(differ) || !same_rule) {
      wrong <- c(wrong, sprintf("%s, %s: %s", name, pkgs[i],
                                if (length(differ)) paste("inputs differ:", paste(differ, collapse = ", "))
                                else "the rule's answer differs"))
    }
    cat(sprintf("  %-9s ruled out by: %s | untested: %s\n", pkgs[i],
                if (nzchar(res$out)) res$out else "nothing",
                if (nzchar(res$untested)) res$untested else "nothing"))
  }
  got_cells <- cells(got$dir)
  cat(paste0("  ", got_cells), sep = "\n")
  if (name %in% names(shows)) {
    on_cran <- as.logical(base$tab$on_cran)
    listed <- stats::setNames(lapply(pkgs, function(pkg) integer(0)), pkgs)
    for (want in shows[[name]]) {
      touched <- pkgs[switch(want$where, all = rep(TRUE, length(pkgs)), "on CRAN" = on_cran, "off CRAN" = !on_cran)]
      if (length(touched) == 0) wrong <- c(wrong, paste0(name, ": no candidate is ", want$where, " to show it"))
      for (pkg in touched) {
        now <- cell_of(got_cells, pkg, want$col)
        was <- cell_of(base_cells, pkg, want$col)
        if (!holds(want, now, was)) {
          wrong <- c(wrong, sprintf("%s, %s: column %d reads '%s', where %s should be '%s' and nothing else changed",
                                    name, pkg, want$col, now,
                                    if (is.na(want$part)) "it" else paste("part", want$part), want$text))
        }
        listed[[pkg]] <- c(listed[[pkg]], want$col)
      }
    }
    # And the other way: a measured cell this read is not listed for must read as it did in the
    # untouched run, so a cell a failed read changes cannot go unnamed above. (A commit or an
    # issue landing in a candidate's repo during the run shows up here too: run it again.)
    for (pkg in pkgs) {
      for (col in setdiff(2:8, listed[[pkg]])) {
        now <- cell_of(got_cells, pkg, col)
        if (!identical(now, cell_of(base_cells, pkg, col))) {
          wrong <- c(wrong, sprintf("%s, %s: column %d changed to '%s' and is not listed for this read",
                                    name, pkg, col, now))
        }
      }
    }
  } else if (!setequal(got_cells, base_cells)) {
    wrong <- c(wrong, paste0(name, ": has no cell in the tables, yet the rows changed"))
  }
}

# ---- one repo's commits unread, and what it does to the owner's other repos ------------------
# A sweep is found by comparing an owner's repos. With one repo's commits unread, housekeeping
# that landed in the owner's other repos too may no longer look like a sweep, and would then be
# counted as people's work: so none of them may come out as tested and maintained.
peers <- c("fs", "rlang", "cli")
unread <- "fs"
before <- measure("", peers)$tab
after <- measure("^commits of r-lib/fs$", peers)
cat("\ncommits of ", unread, " unread, among ", paste(peers, collapse = ", "), ":\n", sep = "")
for (p in setdiff(peers, unread)) {
  i <- match(p, after$tab$package)
  was <- before[match(p, before$package), ]
  marks <- paste(text(after$tab$rule_out[i]), text(after$tab$rule_untested[i]))
  cat(sprintf("  %-11s commits by people %s -> %s | owner's repos all read: %s -> %s | %s\n", p,
              text(was$commits_people), text(after$tab$commits_people[i]),
              text(was$owner_commits_read), text(after$tab$owner_commits_read[i]), trimws(marks)))
  if (!isTRUE(as.logical(was$owner_commits_read)) || !isFALSE(as.logical(after$tab$owner_commits_read[i]))) {
    wrong <- c(wrong, paste0(p, ": owner_commits_read did not go from TRUE to FALSE"))
  }
  if (grepl("unmaintained", paste(text(was$rule_out), text(was$rule_untested))) && !grepl("unmaintained", marks)) {
    wrong <- c(wrong, paste0(p, ": was unmaintained, and reads as maintained with a peer's commits unread"))
  }
}
if (after$forced != 1) wrong <- c(wrong, "the commits read of one repo was not the one read made to fail")

if (length(wrong)) stop("the model of a failed read is not what the script writes: ", paste(wrong, collapse = "; "))
cat("\nfail check passed: ", length(sites), " reads in the measuring script; each of the ", length(reads),
    " that fill a column failed for real on every candidate it is made for (downloads on ",
    sum(as.logical(base$tab$on_cran)), " of ", length(pkgs), ", the rest on all ", length(pkgs),
    "), each row as modelled\n", sep = "")
