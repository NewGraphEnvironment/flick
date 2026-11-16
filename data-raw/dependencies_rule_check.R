# Check the rule against research/dependencies.csv, offline, in a second or two (#3).
# Adapted on 2026-11-16 from the survey scripts of a sibling package of ours, which ran the
# first survey of this kind. The main differences from that copy are in research/dependencies.md.
#
#   Rscript data-raw/dependencies_rule_check.R
#
# 1. Recompute the rule from the CSV as written and compare it with the columns the measuring
#    script stored: the rule reads the same from the file as from memory, and the file is not
#    older than the rule.
# 2. Take every candidate the rule passes clean, write into its row what a read would have left
#    had it failed (or what a missing value looks like), and require the clause named for it. A
#    failed read must leave its own clause untested, or fire it; it must never leave the row
#    clean, except where the value feeds no clause, which is stated and checked too.
# 3. Known answers on three kinds of row (on CRAN with a repo, on CRAN with none, our own off
#    CRAN), run through the function that writes the CSV's columns: one for every word and
#    package the rule matches on, and the thresholds and the requirement grammar at their edges.
# 4. List what the "optional" filter left out, for a person to read.
# It stops with an error on any mismatch. What a failed read leaves is modelled in
# dependencies_rule.R (`read_failures`); dependencies_fail_check.R holds that model to what the
# measuring script really writes.

source("data-raw/dependencies_rule.R")

tab <- utils::read.csv("research/dependencies.csv", na.strings = "", stringsAsFactors = FALSE)
as_of <- as.Date(unique(stats::na.omit(tab$measured_on)))
stopifnot(length(as_of) == 1, all(rule_inputs %in% names(tab)))
judged <- tab[!startsWith(tab$package, "own:"), ]
text <- function(x) ifelse(is.na(x), "", x)

# ---- 1. the stored columns are what the rule gives from the file ---------------------------
again <- rule_columns(tab, as_of)
for (col in c("rule_out", "rule_untested", "needs_named")) {
  same <- text(again[[col]]) == text(tab[[col]])
  if (!all(same)) {
    stop(col, " differs from the stored column for: ", paste(tab$package[!same], collapse = ", "),
         ". Run data-raw/dependencies_measure.R again: the CSV is older than the rule.")
  }
}
cat("recomputed", nrow(judged), "rows from the CSV: rule_out, rule_untested and needs_named all match\n")

# ---- 2. what each failed read, or missing value, must leave ------------------------------------
changes <- c(read_failures, list(
  "no CRAN check results" = function(row) {
    row$cran_checks <- NA
    row$cran_flavors <- 0L
    row
  },
  "a check error, deadlines unread" = function(row) {
    row$cran_checks <- "OK 11, ERROR 2"
    row$cran_deadline_read <- FALSE
    row
  },
  "no visibility" = function(row) set_na(row, "visibility"),
  "no licence" = function(row) set_na(row, c("licence", "repo_licence")),
  "no archived or fork flags" = function(row) set_na(row, c("archived", "fork", "mirror")),
  "an import nobody could follow" = function(row) {
    row$deps_unresolved <- "somepkg"
    row
  }
))
# Which clean rows each change must mark, and with which clause: every label listed must appear,
# so one clause marking the row cannot hide another that passed. Any other row must stay clean.
recent_cran <- function(row) row$on_cran && as.Date(row$cran_published) >= as_of - 730
must_mark <- list(
  repo = function(row) if (row$gh_found) "the repo could not be read",
  DESCRIPTION = function(row) {
    c(
      # CRAN supplies the licence and the dependencies of a package it carries...
      if (row$gh_found && !row$on_cran) c("licence", "separate installs"),
      # ...but only the repo's own version says whether it is where CRAN's releases come from.
      if (row$gh_found && row$on_cran && !recent_cran(row)) "unmaintained"
    )
  },
  # A CRAN release in the last 24 months settles "unmaintained" without the commits.
  commits = function(row) if (row$gh_found && !recent_cran(row)) "unmaintained",
  "no CRAN check results" = function(row) if (row$on_cran) "CRAN checks",
  "a check error, deadlines unread" = function(row) if (row$on_cran) "CRAN deadline",
  # CRAN is a public source whatever the repo is.
  "no visibility" = function(row) if (row$gh_found && !row$on_cran) "whether the repo is public",
  "no licence" = function(row) "no licence stated",
  "no archived or fork flags" = function(row) if (row$gh_found) "archived, fork or mirror",
  "an import nobody could follow" = function(row) "what somepkg would bring"
)
stopifnot(identical(names(changes), names(must_mark)))

