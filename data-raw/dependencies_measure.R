# Measure every candidate dependency in data-raw/dependencies_candidates.csv (#3).
#
# Adapted on 2026-11-16 from the survey scripts of a sibling package of ours, which ran the
# first survey of this kind. The main differences from that copy are in research/dependencies.md.
#
# One process, nothing installed beyond gh, httr2 and jsonlite. It reads CRAN (the package
# database, check results, download logs), r-universe, Codecov and GitHub, and writes:
#   research/dependencies.csv                      one row per candidate
#   data-raw/logs/dependencies_measure/<date>_...  what was read, and what could not be
#
# Run from the repo root:  Rscript data-raw/dependencies_measure.R
# A row with package `own:<role>` is the option of writing our own; it has nothing to measure.
#
# A read that fails is written as missing, never as a zero or an absence: each `*_read` column
# and every empty cell beside it says "not measured", and the log says why.
#
# Three environment variables exist for data-raw/dependencies_fail_check.R, which makes reads
# fail on purpose to see what the script then writes:
#   DEPENDENCIES_ONLY  comma-separated packages to measure, in place of the whole list
#   DEPENDENCIES_FAIL  a regular expression; every read whose name matches it fails
#   DEPENDENCIES_OUT   a directory to write research/ and data-raw/logs/ under, in place of "."

options(timeout = 300) # CRAN's package database is read through url(), which stops at 60 s

as_of <- Sys.Date()
since <- as_of - 365
window_response <- as_of - 730
sweep_repos <- 3 # a commit (owner, day, message) seen in this many candidate repos is a sweep
bot_pattern <- "\\[bot\\]|\\bBot\\b|github-actions|dependabot|-bot$"
source("data-raw/dependencies_rule.R") # the rule's clauses
entry_sep <- dep_sep # from the rule file: what separates the entries it will split
watched <- names(install_package) # packages the rule knows by name, whatever they state

only <- Sys.getenv("DEPENDENCIES_ONLY")
force_fail <- Sys.getenv("DEPENDENCIES_FAIL")
out_root <- Sys.getenv("DEPENDENCIES_OUT", ".")
dir_log <- file.path(out_root, "data-raw/logs/dependencies_measure")
dir.create(dir_log, recursive = TRUE, showWarnings = FALSE)
path_log <- file.path(dir_log, format(as_of, "%Y%m%d_dependencies_measure_candidates.txt"))
unlink(path_log)
say <- function(...) {
  line <- paste0(...)
  cat(line, "\n", sep = "")
  cat(line, "\n", sep = "", file = path_log, append = TRUE)
}
# A failed read comes back as a marked object, so the caller cannot take it for "nothing there".
try_read <- function(what, expr) {
  tryCatch({
    if (nzchar(force_fail) && grepl(force_fail, what)) stop("made to fail by DEPENDENCIES_FAIL")
    expr
  }, error = function(e) {
    say("  could not read ", what, ": ", sub("\n.*", "", conditionMessage(e)))
    structure(list(), class = "read_failed")
  })
}
failed <- function(x) inherits(x, "read_failed")
get_json <- function(url) {
  resp <- httr2::request(url) |>
    httr2::req_user_agent("r-package-survey") |>
    httr2::req_timeout(60) |>
    httr2::req_error(is_error = function(r) FALSE) |>
    httr2::req_perform()
  # 404 is an answer (not there). Anything else that is not 200 is a failed read, and is
  # raised so that it is logged, not taken for "not there".
  status <- httr2::resp_status(resp)
  if (status == 404) {
    return(NULL)
  }
  if (status != 200) {
    stop("HTTP ", status, " from ", url)
  }
  httr2::resp_body_json(resp)
}
or_na <- function(x) if (is.null(x) || length(x) == 0) NA_character_ else as.character(x)[[1]]
# What a commit is about: its first line, or for a pull request's merge commit the title on the
# line below, since "Merge pull request #7 from owner/branch" differs in every repo.
subject <- function(message) {
  lines <- trimws(strsplit(message, "\n", fixed = TRUE)[[1]])
  lines <- lines[nzchar(lines)]
  if (length(lines) == 0) {
    return(NA_character_)
  }
  if (grepl("^Merge pull request #[0-9]+ from ", lines[1]) && length(lines) > 1) lines[2] else lines[1]
}
squash <- function(x) gsub("\\s+", " ", x)

