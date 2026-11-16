"""Restore one defect at a time in a copy of the rule and see whether its check notices (#3).

Adapted on 2026-11-16 from the survey scripts of a sibling package of ours.

    python3 data-raw/dependencies_rule_mutate.py

Each entry below swaps one piece of data-raw/dependencies_rule.R for a wrong one, in a temporary
copy, and runs data-raw/dependencies_rule_check.R there with its part 1 removed: part 1 compares
the rule with columns the same rule wrote, so it would catch nearly everything and prove little.
A defect the check does not notice is printed, and the script exits 1.

Offline, about a minute. It changes nothing in the repo. When the rule's text changes, an entry
whose text is no longer found stops the run and says which: fix the entry, do not drop it.

Not here: the order of clauses in the joined text, and the cases in "Equivalent" at the foot of
this file, which change no answer on any row the measuring script can write. A condition with
no entry and no line there is a gap, not a decision.
"""
import shutil
import subprocess
import sys
import tempfile

RULE = "data-raw/dependencies_rule.R"
CHECK = "data-raw/dependencies_rule_check.R"
N = "NULL"
HOME = "home <- found && (!on_cran || no(row$repo_behind_cran))"
FORK = "yes(row$mirror) || (yes(row$fork) && !yes(row$cran_names_repo))"
ERR = 'grepl("ERROR|FAILURE", row$cran_checks)'
STALE = "as.Date(row$cran_published) < as_of - 730"
WORDS = "any(grepl(w, req$items, ignore.case = TRUE))"
PKGS = 'packages = c(sub(":.*$", "", brought), entries_of(row$deps_unresolved))'
NEEDS_COL = """  tab$needs_named[judged] <- vapply(which(judged), function(i) {
    paste(needs_named(as.list(tab[i, , drop = FALSE])), collapse = "; ")
  }, character(1))"""