marks <- function(res) unlist(strsplit(c(res$out, res$untested), "; ", fixed = TRUE))
is_clean <- function(res) length(marks(res)) == 0
clean <- judged[text(judged$rule_out) == "" & text(judged$rule_untested) == "", ]
stopifnot(nrow(clean) > 0)
cat("\n", nrow(clean), " of ", nrow(judged), " candidates pass every clause; each changed in turn:\n", sep = "")
cat(sprintf("%-30s %9s %9s %9s  %s\n", "change", "must mark", "marked", "stay", "wrong"))
wrong_all <- character(0)
for (name in names(changes)) {
  expect <- right <- logical(nrow(clean))
  for (i in seq_len(nrow(clean))) {
    row <- as.list(clean[i, , drop = FALSE])
    want <- must_mark[[name]](row)
    got <- rule_apply(changes[[name]](row), as_of)
    expect[i] <- length(want) > 0
    right[i] <- if (expect[i]) all(want %in% marks(got)) else is_clean(got)
  }
  wrong <- clean$package[!right]
  cat(sprintf("%-30s %9d %9d %9d  %s\n", name, sum(expect), sum(expect & right), sum(!expect & right),
              if (length(wrong)) paste(wrong, collapse = ", ") else "none"))
  if (length(wrong)) wrong_all <- c(wrong_all, paste0(name, ": ", paste(wrong, collapse = ", ")))
  if (!any(expect)) wrong_all <- c(wrong_all, paste0(name, ": no clean row can show it"))
}
if (length(wrong_all)) stop("the rule mishandles a failed read: ", paste(wrong_all, collapse = "; "))