cand <- utils::read.csv("data-raw/dependencies_candidates.csv", na.strings = "", strip.white = TRUE)
stopifnot(!anyDuplicated(cand$package), all(!is.na(cand$role)))
if (nzchar(only)) {
  cand <- cand[cand$package %in% strsplit(only, ",", fixed = TRUE)[[1]], , drop = FALSE]
  stopifnot(nrow(cand) > 0)
}
say("dependencies_measure: ", nrow(cand), " candidates, as of ", as_of, ", commits since ", since)
rate <- function() {
  left <- try_read("the GitHub rate limit", gh::gh("/rate_limit")$resources$core$remaining)
  if (failed(left)) "not read" else as.character(left)
}
say("GitHub core requests remaining at start: ", rate())

# ---- CRAN, read once for every package ---------------------------------------------------
cran_db <- tools::CRAN_package_db()
cran_checks <- tools::CRAN_check_results()
strong <- c("Depends", "Imports", "LinkingTo")
revdeps <- tools::package_dependencies(cand$package, db = cran_db, which = strong, reverse = TRUE)
# Base and recommended packages come with R, so installing a candidate does not install them.
ships_with_r <- c(
  rownames(utils::installed.packages(priority = "base")),
  cran_db$Package[cran_db$Priority %in% "recommended"]
)
stopifnot(all(c("stats", "utils", "MASS") %in% ships_with_r))

# The fix-by dates count as read only when the database has the field and some package carries
# one: a field that is there and empty for every package is a read that failed quietly.
deadline_read <- "Deadline" %in% names(cran_db) && any(!is.na(cran_db$Deadline))
say("CRAN packages with a fix-by deadline: ",
    if (deadline_read) sum(!is.na(cran_db$Deadline)) else "not read", " of ", nrow(cran_db))
if (deadline_read) {
  with_error <- unique(cran_checks$Package[cran_checks$Status %in% c("ERROR", "FAILURE")])
  with_deadline <- unique(cran_db$Package[!is.na(cran_db$Deadline)])
  say("  with a deadline and a check ERROR or FAILURE: ", sum(with_deadline %in% with_error),
      "; with a deadline and neither: ", sum(!with_deadline %in% with_error),
      "; with an ERROR or FAILURE and no deadline: ", sum(!with_error %in% with_deadline),
      "; most packages sharing one date: ", max(table(cran_db$Deadline[!is.na(cran_db$Deadline)])))
}

measure_cran <- function(pkg) {
  row <- cran_db[cran_db$Package == pkg, , drop = FALSE]
  if (nrow(row) == 0) {
    return(list(on_cran = FALSE))
  }
  row <- row[1, ]
  checks <- cran_checks[cran_checks$Package == pkg, , drop = FALSE]
  status <- table(factor(checks$Status, levels = c("OK", "NOTE", "WARNING", "ERROR", "FAILURE")))
  status <- status[status > 0]
  dl <- try_read(paste("downloads of", pkg), get_json(sprintf(
    "https://cranlogs.r-pkg.org/downloads/total/%s:%s/%s", since, as_of - 1, pkg
  )))
  links <- paste(row$URL, row$BugReports)
  hit <- regmatches(links, regexpr("github\\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", links))
  list(
    on_cran = TRUE,
    cran_version = row$Version,
    cran_published = as.character(as.Date(row$Published)),
    cran_checks = paste(names(status), status, collapse = ", "),
    cran_flavors = nrow(checks),
    # The date by which CRAN has told the maintainer to fix check problems, where it has.
    cran_deadline_read = deadline_read,
    cran_deadline = if (deadline_read) or_na(row$Deadline) else NA_character_,
    downloads_year = if (failed(dl) || is.null(dl)) NA_real_ else dl[[1]]$downloads,
    revdeps_strong = length(revdeps[[pkg]]),
    licence = row$License,
    needs_compilation = row$NeedsCompilation,
    system_requirements = squash(or_na(row$SystemRequirements)),
    linking_to = squash(or_na(row$LinkingTo)),
    cran_repo = if (length(hit)) sub("\\.git$", "", sub("github\\.com/", "", hit)) else NA_character_
  )
}