MUTATIONS = {
    # every word, package and pattern alternative, dropped or loosened
    "word JAGS dropped": ('JAGS = "\\\\bjags\\\\b", ', ""),
    "word ExifTool dropped": ('ExifTool = "\\\\bexiftool\\\\b", ', ""),
    "word Python dropped": (', Python = "\\\\bpython[0-9.]*\\\\b"', ""),
    "word Perl dropped": (', Perl = "\\\\bperl[0-9.]*\\\\b"', ""),
    "Perl matched inside a word": ('Perl = "\\\\bperl[0-9.]*\\\\b"', 'Perl = "perl"'),
    "Perl must stand alone (perl5 missed)": ('"\\\\bperl[0-9.]*\\\\b"', '"\\\\bperl\\\\b"'),
    "Perl matched as a prefix (Perlin caught)": ('"\\\\bperl[0-9.]*\\\\b"', '"\\\\bperl"'),
    "a private repo counts as a public source": (
        '} else if (!identical(as.character(row$visibility), "public")) {', "} else if (FALSE) {"),
    "an unread visibility passes": ('      untested <- c(untested, "whether the repo is public")', "      " + N),
    "visibility asked of a package on CRAN": ("  if (found && !on_cran) {", "  if (found) {"),
    "Python must stand alone (python3 missed)": ('"\\\\bpython[0-9.]*\\\\b"', '"\\\\bpython\\\\b"'),
    "Python matched as a prefix (Pythonic caught)": ('"\\\\bpython[0-9.]*\\\\b"', '"\\\\bpython"'),
    "JAGS matched inside a word": ('JAGS = "\\\\bjags\\\\b"', 'JAGS = "jags"'),
    "words matched in their own case only": (WORDS, "any(grepl(w, req$items))"),
    "a word must start its item": (WORDS, 'any(grepl(paste0("^", w), req$items, ignore.case = TRUE))'),
    "words also matched against package names": (WORDS, "any(grepl(w, c(req$items, req$packages), ignore.case = TRUE))"),
    "word GDAL dropped": ('GDAL = "\\\\bgdal\\\\b", ', ""),
    "word ImageMagick dropped": (', ImageMagick = "\\\\bimagemagick")', ")"),
    "package rjags dropped": ('rjags = "JAGS", ', ""),
    "package jagsUI dropped": ('jagsUI = "JAGS", ', ""),
    "package runjags dropped": ('runjags = "JAGS", ', ""),
    "package R2jags dropped": ('R2jags = "JAGS",', ""),
    "package rstan dropped": ('rstan = "Stan", ', ""),
    "package StanHeaders dropped": ('StanHeaders = "Stan", ', ""),
    "package cmdstanr dropped": (', cmdstanr = "Stan"', ""),
    "package matched as a substring": (
        "install_package[names(install_package) %in% req$packages]",
        "install_package[vapply(names(install_package), function(n) any(grepl(n, req$packages)), logical(1))]"),
    "licence: NC dropped": ("(^|[^A-Za-z])NC([^A-Za-z]|$)|", ""),
    "licence: NC without its left edge (Zinc caught)": ("(^|[^A-Za-z])NC([^A-Za-z]|$)", "NC([^A-Za-z]|$)"),
    "licence: non-commercial dropped": ("|non-?commercial", ""),
    "licence: hyphen made required": ("non-?commercial", "non-commercial"),
    "licence: ACM dropped": ("|\\\\bACM\\\\b", ""),
    "licence: no redistribution dropped": ('|no redistribution"', '"'),
    "licence none matched in one case only": ('grepl("^none", licence, ignore.case = TRUE)', 'grepl("^None", licence)'),
    "licence file: spelling LICENCE missed": ("^file LICEN[CS]E$", "^file LICENSE$"),
    "licence file: match loosened": ('grepl("^file LICEN[CS]E$", trimws(licence))', 'grepl("file LICEN[CS]E", licence)'),
    "licence file: trailing space missed": ('grepl("^file LICEN[CS]E$", trimws(licence))', 'grepl("^file LICEN[CS]E$", licence)'),
    "check FAILURE not counted": (ERR, 'grepl("ERROR", row$cran_checks)'),
    "check ERROR not counted": (ERR, 'grepl("FAILURE", row$cran_checks)'),
    "check WARNING counted": (ERR, 'grepl("ERROR|FAILURE|WARNING", row$cran_checks)'),
    # the requirement grammar
    "no split at semicolons": ('chars %in% c(",", ";")', 'chars == ","'),
    "no split at commas": ('chars %in% c(",", ";")', 'chars == ";"'),
    "split ignores parentheses": ('chars %in% c(",", ";") & depth == 0', 'chars %in% c(",", ";")'),
    "optional drops the whole field": ("  items <- unlist(lapply(fields, split_top))\n  list(", "  items <- fields\n  list("),
    "optional items counted": ('items = items[!grepl("optional", items, ignore.case = TRUE)]', "items = items"),
    "optional matched in lower case only": ('!grepl("optional", items, ignore.case = TRUE)', '!grepl("optional", items)'),
    "own requirements never read": ("    if (!blank(row$system_requirements)) row$system_requirements,\n", ""),
    "repo's own requirements never read": (
        "    if (!blank(row$repo_system_requirements)) row$repo_system_requirements,\n", ""),
    "imports' requirements never read": ('    sub("^[^:]*: ?", "", brought)\n', "    character(0)\n"),
    "package name left on an import's requirement": ('    sub("^[^:]*: ?", "", brought)\n', "    brought\n"),
    "unfollowed imports not named": (PKGS, 'packages = sub(":.*$", "", brought)'),
    "brought packages not named": (PKGS, "packages = entries_of(row$deps_unresolved)"),
    "only the first entry kept": ("strsplit(as.character(x), dep_sep, fixed = TRUE)[[1]]",
                                   "strsplit(as.character(x), dep_sep, fixed = TRUE)[[1]][1]"),
    "bundled libraries rule out": ("intersect(needs_named(row), c(names(install_word), install_package))", "needs_named(row)"),
    # the clauses, each passed or blocked
    "no-source clause dropped": ('  if (!on_cran && !found) out <- c(out, "no public source read")\n', ""),
    "unread repo not marked": (
        '  if (!blank(row$repo_named) && !found) untested <- c(untested, "the repo could not be read")\n', ""),
    "unread licence passes": ('        untested <- c(untested, "licence")', "        " + N),
    "blank licence passes": (
        '      if (on_cran || yes(row$description_read)) {\n        out <- c(out, "no licence stated")',
        "      if (on_cran || yes(row$description_read)) {\n        " + N),
    "blank licence, DESCRIPTION read, untested": ("if (on_cran || yes(row$description_read)) {", "if (on_cran) {"),
    "licence None passes": (
        '    } else if (grepl("^none", licence, ignore.case = TRUE)) {\n      out <- c(out, "no licence stated")',
        '    } else if (grepl("^none", licence, ignore.case = TRUE)) {\n      ' + N),
    "restrictive licence passes": (
        '      out <- c(out, "licence bars commercial use or redistribution")', "      " + N),
    "bare licence file passes": (
        '      untested <- c(untested, "licence terms (only a licence file is named)")', "      " + N),
    "unread fork flags pass": ('      untested <- c(untested, "archived, fork or mirror")', "      " + N),
    "archived passes": ('      if (yes(row$archived)) out <- c(out, "archived")\n', ""),
    "mirror passes": (FORK, "(yes(row$fork) && !yes(row$cran_names_repo))"),
    "fork ignores what CRAN names": ("(yes(row$fork) && !yes(row$cran_names_repo))", "yes(row$fork)"),
    "fork never counts": (FORK, "yes(row$mirror)"),
    "fork passes when CRAN is silent": ("!yes(row$cran_names_repo)", "no(row$cran_names_repo)"),
    "missing CRAN checks pass": ('      untested <- c(untested, "CRAN checks")', "      " + N),
    "check error with a deadline passes": (
        '        out <- c(out, "CRAN check error with a fix-by deadline")', "        " + N),
    "check error with an unread deadline passes": ('        untested <- c(untested, "CRAN deadline")', "        " + N),
    "check error with no deadline counted": ("      } else if (!blank(row$cran_deadline)) {", "      } else {"),
    "a deadline alone counted": (
        "    } else if (" + ERR + ") {", "    } else if (" + ERR + " || !blank(row$cran_deadline)) {"),
    "whether the deadline was read ignored": ("      if (!yes(row$cran_deadline_read)) {", "      if (FALSE) {"),
    "an unread deadline taken for none": (
        "      if (!yes(row$cran_deadline_read)) {", "      if (no(row$cran_deadline_read)) {"),
    "unread commits pass": ('    } else {\n      untested <- c(untested, "unmaintained")\n    }\n  }\n\n  if (on_cran || found) {\n    if (blank(row$deps_installed))',
                            "    }\n  }\n\n  if (on_cran || found) {\n    if (blank(row$deps_installed))"),
    "unmaintained never fires": ('        out <- c(out, "unmaintained")', "        " + N),
    "one commit counts as none": ("as.integer(row$commits_people) == 0", "as.integer(row$commits_people) <= 1"),
    "an owner's unread repo ignored": ("} else if (!yes(row$owner_commits_read)) {", "} else if (FALSE) {"),
    "recent CRAN release ignored": (STALE, "TRUE"),
    "old CRAN release ignored": (STALE, "FALSE"),
    "24 months read as 20": (STALE, "as.Date(row$cran_published) < as_of - 600"),
    "24 months read as 26": (STALE, "as.Date(row$cran_published) < as_of - 790"),
    "24 months, a day early": (STALE, "as.Date(row$cran_published) < as_of - 729"),
    "24 months, a day late": (STALE, "as.Date(row$cran_published) < as_of - 731"),
    "repo behind CRAN treated as home": (HOME, "home <- found && (!on_cran || !yes(row$repo_behind_cran))"),
    "unread repo version treated as home": (
        "no(row$repo_behind_cran)", "(blank(row$repo_behind_cran) || no(row$repo_behind_cran))"),
    "our own never at home": (HOME, "home <- found && no(row$repo_behind_cran)"),
    "unread dependencies pass": ('      untested <- c(untested, "separate installs")', "      " + N),
    "separate installs never fire": (
        '      if (length(separate)) out <- c(out, paste("needs", paste(separate, collapse = " and ")))', "      " + N),
    "unfollowed import passes": ("      if (!blank(row$deps_unresolved)) {", "      if (FALSE) {"),
    "off-CRAN passes": ('  if (!on_cran && !ours) out <- c(out, "not on CRAN")', "  " + N),
    "our own ruled out for being off CRAN": ("  if (!on_cran && !ours) out", "  if (!on_cran) out"),
    "FALSE read as blank": ('identical(as.character(x), "")', 'identical(as.character(x), "") || isFALSE(x)'),
    "no() true of anything not yes": ("no <- function(x) !blank(x) && isFALSE(as.logical(x))", "no <- function(x) !yes(x)"),
    # the function that writes the columns
    "columns: out and untested swapped": (
        'tab$rule_out[judged] <- vapply(res, `[[`, character(1), "out")\n  tab$rule_untested[judged] <- vapply(res, `[[`, character(1), "untested")',
        'tab$rule_out[judged] <- vapply(res, `[[`, character(1), "untested")\n  tab$rule_untested[judged] <- vapply(res, `[[`, character(1), "out")'),
    "columns: untested always empty": (
        'tab$rule_untested[judged] <- vapply(res, `[[`, character(1), "untested")', 'tab$rule_untested[judged] <- ""'),
    "columns: out reversed": (
        'tab$rule_out[judged] <- vapply(res, `[[`, character(1), "out")',
        'tab$rule_out[judged] <- rev(vapply(res, `[[`, character(1), "out"))'),
    "columns: rule taken from the wrong rows": (
        "res <- lapply(which(judged), function(i) rule_apply(as.list(tab[i, , drop = FALSE]), as_of))",
        "res <- lapply(seq_len(sum(judged)), function(i) rule_apply(as.list(tab[i, , drop = FALSE]), as_of))"),
    "columns: needs taken from the wrong rows": (
        NEEDS_COL, NEEDS_COL.replace("vapply(which(judged)", "vapply(seq_len(sum(judged))")),
    "columns: bundled labels dropped from needs": (
        NEEDS_COL, NEEDS_COL.replace("needs_named(as.list(tab[i, , drop = FALSE]))",
                                     "setdiff(needs_named(as.list(tab[i, , drop = FALSE])), names(bundled_word))")),
    "licence asked of a candidate with no source read": (
        "  if (on_cran || found) {\n    licence <- ", "  if (TRUE) {\n    licence <- "),
    "separate installs asked of a candidate with no source read": (
        "  if (on_cran || found) {\n    if (blank(row$deps_installed)) {",
        "  if (TRUE) {\n    if (blank(row$deps_installed)) {"),
    "columns: a different date passed on": (
        "function(i) rule_apply(as.list(tab[i, , drop = FALSE]), as_of))",
        "function(i) rule_apply(as.list(tab[i, , drop = FALSE]), as_of - 400))"),
}

