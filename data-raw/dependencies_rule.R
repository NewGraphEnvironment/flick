# Adapted on 2026-11-16 from the survey scripts of a sibling package of ours, which ran the
# first survey of this kind. The main differences from that copy are in research/dependencies.md.
#
# The rule that bars a candidate from *use* (research/dependencies.md, "The three verdicts"),
# as a function of one row of research/dependencies.csv (#3). Sourced by
# data-raw/dependencies_measure.R, which writes its result into the CSV, and by the two checks:
# data-raw/dependencies_rule_check.R (offline) and data-raw/dependencies_fail_check.R (which
# makes the measuring script's reads fail for real).
#
# A clause either fires (`out`), cannot be tested from what was read (`untested`), or passes.

# What a user installs apart from R packages even where CRAN ships binaries. Matched two ways:
# Perl is one: Windows does not come with it. Matched
# by a whole word, in any case, in a requirement that is not marked optional ("python3" counts,
# "Pythonic" and the package rPython do not), and by a package the candidate brings.
install_word <- c(
  JAGS = "\\bjags\\b", ExifTool = "\\bexiftool\\b", Python = "\\bpython[0-9.]*\\b", Perl = "\\bperl[0-9.]*\\b"
)
install_package <- c(
  rjags = "JAGS", jagsUI = "JAGS", runjags = "JAGS", R2jags = "JAGS",
  rstan = "Stan", StanHeaders = "Stan", cmdstanr = "Stan"
)
# Named in the tables beside them, and never a clause: CRAN's binaries carry these.
bundled_word <- c(GDAL = "\\bgdal\\b", ImageMagick = "\\bimagemagick")
# Licence names that bar commercial use or redistribution.
restrictive <- "(^|[^A-Za-z])NC([^A-Za-z]|$)|non-?commercial|\\bACM\\b|no redistribution"
# Between the entries of system_requirements_deps (`package: its requirements`) and of
# deps_unresolved (`package`).
dep_sep <- " || "

blank <- function(x) is.null(x) || length(x) == 0 || is.na(x) || identical(as.character(x), "")
yes <- function(x) !blank(x) && isTRUE(as.logical(x))
no <- function(x) !blank(x) && isFALSE(as.logical(x))
entries_of <- function(x) if (blank(x)) character(0) else strsplit(as.character(x), dep_sep, fixed = TRUE)[[1]]

# One requirements field into its items: split at commas and semicolons outside parentheses,
# so "JAGS (>= 4), pandoc (optional, for vignettes)" is two items and only the second is optional.
split_top <- function(x) {
  if (blank(x)) {
    return(character(0))
  }
  chars <- strsplit(as.character(x), "")[[1]]
  depth <- cumsum(chars == "(") - cumsum(chars == ")")
  cut <- which(chars %in% c(",", ";") & depth == 0)
  items <- trimws(substring(x, c(1, cut + 1), c(cut - 1, length(chars))))
  items[nzchar(items)]
}

# Everything the candidate is known to require: the items of its own requirements and of each
# package it brings, without those marked optional; and the names of the packages it brings.
required <- function(row) {
  brought <- entries_of(row$system_requirements_deps)
  fields <- c(
    if (!blank(row$system_requirements)) row$system_requirements,
    if (!blank(row$repo_system_requirements)) row$repo_system_requirements,
    sub("^[^:]*: ?", "", brought)
  )
  items <- unlist(lapply(fields, split_top))
  list(
    items = items[!grepl("optional", items, ignore.case = TRUE)],
    packages = c(sub(":.*$", "", brought), entries_of(row$deps_unresolved))
  )
}
needs_named <- function(row) {
  req <- required(row)
  words <- c(install_word, bundled_word)
  by_word <- names(words)[vapply(words, function(w) any(grepl(w, req$items, ignore.case = TRUE)), logical(1))]
  by_package <- unname(install_package[names(install_package) %in% req$packages])
  unique(c(by_word, by_package))
}