# ---- GitHub -------------------------------------------------------------------------------
gql_response <- "
query($o: String!, $r: String!) {
  repository(owner: $o, name: $r) {
    issues(last: 50) { nodes { createdAt authorAssociation author { login __typename }
      comments(first: 10) { nodes { createdAt author { login __typename } } } } }
    pullRequests(last: 50) { nodes { createdAt mergedAt mergedBy { login } authorAssociation
      author { login __typename }
      comments(first: 10) { nodes { createdAt author { login __typename } } }
      reviews(first: 5) { nodes { createdAt author { login __typename } } } } }
  }
}"
as_time <- function(x) as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
is_bot <- function(author) {
  identical(author$`__typename`, "Bot") || grepl(bot_pattern, or_na(author$login))
}

# GitHub's word for the author's tie to the repo. These three are people from outside it; the
# rest (OWNER, MEMBER, COLLABORATOR, CONTRIBUTOR) have rights in it or commits in its history.
outsider <- c("NONE", "FIRST_TIMER", "FIRST_TIME_CONTRIBUTOR")

# Days to the first reply from someone else, for an item a person outside the repo opened.
# NULL: not an outside item. NA: an outside item nobody answered.
first_response_days <- function(node) {
  author <- or_na(node$author$login)
  outside <- !is.na(author) && !is_bot(node$author) && or_na(node$authorAssociation) %in% outsider &&
    as.Date(as_time(node$createdAt)) >= window_response
  if (!outside) {
    return(NULL)
  }
  replies <- c(node$comments$nodes, node$reviews$nodes)
  replies <- Filter(function(r) !is.null(r$author) && r$author$login != author && !is_bot(r$author), replies)
  times <- vapply(replies, function(r) as.numeric(as_time(r$createdAt)), numeric(1))
  # A merge is an answer only when someone else made it.
  merged_by_other <- !is.null(node$mergedAt) && !is.null(node$mergedBy) && node$mergedBy$login != author
  if (merged_by_other) times <- c(times, as.numeric(as_time(node$mergedAt)))
  if (length(times) == 0) {
    return(NA_real_)
  }
  (min(times) - as.numeric(as_time(node$createdAt))) / 86400
}