# Equivalent: wrong-looking changes that alter no answer the scripts can write, so no check
# could notice them. Listed so nobody adds them above and reads the miss as a gap.
#   - the order in which clauses are joined into `rule_out` or `rule_untested`;
#   - blank() without its "" test: read.csv(na.strings = "") never yields "";
#   - `dep_sep` changed in the rule file alone: the check builds its entries with the same value.

src = open(RULE).read()
chk = open(CHECK).read()
start = chk.index("again <- rule_columns(tab, as_of)")
end = chk.index("# ---- 2. what each failed read")
chk = chk[:start] + chk[end:]


def run(rule_text):
    with tempfile.TemporaryDirectory() as d:
        for sub in ("data-raw", "research"):
            shutil.copytree(sub, f"{d}/{sub}", ignore=shutil.ignore_patterns("logs"))
        open(f"{d}/{RULE}", "w").write(rule_text)
        open(f"{d}/{CHECK}", "w").write(chk)
        return subprocess.run(["Rscript", CHECK], cwd=d, capture_output=True, text=True)


plain = run(src)
if plain.returncode != 0:
    sys.exit("the check fails on the unmodified rule, so nothing can be learned:\n" + plain.stderr[-400:])
missed = []
for name, (old, new) in MUTATIONS.items():
    if src.count(old) != 1:
        sys.exit(f"'{name}': its text is found {src.count(old)} times in {RULE}, not once. Fix the entry.")
    if run(src.replace(old, new)).returncode == 0:
        missed.append(name)
print(f"{len(MUTATIONS) - len(missed)} of {len(MUTATIONS)} restored defects noticed by {CHECK} without its part 1")
for name in missed:
    print("  not noticed:", name)
sys.exit(1 if missed else 0)