rule_apply <- function(row, as_of) {
  out <- character(0)
  untested <- character(0)
  on_cran <- yes(row$on_cran)
  found <- yes(row$gh_found)
  ours <- identical(as.character(row$role), "our own")

  if (!on_cran && !found) out <- c(out, "no public source read")
  if (!blank(row$repo_named) && !found) untested <- c(untested, "the repo could not be read")
  # A repo the reader's token can open is not thereby public. CRAN is a public source by itself.
  if (found && !on_cran) {
    if (blank(row$visibility)) {
      untested <- c(untested, "whether the repo is public")
    } else if (!identical(as.character(row$visibility), "public")) {
      out <- c(out, "no public source read")
    }
  }

  if (on_cran || found) {
    licence <- if (on_cran) row$licence else row$repo_licence
    if (blank(licence)) {
      if (on_cran || yes(row$description_read)) {
        out <- c(out, "no licence stated")
      } else {
        untested <- c(untested, "licence")
      }
    } else if (grepl("^none", licence, ignore.case = TRUE)) {
      out <- c(out, "no licence stated")
    } else if (grepl(restrictive, licence, ignore.case = TRUE)) {
      out <- c(out, "licence bars commercial use or redistribution")
    } else if (grepl("^file LICEN[CS]E$", trimws(licence))) {
      untested <- c(untested, "licence terms (only a licence file is named)")
    }
  }

  if (found) {
    if (blank(row$archived) || blank(row$fork) || blank(row$mirror)) {
      untested <- c(untested, "archived, fork or mirror")
    } else {
      if (yes(row$archived)) out <- c(out, "archived")
      if (yes(row$mirror) || (yes(row$fork) && !yes(row$cran_names_repo))) out <- c(out, "a fork or mirror")
    }
  }

  if (on_cran) {
    if (blank(row$cran_checks) || blank(row$cran_flavors) || as.integer(row$cran_flavors) == 0) {
      untested <- c(untested, "CRAN checks")
    } else if (grepl("ERROR|FAILURE", row$cran_checks)) {
      # An ERROR seen on one day bars nothing: CRAN sets a fix-by deadline for one that persists.
      if (!yes(row$cran_deadline_read)) {
        untested <- c(untested, "CRAN deadline")
      } else if (!blank(row$cran_deadline)) {
        out <- c(out, "CRAN check error with a fix-by deadline")
      }
    }
  }

  # No commit by a person in 12 months and no CRAN publication in 24. A recent CRAN release
  # settles it. Otherwise it needs commits read from the package's home: for a package on CRAN,
  # a repo whose version was read and is not behind CRAN's.
  old_cran <- !on_cran || blank(row$cran_published) || as.Date(row$cran_published) < as_of - 730
  if (old_cran && (on_cran || found)) {
    home <- found && (!on_cran || no(row$repo_behind_cran))
    if (home && yes(row$commits_read) && !blank(row$commits_people)) {
      if (as.integer(row$commits_people) == 0) {
        out <- c(out, "unmaintained")
      } else if (!yes(row$owner_commits_read)) {
        # A sweep is told by the same change landing in the owner's other repos. With one of
        # those unread, commits counted here as people's may be a sweep.
        untested <- c(untested, "unmaintained")
      }
    } else {
      untested <- c(untested, "unmaintained")
    }
  }

  if (on_cran || found) {
    if (blank(row$deps_installed)) {
      untested <- c(untested, "separate installs")
    } else {
      separate <- intersect(needs_named(row), c(names(install_word), install_package))
      if (length(separate)) out <- c(out, paste("needs", paste(separate, collapse = " and ")))
      # An import found neither on CRAN nor among the candidates: what it brings was not read.
      if (!blank(row$deps_unresolved)) {
        untested <- c(untested, paste("what", paste(entries_of(row$deps_unresolved), collapse = ", "), "would bring"))
      }
    }
  }

  if (!on_cran && !ours) out <- c(out, "not on CRAN")
  list(out = paste(out, collapse = "; "), untested = paste(untested, collapse = "; "))
}

# Add the rule's three columns to a table of candidates. `own:` rows have nothing to judge.
rule_columns <- function(tab, as_of) {
  judged <- !startsWith(tab$package, "own:")
  res <- lapply(which(judged), function(i) rule_apply(as.list(tab[i, , drop = FALSE]), as_of))
  tab$needs_named <- tab$rule_out <- tab$rule_untested <- NA_character_
  tab$needs_named[judged] <- vapply(which(judged), function(i) {
    paste(needs_named(as.list(tab[i, , drop = FALSE])), collapse = "; ")
  }, character(1))
  tab$rule_out[judged] <- vapply(res, `[[`, character(1), "out")
  tab$rule_untested[judged] <- vapply(res, `[[`, character(1), "untested")
  tab
}

# ---- what each read leaves in a row when it fails ----------------------------------------------
# The checks' model of the measuring script. dependencies_rule_check.R feeds these to the rule;
# dependencies_fail_check.R makes each read fail for real and compares the row the script wrote
# with the one modelled here, so the two cannot drift apart unnoticed.
rule_inputs <- c(
  "role", "on_cran", "cran_published", "cran_checks", "cran_flavors", "cran_deadline_read", "cran_deadline",
  "licence", "system_requirements",
  "deps_installed", "deps_unresolved", "system_requirements_deps", "repo_named", "gh_found", "visibility",
  "cran_names_repo", "repo_behind_cran", "fork", "archived", "mirror", "description_read",
  "repo_licence", "repo_system_requirements", "commits_read", "commits_people", "owner_commits_read"
)
set_na <- function(row, cols) {
  row[cols] <- NA
  row
}
deps_cols <- c("deps_installed", "deps_unresolved", "system_requirements_deps")
read_failures <- list(
  repo = function(row) {
    row <- set_na(row, c(
      "cran_names_repo", "repo_behind_cran", "fork", "archived", "mirror", "description_read",
      "repo_licence", "repo_system_requirements", "commits_read", "commits_people", "visibility"
    ))
    row$gh_found <- FALSE
    row$owner_commits_read <- FALSE
    if (!yes(row$on_cran)) row <- set_na(row, deps_cols)
    row
  },
  DESCRIPTION = function(row) {
    row <- set_na(row, c("repo_licence", "repo_system_requirements", "repo_behind_cran"))
    row$description_read <- FALSE
    if (!yes(row$on_cran)) row <- set_na(row, deps_cols)
    row
  },
  commits = function(row) {
    row <- set_na(row, "commits_people")
    row$commits_read <- FALSE
    row$owner_commits_read <- FALSE
    row
  }
)