measure_github <- function(repo, pkg) {
  parts <- strsplit(repo, "/", fixed = TRUE)[[1]]
  meta <- try_read(paste("repo", repo), gh::gh("/repos/{o}/{r}", o = parts[1], r = parts[2]))
  if (failed(meta)) {
    return(list(gh_found = FALSE, repo_named = repo))
  }
  repo_now <- meta$full_name # after a rename or transfer, the name GitHub answers with
  owner <- meta$owner$login
  name <- meta$name
  got <- list(
    gh_found = TRUE, repo_named = repo, repo = repo_now, visibility = or_na(meta$visibility),
    fork = isTRUE(meta$fork), archived = isTRUE(meta$archived),
    mirror = identical(tolower(owner), "cran"), last_push = substr(meta$pushed_at, 1, 10)
  )

  commits <- try_read(paste("commits of", repo), gh::gh(
    "/repos/{o}/{r}/commits", o = owner, r = name, since = format(since, "%Y-%m-%dT00:00:00Z"),
    per_page = 100, .limit = Inf
  ))
  got$commits_read <- !failed(commits)
  if (got$commits_read) {
    login <- vapply(commits, function(x) or_na(x$author$login), character(1))
    person <- vapply(commits, function(x) or_na(x$commit$author$name), character(1))
    got$commits <- data.frame(
      repo = rep(repo_now, length(commits)),
      owner = rep(owner, length(commits)),
      day = vapply(commits, function(x) substr(or_na(x$commit$author$date), 1, 10), character(1)),
      message = vapply(commits, function(x) subject(or_na(x$commit$message)), character(1)),
      # A commit whose email maps to no GitHub account has no login; its author is still a person.
      author = ifelse(is.na(login), paste("name:", person), login),
      bot = vapply(commits, function(x) {
        grepl(bot_pattern, paste(or_na(x$author$login), or_na(x$author$type), or_na(x$commit$author$name)))
      }, logical(1))
    )
  }

  releases <- try_read(paste("releases of", repo), gh::gh(
    "/repos/{o}/{r}/releases", o = owner, r = name, per_page = 100, .limit = Inf
  ))
  if (!failed(releases)) {
    dates <- vapply(releases, function(x) substr(or_na(x$published_at), 1, 10), character(1))
    dates <- dates[!is.na(dates)]
    got$releases <- length(releases)
    got$release_latest <- if (length(dates)) max(dates) else NA_character_
  }
  tags <- try_read(paste("tags of", repo), gh::gh(
    "/repos/{o}/{r}/tags", o = owner, r = name, per_page = 100, .limit = Inf
  ))
  if (!failed(tags)) got$tags <- length(tags)

  tree <- try_read(paste("tree of", repo), {
    ans <- gh::gh("/repos/{o}/{r}/git/trees/{b}", o = owner, r = name, b = meta$default_branch, recursive = 1)
    if (isTRUE(ans$truncated)) stop("the file listing was cut short")
    ans
  })
  got$tree_read <- !failed(tree)
  if (got$tree_read) {
    paths <- vapply(tree$tree, function(x) x$path, character(1))
    got$has_src <- any(grepl("^src/", paths))
    got$test_files <- sum(grepl("^(tests|inst/tinytest)/.*\\.[Rr]$", paths))
    got$has_news <- any(grepl("^(inst/)?NEWS(\\.md|\\.Rd)?$", paths))
  }

  desc <- try_read(paste("DESCRIPTION of", repo), gh::gh(
    "/repos/{o}/{r}/contents/DESCRIPTION", o = owner, r = name, .accept = "application/vnd.github.raw"
  ))
  got$description_read <- !failed(desc)
  if (got$description_read) {
    # A raw-accept request returns the file's bytes, not a list.
    dcf <- read.dcf(textConnection(rawToChar(unclass(desc))))
    field <- function(f) if (f %in% colnames(dcf)) squash(dcf[1, f]) else NA_character_
    got$description_package <- field("Package")
    got$repo_version <- field("Version")
    got$repo_licence <- field("License")
    got$repo_system_requirements <- field("SystemRequirements")
    dep_text <- paste(stats::na.omit(c(field("Depends"), field("Imports"), field("LinkingTo"))), collapse = ",")
    dep_names <- trimws(sub("\\(.*", "", strsplit(dep_text, ",", fixed = TRUE)[[1]]))
    got$repo_deps <- setdiff(dep_names[nzchar(dep_names)], "R")
  }

  resp <- try_read(paste("issues of", repo), {
    ans <- gh::gh_gql(gql_response, variables = list(o = owner, r = name))
    if (!is.null(ans$errors)) stop(ans$errors[[1]]$message)
    ans
  })
  got$response_read <- !failed(resp)
  if (got$response_read) {
    nodes <- c(resp$data$repository$issues$nodes, resp$data$repository$pullRequests$nodes)
    days <- unlist(lapply(nodes, first_response_days))
    got$outside_items <- length(days)
    got$outside_answered <- sum(!is.na(days))
    got$response_days_median <- if (any(!is.na(days))) round(stats::median(days, na.rm = TRUE), 1) else NA_real_
  }

  cov <- try_read(paste("coverage of", repo), get_json(sprintf(
    "https://api.codecov.io/api/v2/github/%s/repos/%s/", owner, name
  )))
  got$coverage_read <- !failed(cov)
  if (got$coverage_read && !is.null(cov$totals$coverage)) {
    got$coverage_pct <- round(cov$totals$coverage, 1)
    got$coverage_stamp <- substr(or_na(cov$updatestamp), 1, 10)
  }
  ru <- try_read(paste("r-universe for", pkg), get_json(sprintf(
    "https://%s.r-universe.dev/api/packages/%s", tolower(owner), pkg
  )))
  if (!failed(ru)) {
    got$r_universe <- !is.null(ru)
    if (!is.null(ru$`_usedby`)) got$r_universe_usedby <- as.integer(ru$`_usedby`)
  }
  got
}

