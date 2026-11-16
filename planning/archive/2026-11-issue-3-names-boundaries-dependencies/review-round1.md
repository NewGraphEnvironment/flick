# Code-check round 1 (branch review, 2026-11-16 UTC)

Reviewed `git diff a1d3455...HEAD` (3,193 lines, 24 files) at `4fbbab6`. Every probe that
changed a file ran in a detached worktree of `HEAD`, removed afterwards; the checkout was not
touched. Nothing was installed and `dependencies_measure.R` and `dependencies_fail_check.R`
were not run.

## Checklist read

- `code-check-python.md`: in full (8 headings).
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows skipped), and in
  full "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered
  dispatch makes severity ordering load-bearing, and nothing enforces it", "An assertion that
  matches an interpolated value cannot see the claim around it", "Process Visibility",
  "Secrets in Committed Files". 18 of 38 headings not read.
- `code-check-r.md`: 26 of 121 headings read in full: "A URL handed to a reader goes through
  R's 60 s connection timeout", "A `data-raw/` script must load the source tree, not the
  installed package", "`$` on a list partial-matches, so a longer sibling key answers for a
  missing one", "`nzchar(NA)` is TRUE", "`paste()` with a zero-length argument returns length
  ONE, not zero", "`strsplit()` drops a trailing empty field", "Under `R CMD check`, tests run
  from a temp dir against the INSTALLED package", "CSV whitespace", "`system2(stdout = TRUE)`
  warns on a non-zero exit", "`[[` on a named ATOMIC vector with an absent key", "`data.frame()`
  recycles a scalar against a zero-length column", "`match()` treats NA as a matchable VALUE",
  "A `skip_if_not()` skips only its own `test_that()` block", "Tests that silently do not run",
  "A `pkg::` call in a test", "`package_version()` errors on a pre-release version string",
  "`ifelse()` with an all-NA test", "`tempfile()` lives in the session tempdir", "`c(name = x)`
  keeps `x`'s own name", "`read.delim()` quotes by default", "`tryCatch()` nests its handlers",
  "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "Rscript reads a
  script as it runs", "`unlist()` prefixes a `split()` group's name", "Cross-function
  consistency for label/string normalization", "`sort()` and `order()` collate by
  `LC_COLLATE`". 95 not read.
- `code-check-shell.md`: "Paths" read in full; 70 of 71 not read (the diff holds no shell).
- `code-check-spatial.md`: none read (0 of 94): the diff holds no spatial code.

## Findings