# ---- 3. known answers ----------------------------------------------------------------------------
# Three kinds of row, each made clean first so that a case shows only what it edits. The cases
# go through rule_columns(), the function that writes the CSV's columns, as one table, so a
# column swapped or a row misplaced there gives a wrong answer here.
old <- as.character(as_of - 800)
recent <- as.character(as_of - 30)
tidy <- function(row) {
  row$deps_unresolved <- NA
  row$system_requirements <- row$repo_system_requirements <- row$system_requirements_deps <- NA
  row$cran_checks <- if (row$on_cran) "OK 13" else NA
  row$cran_deadline <- NA
  row$cran_deadline_read <- if (row$on_cran) TRUE else NA
  row
}
pick_row <- function(keep) {
  stopifnot(any(keep))
  tidy(as.list(judged[which(keep)[1], , drop = FALSE]))
}
bases <- list(
  cran = pick_row(judged$package %in% clean$package & judged$on_cran & judged$gh_found),
  ours = pick_row(judged$package %in% clean$package & !judged$on_cran & judged$role == "our own")
)
# A package on CRAN that names no repository. Where no candidate is one, the row is made from
# the first base the way the measuring script writes such a row: no repo found, and every column
# a repo would have filled left empty.
no_repo <- judged$on_cran & !judged$gh_found & is.na(judged$repo_named)
bases$bare <- if (any(no_repo)) {
  pick_row(no_repo)
} else {
  row <- set_na(bases$cran, c(
    "repo_named", "visibility", "cran_names_repo", "repo_behind_cran", "fork", "archived", "mirror",
    "description_read", "repo_licence", "repo_system_requirements", "commits_read", "commits_people",
    "owner_commits_read"
  ))
  row$gh_found <- FALSE
  row$package <- paste(row$package, "with its repo columns emptied")
  row
}
bases$cran$cran_published <- recent
bases$bare$cran_published <- recent
entry_sep <- dep_sep
entry <- function(...) paste(c(...), collapse = entry_sep)
k <- function(base, what, edits, out = "", untested = "", needs = "") {
  list(base = base, what = what, edits = edits, out = out, untested = untested, needs = needs)
}
bars <- "licence bars commercial use or redistribution"
file_only <- "licence terms (only a licence file is named)"
deadline <- "CRAN check error with a fix-by deadline"
cases <- list(
  k("cran", "unchanged", list()),
  k("bare", "unchanged", list()),
  k("ours", "unchanged", list()),
  # unmaintained, and its two thresholds
  k("cran", "no commit by a person, old CRAN release", list(cran_published = old, commits_people = 0L),
    out = "unmaintained"),
  k("cran", "one commit by a person, old CRAN release", list(cran_published = old, commits_people = 1L)),
  k("cran", "no commit by a person, recent CRAN release", list(commits_people = 0L)),
  k("cran", "no commit, published 730 days ago",
    list(cran_published = as.character(as_of - 730), commits_people = 0L)),
  k("cran", "no commit, published 731 days ago",
    list(cran_published = as.character(as_of - 731), commits_people = 0L), out = "unmaintained"),
  k("cran", "no commits, old release, repo behind CRAN",
    list(cran_published = old, commits_people = 0L, repo_behind_cran = TRUE), untested = "unmaintained"),
  k("cran", "no commits, old release, repo version unread",
    list(cran_published = old, commits_people = 0L, repo_behind_cran = NA), untested = "unmaintained"),
  k("cran", "old release, commits unread", list(cran_published = old, commits_read = FALSE, commits_people = NA),
    untested = "unmaintained"),
  k("cran", "old release, commits by people, another of the owner's repos unread",
    list(cran_published = old, commits_people = 5L, owner_commits_read = FALSE), untested = "unmaintained"),
  k("cran", "old release, no commits, another of the owner's repos unread",
    list(cran_published = old, commits_people = 0L, owner_commits_read = FALSE), out = "unmaintained"),
  k("bare", "old CRAN release and no repo to read", list(cran_published = old), untested = "unmaintained"),
  k("ours", "our own, no commit by a person", list(commits_people = 0L), out = "unmaintained"),
  k("ours", "our own, commits unread", list(commits_read = FALSE, commits_people = NA), untested = "unmaintained"),
  # archived, fork, mirror
  k("cran", "archived", list(archived = TRUE), out = "archived"),
  k("cran", "a mirror", list(mirror = TRUE), out = "a fork or mirror"),
  k("cran", "a fork CRAN does not name", list(fork = TRUE, cran_names_repo = FALSE), out = "a fork or mirror"),
  k("cran", "a fork, with no word from CRAN", list(fork = TRUE, cran_names_repo = NA), out = "a fork or mirror"),
  k("cran", "a fork CRAN names as the home", list(fork = TRUE, cran_names_repo = TRUE)),
  # CRAN checks
  # an ERROR bars a candidate only when CRAN has set a date to fix it by
  k("cran", "a check ERROR, no deadline", list(cran_checks = "OK 11, ERROR 2")),
  k("cran", "a check FAILURE, no deadline", list(cran_checks = "OK 12, FAILURE 1")),
  k("cran", "a check ERROR with a deadline", list(cran_checks = "OK 11, ERROR 2", cran_deadline = "2026-12-01"),
    out = deadline),
  k("cran", "a check FAILURE with a deadline", list(cran_checks = "OK 12, FAILURE 1", cran_deadline = "2026-12-01"),
    out = deadline),
  k("cran", "a deadline with NOTEs and WARNINGs only",
    list(cran_checks = "OK 8, NOTE 4, WARNING 1", cran_deadline = "2026-12-01")),
  k("cran", "a deadline and every check OK", list(cran_deadline = "2026-12-01")),
  k("cran", "a check ERROR, the deadline field not in the database",
    list(cran_checks = "OK 11, ERROR 2", cran_deadline_read = FALSE), untested = "CRAN deadline"),
  k("cran", "a check ERROR, whether the field was read unknown",
    list(cran_checks = "OK 11, ERROR 2", cran_deadline_read = NA), untested = "CRAN deadline"),
  k("cran", "a check ERROR with a deadline, the field marked unread",
    list(cran_checks = "OK 11, ERROR 2", cran_deadline = "2026-12-01", cran_deadline_read = FALSE),
    untested = "CRAN deadline"),
  k("cran", "every check OK, the deadline field not in the database", list(cran_deadline_read = FALSE)),
  k("cran", "check NOTEs and WARNINGs only", list(cran_checks = "OK 8, NOTE 4, WARNING 1")),
  # licence
  k("cran", "licence None.", list(licence = "None."), out = "no licence stated"),
  k("cran", "licence none, lower case", list(licence = "none"), out = "no licence stated"),
  k("cran", "CC BY-NC", list(licence = "CC BY-NC 4.0"), out = bars),
  k("cran", "a licence whose name only ends in nc", list(licence = "Zinc 1.0")),
  k("cran", "non-commercial, spelled out", list(licence = "Non-commercial use only"), out = bars),
  k("cran", "noncommercial, one word", list(licence = "Free for noncommercial use"), out = bars),
  k("cran", "ACM", list(licence = "ACM | file LICENSE"), out = bars),
  k("cran", "no redistribution", list(licence = "No redistribution without consent"), out = bars),
  k("cran", "only a licence file named", list(licence = "file LICENSE"), untested = file_only),
  k("cran", "only a licence file, trailing space", list(licence = "file LICENSE "), untested = file_only),
  k("cran", "only a licence file, British spelling", list(licence = "file LICENCE"), untested = file_only),
  k("cran", "a licence with a file beside it", list(licence = "MIT + file LICENSE")),
  k("ours", "our own, licence None", list(repo_licence = "None"), out = "no licence stated"),
  k("ours", "our own, DESCRIPTION has no licence", list(repo_licence = NA, description_read = TRUE),
    out = "no licence stated"),
  # separate installs: one case for every word and every package the rule matches
  k("cran", "requires JAGS", list(system_requirements = "JAGS (>= 4)"), out = "needs JAGS", needs = "JAGS"),
  k("cran", "requires ExifTool", list(system_requirements = "ExifTool (https://exiftool.org/)"),
    out = "needs ExifTool", needs = "ExifTool"),
  k("cran", "requires Perl", list(system_requirements = "Perl"), out = "needs Perl", needs = "Perl"),
  k("cran", "an import requires Perl", list(system_requirements_deps = "somepkg: Perl"), out = "needs Perl",
    needs = "Perl"),
  k("cran", "requires perl5, lower case", list(system_requirements = "perl5"), out = "needs Perl", needs = "Perl"),
  k("cran", "perl inside another word", list(system_requirements = "hyperlink support")),
  k("cran", "a word that only starts with Perl", list(system_requirements = "Perlin noise textures")),
  k("cran", "Perl, optional", list(system_requirements = "Perl (optional)")),
  k("ours", "our repo is private", list(visibility = "private"), out = "no public source read"),
  k("ours", "our repo is internal", list(visibility = "internal"), out = "no public source read"),
  k("ours", "our repo's visibility unread", list(visibility = NA), untested = "whether the repo is public"),
  k("cran", "on CRAN, and the repo read is private", list(visibility = "private")),
  k("cran", "requires Python", list(system_requirements = "Python (>= 3.8)"), out = "needs Python",
    needs = "Python"),
  k("cran", "requires python3, lower case", list(system_requirements = "python3 (>= 3.8)"), out = "needs Python",
    needs = "Python"),
  k("cran", "a word that only starts with Python", list(system_requirements = "a Pythonic interface")),
  k("cran", "JAGS named mid-sentence", list(system_requirements = "a working JAGS installation"),
    out = "needs JAGS", needs = "JAGS"),
  k("cran", "the repo's own DESCRIPTION requires JAGS", list(repo_system_requirements = "JAGS 4.x.y"),
    out = "needs JAGS", needs = "JAGS"),
  k("cran", "Python, optional", list(system_requirements = "Python (>= 3.8) (optional; one function)")),
  k("cran", "Python, optional inside one pair of brackets", list(system_requirements = "Python (>= 3.8, optional)")),
  k("cran", "JAGS, Optional with a capital", list(system_requirements = "JAGS (Optional)")),
  k("cran", "JAGS required beside an optional tool, comma",
    list(system_requirements = "JAGS (>= 4), pandoc (optional, for vignettes)"), out = "needs JAGS", needs = "JAGS"),
  k("cran", "JAGS required beside an optional tool, semicolon",
    list(system_requirements = "JAGS (>= 4); pandoc (optional)"), out = "needs JAGS", needs = "JAGS"),
  k("cran", "brings rjags", list(system_requirements_deps = entry("xml2: libxml2", "rjags: ")), out = "needs JAGS",
    needs = "JAGS"),
  k("cran", "brings jagsUI", list(system_requirements_deps = "jagsUI: "), out = "needs JAGS", needs = "JAGS"),
  k("cran", "brings runjags", list(system_requirements_deps = "runjags: "), out = "needs JAGS", needs = "JAGS"),
  k("cran", "brings R2jags", list(system_requirements_deps = "R2jags: "), out = "needs JAGS", needs = "JAGS"),
  k("cran", "brings rstan", list(system_requirements_deps = "rstan: GNU make, pandoc"), out = "needs Stan",
    needs = "Stan"),
  k("cran", "brings StanHeaders", list(system_requirements_deps = "StanHeaders: GNU make"), out = "needs Stan",
    needs = "Stan"),
  k("cran", "an import's requirement names JAGS", list(system_requirements_deps = "somejags: JAGS 4.x.y"),
    out = "needs JAGS", needs = "JAGS"),
  k("cran", "an unfollowed import is cmdstanr", list(deps_unresolved = entry("timer", "cmdstanr")),
    out = "needs Stan", untested = "what timer, cmdstanr would bring", needs = "Stan"),
  k("cran", "brings GDAL", list(system_requirements_deps = "sf: GDAL (>= 2.0.1), GEOS, PROJ"), needs = "GDAL"),
  k("cran", "brings ImageMagick", list(system_requirements_deps = "magick: ImageMagick++"), needs = "ImageMagick"),
  k("cran", "brings GDAL and JAGS", list(system_requirements_deps = entry("sf: GDAL", "rjags: JAGS 4.x.y")),
    out = "needs JAGS", needs = "JAGS; GDAL"),
  k("cran", "a package whose name only contains rstan", list(system_requirements_deps = "rstantools: pandoc")),
  k("cran", "a package whose name contains Python, stating nothing", list(system_requirements_deps = "rPython: ")),
  k("cran", "a package named for a word, stating nothing", list(system_requirements_deps = "python: ")),
  k("cran", "a requirement with jags inside another word", list(system_requirements = "Rjags-style output files")),
  # where it is published
  k("cran", "not on CRAN, not ours", list(on_cran = FALSE), out = "not on CRAN"),
  k("ours", "no source at all", list(gh_found = FALSE, repo_named = NA), out = "no public source read"),
  k("ours", "our repo could not be read", list(gh_found = FALSE),
    out = "no public source read", untested = "the repo could not be read"),
  # With nothing read at all, the clauses that need a source say nothing: one mark, not three.
  k("ours", "our repo could not be read, and so neither its licence nor what it installs",
    list(gh_found = FALSE, repo_licence = NA, description_read = NA, deps_installed = NA),
    out = "no public source read", untested = "the repo could not be read")
)
case_rows <- lapply(seq_along(cases), function(i) {
  row <- bases[[cases[[i]]$base]]
  for (col in names(cases[[i]]$edits)) row[col] <- list(cases[[i]]$edits[[col]])
  row$package <- paste0("case", i)
  as.data.frame(lapply(row, function(x) if (is.na(x)) NA_character_ else as.character(x)), stringsAsFactors = FALSE)
})
# One `own:` row in the middle, which the rule must skip without shifting the rows after it.
skip <- case_rows[[1]]
skip$package <- "own:case"
half <- length(case_rows) %/% 2
case_tab <- do.call(rbind, c(case_rows[seq_len(half)], list(skip), case_rows[-seq_len(half)]))
answered <- rule_columns(case_tab, as_of)
stopifnot(is.na(answered$rule_out[answered$package == "own:case"]))
answered <- answered[answered$package != "own:case", ]
cat("\nknown answers (on CRAN with a repo: ", bases$cran$package, "; on CRAN with none: ",
    bases$bare$package, "; our own: ", bases$ours$package, "):\n", sep = "")