# ---- every candidate ----------------------------------------------------------------------
rows <- vector("list", nrow(cand))
commit_all <- list()
direct_of <- list() # a candidate that is not on CRAN -> the packages its DESCRIPTION needs
stated_by <- list() # ... -> the SystemRequirements its DESCRIPTION states
for (i in seq_len(nrow(cand))) {
  pkg <- cand$package[i]
  say("[", i, "/", nrow(cand), "] ", pkg)
  if (startsWith(pkg, "own:")) {
    rows[[i]] <- list(package = pkg)
    next
  }
  cran <- measure_cran(pkg)
  repo <- if (!is.na(cand$repo[i])) cand$repo[i] else or_na(cran$cran_repo)
  gh_part <- if (is.na(repo)) {
    say("  no GitHub repo named by the candidate list or by CRAN")
    list(gh_found = FALSE)
  } else {
    measure_github(repo, pkg)
  }
  # `[[`, not `$`: with no `commits` element, `$commits` partial-matches `commits_read`.
  commit_all[[pkg]] <- gh_part[["commits"]]
  if (!is.null(gh_part[["repo_deps"]])) {
    direct_of[[pkg]] <- gh_part[["repo_deps"]]
    stated_by[[pkg]] <- or_na(gh_part[["repo_system_requirements"]])
  }
  gh_part[["commits"]] <- NULL
  gh_part[["repo_deps"]] <- NULL
  rows[[i]] <- c(list(package = pkg), cran, gh_part)
}

# ---- what installing a candidate installs --------------------------------------------------
# Followed through CRAN's database, and through the DESCRIPTION of any candidate that is not on
# CRAN. A package that is in neither is named in `deps_unresolved`: what it brings is unknown.
needed_by <- function(pkg, seen = character(0)) {
  if (pkg %in% ships_with_r) {
    return(list(pkgs = character(0), unresolved = character(0)))
  }
  if (pkg %in% cran_db$Package) {
    deep <- unlist(tools::package_dependencies(pkg, db = cran_db, which = strong, recursive = TRUE))
    return(list(pkgs = c(pkg, deep), unresolved = character(0)))
  }
  if (is.null(direct_of[[pkg]]) || pkg %in% seen) {
    return(list(pkgs = pkg, unresolved = pkg))
  }
  parts <- lapply(direct_of[[pkg]], needed_by, seen = c(seen, pkg))
  list(
    pkgs = c(pkg, unlist(lapply(parts, `[[`, "pkgs"))),
    unresolved = unlist(lapply(parts, `[[`, "unresolved"))
  )
}
measure_deps <- function(pkg) {
  if (!(pkg %in% cran_db$Package) && is.null(direct_of[[pkg]])) {
    return(list()) # nothing says what it needs
  }
  got <- needed_by(pkg)
  needed <- setdiff(unique(got$pkgs), c(pkg, ships_with_r))
  req <- cran_db$SystemRequirements[match(needed, cran_db$Package)]
  off_cran <- !(needed %in% cran_db$Package) & needed %in% names(stated_by)
  req[off_cran] <- unlist(stated_by[needed[off_cran]])
  req <- ifelse(is.na(req), "", squash(req))
  # Every package that states a requirement, and every one the rule knows by name.
  keep <- nzchar(req) | needed %in% watched
  unresolved <- unique(got$unresolved)
  list(
    deps_installed = length(needed),
    deps_unresolved = if (length(unresolved)) paste(unresolved, collapse = entry_sep) else NA_character_,
    system_requirements_deps = if (any(keep)) {
      paste0(needed[keep], ": ", req[keep], collapse = entry_sep)
    } else {
      NA_character_
    }
  )
}