- **[severity: bug]** `research/dependencies.md:289`, `:292` (and `:293`) — "Breaking changes,
  read by hand" says "exiftoolr, digest, cli, tibble: none marked" and "fs: one, in 1.3.0".
  The NEWS files of those packages mark more. Read from the `NEWS.md` shipped with the same
  releases the survey measured (tibble 3.3.1, cli 3.6.6, fs 2.1.0, dplyr 1.2.1): tibble has a
  "Breaking changes" heading under 3.2.0, 3.1.7, 3.0.0 (two, one of them "Major breaking
  changes": subsetting and subset assignment became stricter), 2.0.0 and 1.1; cli under 3.2.0
  and 3.1.0; fs under 1.3.0, 1.2.0 and 1.1.0, so three and not one. dplyr's bullet gives 1.2.0
  only, where its NEWS also marks 1.1.0, 1.0.0, 0.8.1, 0.8.0 and earlier, while magick's bullet
  goes back to 1.3: the section does not say how far back it read. magick (1.3, 1.6) and chk
  (0.11.0) match their NEWS. It matters because tibble and cli are both marked "use" and the
  tibble 3.0.0 change is about the rows flick returns.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** `research/dependencies.md:43` — "The rule was fixed at #3's plan gate and
  committed before anything was measured." The branch's own record says otherwise on both
  halves. `planning/active/findings.md:116-131` and `planning/active/review-plan.md` (B2, G1,
  G6) record three clauses amended after the gate, and that `Perl` was added after the plan
  review read CRAN's `SystemRequirements` for exifr and exiftoolr, the two candidates the word
  then bars; `SystemRequirements` was then read for all 30 before the first run. exiftoolr is
  barred by that clause alone. What git does show is narrower and true: the rule file last
  changed in `a023aa9`, before the commit that first adds `research/dependencies.csv`
  (`bfc8e0e`), and the consequence the clause enforces was written at the gate. The sentence
  should say that.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** `research/boundary.md:107` — the `resize_batch` row says "failures are not
  reported". fpr's code does the opposite: `fpr_photo_resize_batch()` maps
  `fpr_photo_resize_convert()` over the files with no handler, so the first file that cannot be
  read or written raises and stops the batch, with the earlier copies already on disk. What the
  old code lacks is a result per file, and the files after the failure are never tried. The
  "case a test must cover" for the redesign follows from which of the two it is.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** `research/dependencies.md:245` — "janitor installs 24 packages for the one
  function the old code calls". fpr's photo code calls two: `janitor::clean_names()` in
  `fpr_photo_remove_dupes()` (`R/photo.R:597`) and `janitor::make_clean_names()` five times in
  `fpr_photo_rename()` (`R/fpr_photo_rename.R:68-76`).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data-raw/dependencies_tables.py:27` with `:84` and `:88` — the tables
  are read from `DEPENDENCIES_CSV` when it is set, but the guard "the rule columns in the CSV
  must be the current rule's" runs `dependencies_rule_check.R`, which always reads
  `research/dependencies.csv`. Without `--rows` the two can be different files, and then the
  "use" guard at line 88 trusts `rule_out` cells nothing recomputed. Shown in a worktree: a
  copy of the CSV with exiftoolr's `rule_out` emptied, exiftoolr's verdict set to "use", and
  `DEPENDENCIES_CSV` naming the copy: exit 0, "rewrote 9 tables", and the document's exiftoolr
  row read "nothing | use (provisional)". Refusing `DEPENDENCIES_CSV` without `--rows`, or
  handing the same path to the check, closes it.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data-raw/dependencies_fail_check.R:48-51` and `:110` — the check that
  the tables print a failed read asks only whether the string appears in any cell of any of the
  three rows, and six reads share the one string "not read". A read that fills two cells is
  therefore not held per cell. Shown offline: with the DESCRIPTION failure modelled for crate
  and the table script changed to print an unread licence as "none stated" (a failed read
  written as an absence, the defect the check exists for), the row still holds "not read" in
  its "packages it installs" cell, so line 110 passes. The same goes for the tree read (test
  files, and "compiled: not read"), and a real failure of another read during the run (Codecov
  answered HTTP 500 twice in the first measuring run) supplies the string for any of the six.
  Naming the cell each read fills, and requiring the string in that cell of each row the read
  touched, would hold it.
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: fragile]** `data-raw/dependencies_measure.R:409-411` against `:218` and `:393` —
  the owner is taken from two places. Sweeps are grouped by the owner GitHub answers with
  (`meta$owner$login`, kept after a rename or transfer, as the comment at the repo read says),
  and `owner_commits_read` groups rows by the owner in the name as given (`repo_named`). For a
  repo that CRAN or the candidate list still names under its old owner, a failed commits read
  marks only the old owner's rows, so the new owner's other candidates keep
  `owner_commits_read = TRUE` and the unmaintained clause reads their counts as tested. No row
  of this CSV is affected (every `repo` equals its `repo_named`).
  - **Rule:** code-check.md "One fact derived twice"

- **[severity: fragile]** `data-raw/dependencies_rule.R:16` — `Perl = "\\bperl\\b"` needs a
  non-word character after the word, so a requirement spelled `Perl5` or `perl5` passes the
  separate-install clause clean (probe on the exif base row: `out = ""`, `needs = ""`), where
  `perl (>= 5.8.0)` and `libimage-exiftool-perl` are caught. The Python pattern takes trailing
  digits for exactly this reason, and the mutation table treats losing them as a defect
  ("Python must stand alone (python3 missed)"); Perl has no such known answer. No candidate in
  this CSV states it that way (both state `Perl`).
  - **Rule:** none