bad <- character(0)
for (i in seq_along(cases)) {
  case <- cases[[i]]
  got <- c(answered$rule_out[i], answered$rule_untested[i], answered$needs_named[i])
  if (!identical(got, c(case$out, case$untested, case$needs))) {
    bad <- c(bad, sprintf("[%s] %s: got out '%s', untested '%s', needs '%s'",
                          case$base, case$what, got[1], got[2], got[3]))
  }
}
cat("  ", length(cases) - length(bad), " of ", length(cases), " right\n", sep = "")
if (length(bad)) stop("the rule gives a wrong answer: ", paste(bad, collapse = " | "))
# Every word and package the rule matches on has a case above that names it.
named <- c(names(install_word), names(install_package), names(bundled_word))
said <- vapply(cases, function(case) paste(unlist(case$edits), collapse = " "), character(1))
unnamed <- named[!vapply(named, function(n) any(grepl(n, said, fixed = TRUE)), logical(1))]
if (length(unnamed)) stop("no known answer names: ", paste(unnamed, collapse = ", "))

# ---- 4. what the "optional" filter left out ---------------------------------------------------
# Every item that names a separate install and is marked optional, so is left out of the
# clause: listed for a person to read, since "optional" is the word trusted.
cat("\nrequirements naming a separate install but marked optional (left out of the clause):\n")
shown <- 0
for (i in seq_len(nrow(judged))) {
  row <- as.list(judged[i, , drop = FALSE])
  fields <- c(row$system_requirements, row$repo_system_requirements,
              sub("^[^:]*: ?", "", entries_of(row$system_requirements_deps)))
  items <- unlist(lapply(fields[!is.na(fields)], split_top))
  names_install <- grepl(paste(install_word, collapse = "|"), items, ignore.case = TRUE)
  hit <- items[grepl("optional", items, ignore.case = TRUE) & names_install]
  for (item in unique(hit)) {
    cat("  ", row$package, ": ", substr(item, 1, 110), "\n", sep = "")
    shown <- shown + 1
  }
}
if (shown == 0) cat("  none\n")

# ---- 5. requirements the rule has no word for --------------------------------------------------
# A required item that matches neither list passes in silence, so each is listed for a person to
# class as a separate install or as something CRAN's binaries carry (research/dependencies.md).
cat("\nrequired items the rule has no word for, by the candidate that states or brings them:\n")
known_words <- paste(c(install_word, bundled_word), collapse = "|")
unmatched <- list()
for (i in seq_len(nrow(judged))) {
  row <- as.list(judged[i, , drop = FALSE])
  items <- required(row)$items
  for (item in unique(items[!grepl(known_words, items, ignore.case = TRUE)])) {
    unmatched[[item]] <- c(unmatched[[item]], row$package)
  }
}
for (item in names(unmatched)) {
  cat("  ", substr(item, 1, 90), " <- ", paste(unmatched[[item]], collapse = ", "), "\n", sep = "")
}
if (length(unmatched) == 0) cat("  none\n")
cat("\nrule check passed\n")