# ---- sweeps: one change by a person landing in many of an owner's repos within a few days ----
commit_all <- do.call(rbind, commit_all)
if (is.null(commit_all)) {
  commit_all <- data.frame(
    repo = character(0), owner = character(0), day = character(0), message = character(0),
    author = character(0), bot = logical(0)
  )
}
# The same change lands with a different pull request number, tier or version in each repo,
# so compare messages with parentheticals and digits removed. It can land a day or two apart,
# so count the repos that got it within `sweep_days` either side.
sweep_days <- 3
message_stem <- trimws(gsub("[0-9]+", "", gsub("\\([^)]*\\)", "", commit_all$message)))
key <- paste(commit_all$owner, message_stem, sep = "\r")
day <- as.Date(commit_all$day)
commit_all$sweep <- vapply(seq_len(nrow(commit_all)), function(i) {
  if (commit_all$bot[i]) {
    return(FALSE)
  }
  near <- !commit_all$bot & key == key[i] & abs(as.numeric(day - day[i])) <= sweep_days
  length(unique(commit_all$repo[near])) >= sweep_repos
}, logical(1))
commit_all$person <- !commit_all$bot & !commit_all$sweep
count_in <- function(repo, flag) sum(flag[commit_all$repo == repo])
distinct_in <- function(repo, x) length(unique(x[commit_all$repo == repo & commit_all$person]))

# A sweep is found by comparing an owner's repos, so one of them unread leaves the others'
# counts of people's commits open to doubt.
# A row belongs to the owner GitHub answered with, which is the one sweeps are grouped by, and
# to the owner in the name as given, which is all there is when the repo could not be read. After
# a rename or transfer the two differ. A repo that could not be read under its old name cannot
# be tied to its new owner at all: that row is marked, its new owner's other rows are not.
owner_of <- function(repo) if (is.null(repo) || is.na(repo)) NA_character_ else tolower(sub("/.*$", "", repo))
row_owners <- lapply(rows, function(row) {
  unique(stats::na.omit(c(owner_of(row[["repo"]]), owner_of(row[["repo_named"]]))))
})
row_read <- vapply(rows, function(row) isTRUE(row[["gh_found"]]) && isTRUE(row[["commits_read"]]), logical(1))
owner_ok <- function(owners) {
  all(row_read[vapply(row_owners, function(theirs) any(theirs %in% owners), logical(1))])
}