- **[severity: fragile]** `research/dependencies.md:73-74`, `:182`, `:185`;
  `planning/active/findings.md:160-162`; `planning/active/task_plan.md:196` — numbers stated as
  measured that no committed script or log produces, so they could not be checked here and the
  next run cannot re-derive them: "68 of the 116 had an ERROR or FAILURE, 48 had neither, and
  555 packages had an ERROR or FAILURE with no date" (the measuring log prints only "116 of
  25784"), "27 share one date", "each takes under 0.2 s for the 50 MB", and that secretbase
  gives the same SHA-256 string (the check named beside it lists base R, digest, openssl and
  cli). The 48 is the figure the open question to the owner rests on. Not contradicted by
  anything read; unproduced.
  - **Rule:** none

## Checked and holding

- **Rule check:** `Rscript data-raw/dependencies_rule_check.R` passes, 84 of 84 known answers,
  27 of 30 rows clean and each changed in turn as expected.
- **Mutation table:** 99 entries, no duplicate key in the dict literal, each text found once.
  Run one at a time with stderr kept: all 99 stop on a named assertion (71 on "the rule gives a
  wrong answer", 28 on "the rule mishandles a failed read"), none on a parse or run-time error.
- **Table script:** re-run in a worktree it rewrites `research/dependencies.md` to the same
  bytes. Its three guards fire on known-bad input: a role changed in the CSV ("roles out of
  step"), a repository marked private ("a repo that is not public was read"), and a "use"
  verdict for exiftoolr ("marked 'use' but ruled out of use").
- **Tests:** `devtools::test()` in a worktree: `FAIL 0 | WARN 0 | SKIP 0 | PASS 6`. The pkgdown
  selector test skips in a built package, as its comment says.
- **CRAN status words:** base R's own `summarize_CRAN_check_status()` uses OK, NOTE, WARNING,
  ERROR, FAILURE, the five levels the measuring script counts; every row's counts sum to its
  `cran_flavors`.
- **The CSV against the prose:** 37 rows, 61 columns, 28 on CRAN, 30 repositories read and all
  public, no deadline on any candidate, 3 rows ruled out and none untested; the eight GPL or
  LGPL candidates, the five with an ERROR and no date, imager's fork, and every per-package
  number quoted in `research/dependencies.md` match their cells. The two runs differ in 2 of
  2,257 cells (`coverage_read` for fastpng and imager), compared cell by cell from git.
- **crate:** its `DESCRIPTION` on the default branch imports chk, cli, digest, dplyr, fs,
  tibble and tidyr directly, so "installing crate already installs the other six" holds; it
  calls `digest::digest(path, algo = "sha256", file = TRUE)`; 15 exports; 0.16.0's NEWS marks
  the `crt_receipt_write()` change as breaking.
- **Boundary:** fpr exports 22 `fpr_photo_*` functions and the table accounts for all 22 (16
  with a caller, 6 with none); the four photo files are unchanged between the cited commit and
  fpr's default branch. The registry has 60 rows, 31 tools, 26 public and 5 private, and every
  active public tool is in the table; the export counts of the 18 packages named singly match.
  Apart from the `resize_batch` row above, each "assumed or got wrong" cell was read against
  fpr's code and holds.
- **Public text:** the organisation's 76 private repository names, matched as whole words
  against the 23 changed files other than `CLAUDE.md` and the bodies of #3 to #8, and the
  nearest neighbours' names and function prefixes again as substrings against those and the
  branch's commit messages: no hit other than "camera-trap". No absolute path, user
  name, host, project name or foreign issue reference in the files, logs or CSV. #4 to #8
  resolve to the five family issues.
- **A note on the two measuring logs:** the second run's log shows 19 core requests used where
  the first shows 199. The `gh` package revalidates from its on-disk HTTP cache, and a `304`
  does not count against the limit, so the second run still asked GitHub about every read.