cols <- c(
  "package", "role", "origin", "measured_on", "on_cran", "cran_version", "cran_published", "cran_checks",
  "cran_flavors", "cran_deadline_read", "cran_deadline", "downloads_year", "revdeps_strong", "licence",
  "needs_compilation",
  "system_requirements", "linking_to", "deps_installed", "deps_unresolved", "system_requirements_deps",
  "repo_named", "gh_found", "repo", "visibility", "cran_names_repo", "repo_behind_cran", "r_universe",
  "r_universe_usedby", "fork", "archived", "mirror", "description_read", "description_package",
  "repo_version", "repo_licence", "repo_system_requirements", "tree_read", "has_src", "test_files",
  "has_news", "coverage_read", "coverage_pct", "coverage_stamp", "releases", "release_latest", "tags",
  "last_push", "commits_read", "owner_commits_read", "commits_people", "commit_authors", "commit_months", "commits_bot",
  "commits_sweep", "response_read", "outside_items", "outside_answered", "response_days_median"
)
pick <- function(row, col) if (is.null(row[[col]])) NA else row[[col]]
out <- do.call(rbind, lapply(seq_along(rows), function(i) {
  row <- rows[[i]]
  row$role <- cand$role[i]
  row$origin <- cand$origin[i]
  row$measured_on <- as.character(as_of)
  if (length(row_owners[[i]])) row$owner_commits_read <- owner_ok(row_owners[[i]])
  if (!startsWith(row$package, "own:")) {
    row <- c(row, measure_deps(row$package))
    # Is the repo measured the package's home? CRAN naming it says yes; a repo whose version is
    # behind CRAN's is a copy the releases do not come from.
    if (isTRUE(row$gh_found) && isTRUE(row$on_cran)) {
      if (!is.na(row$cran_repo)) row$cran_names_repo <- identical(tolower(row$cran_repo), tolower(row$repo))
      if (!is.null(row$repo_version) && !is.na(row$repo_version)) {
        row$repo_behind_cran <- utils::compareVersion(row$repo_version, row$cran_version) < 0
      }
    }
    if (isTRUE(row$commits_read)) {
      row$commits_people <- count_in(row$repo, commit_all$person)
      row$commit_authors <- distinct_in(row$repo, commit_all$author)
      row$commit_months <- distinct_in(row$repo, substr(commit_all$day, 1, 7))
      row$commits_bot <- count_in(row$repo, commit_all$bot)
      row$commits_sweep <- count_in(row$repo, commit_all$sweep)
    }
  }
  as.data.frame(lapply(stats::setNames(cols, cols), function(col) pick(row, col)))
}))
stopifnot(nrow(out) == nrow(cand), identical(out$package, cand$package))
# The rule, applied to every candidate the same way, from the columns as they will be written.
out <- rule_columns(out, as_of)
behind <- out$package[out$repo_behind_cran %in% TRUE]
if (length(behind)) {
  say("repo measured is behind CRAN, so it is not where releases come from: ", paste(behind, collapse = ", "))
}
dir.create(file.path(out_root, "research"), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(out, file.path(out_root, "research/dependencies.csv"), row.names = FALSE, na = "")
say("wrote research/dependencies.csv: ", nrow(out), " rows, ", ncol(out), " columns, ",
    sum(out$on_cran %in% TRUE), " on CRAN, ", sum(out$gh_found %in% TRUE), " with a GitHub repo read")

# ---- the check on the sweep rule: an organisation pushing many repos on one day ------------
say("sweep commits (a person's commit whose message is in >= ", sweep_repos, " of the owner's candidate repos ",
    "within ", sweep_days, " days), by the day each landed:")
sw <- commit_all[commit_all$sweep, ]
if (nrow(sw) > 0) {
  by_day <- tapply(sw$repo, paste(sw$owner, sw$day), function(x) length(unique(x)))
  for (k in names(by_day)) say("  ", k, ": in ", by_day[[k]], " of them that day")
} else {
  say("  none")
}
for (org in names(which(table(commit_all$owner[!duplicated(commit_all$repo)]) >= sweep_repos))) {
  repos <- try_read(paste("repos of", org), gh::gh(
    "/users/{o}/repos", o = org, type = "owner", per_page = 100, .limit = Inf
  ))
  if (failed(repos)) next
  live <- Filter(function(x) !isTRUE(x$archived) && !isTRUE(x$private), repos)
  pushed <- table(vapply(live, function(x) substr(x$pushed_at, 1, 10), character(1)))
  top <- utils::head(sort(pushed, decreasing = TRUE), 5)
  say("last-push day of ", org, "'s ", length(live), " public repos that are not archived, top 5: ",
      paste(names(top), top, sep = " x", collapse = "; "))
}
say("GitHub core requests remaining at end: ", rate())
