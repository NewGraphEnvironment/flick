# Code-check round 2 (branch review, 2026-11-16 UTC)

Reviewed `git diff a1d3455...HEAD` (3,554 lines, 27 files) and, first, `git diff 4fbbab6..HEAD`
(597 lines: the fixes made after round 1). `HEAD` was `87be3f1`, one commit past the `d8308d9`
named in the brief; the fix diff covers both. Every probe that changed a file or wrote a log ran
in a detached worktree of `HEAD`, removed afterwards; the checkout was clean before and after.
Nothing was installed, nothing was timed, and `dependencies_measure.R` and
`dependencies_fail_check.R` were not run.

## Checklist read

- `code-check-python.md`: in full (8 headings).
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows skipped), and in
  full "A preview flag is only safe if it previews", "Documentation Staleness", "An ordered
  dispatch makes severity ordering load-bearing, and nothing enforces it", "An assertion that
  matches an interpolated value cannot see the claim around it". 20 of 38 headings not read.
- `code-check-r.md`: 12 of 121 headings read in full, chosen for what the fix code uses:
  "`system2(stdout = TRUE)` warns on a non-zero exit", "`strsplit()` drops a trailing empty
  field", "`on.exit()` at a script's top level never fires", "`tempfile()` lives in the session
  tempdir", "`match()` treats NA as a matchable VALUE", "`[[` on a named ATOMIC vector with an
  absent key", "`identical()` on two reader results tests the reader, not the file", "`paste()`
  with a zero-length argument returns length ONE", "`$` on a list partial-matches", "Cross-function
  consistency for label/string normalization", "Rscript reads a script as it runs", "`R CMD
  build` ships every top-level directory not in `.Rbuildignore`". 109 not read.
- `code-check-shell.md`: "Paths" read in full; 70 of 71 not read (the diff holds no shell).
- `code-check-spatial.md`: none read (0 of 94): the diff holds no spatial code.

## Findings

Six. Five sit inside what the round-1 fixes wrote; none moves a verdict or a `rule_out` cell.

- **[severity: fragile]** `data-raw/dependencies_fail_check.R:53` (`shows$repo`) — the list of
  cells a failed repo read must show holds columns 5, 6 and 7 for every row, and stops there.
  For a candidate that is not on CRAN the same failure also changes column 3 (r-universe),
  column 4 (licence) and column 8 (packages it installs) to "not read", as the committed log
  shows for crate, and nothing holds those three. Columns 3 and 8 are reached anyway, because
  the r-universe and DESCRIPTION failures leave the same CSV state in the cells they key on.
  Column 4 is not: after a failed DESCRIPTION read `description_read` is `FALSE`, after a
  failed repo read it is empty, and `line()` in the table script decides the licence cell on
  that column. Shown offline in a worktree, with the two failures modelled from the CSV of
  record (the modelled rows match the committed log in columns 1 to 8) and the check's own
  `shows` and `cell_of` lifted from the script: with the licence line changed to
  `"not read" if r["description_read"] == "FALSE" else "none stated"`, a failed repo read
  prints crate's licence as "none stated" and both the repo and the DESCRIPTION assertions
  pass. That is the defect round 1 planted (an unread licence written as an absence), one
  read over. The other reads were walked row kind by row kind against `line()` and are
  complete, and no listed cell is one its read leaves alone: DESCRIPTION 4 and 8 off CRAN;
  commits 5; tree 6, and 8 off CRAN; issues 7; coverage 6; r-universe 3 off CRAN; downloads 3
  on CRAN; releases and tags none. What would close the class rather than the instance is to
  hold the complement too: every cell in columns 2 to 8 that differs from the untouched run
  must be one listed for that read. (inside a round-1 fix: yes)
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** `research/dependencies.md:193-194` — "secretbase was not installed and
  was not compared." It was installed: `requireNamespace("secretbase")` is TRUE on the machine
  that wrote the log, version 1.2.1, in the library since 2026-04-22. It was not compared
  because `data-raw/dependencies_checksums.R` has no entry for it, so its log never says
  whether it was there. Probed on the logo: `secretbase::sha256(file = )` gives the same
  string as digest (`17fc2223...7fd3`), so the sentence round 1 asked a producer for holds;
  adding a fifth entry to `ways` would produce it. The version installed (1.2.1) is behind
  the one the survey measured on CRAN (1.3.1). (inside a round-1 fix: yes)
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: bug]** `research/dependencies.md:309` — "cli: 2.1.0, 3.1.0 and 3.2.0." cli's
  NEWS marks a breaking change under 3.1.0 and 3.2.0 only. The one line under 2.1.0 that says
  "breaking" is "Semantic cli functions now automatically replace Unicode non-breaking space
  characters". The rewrite searched each file for the word, and the word stood in for a
  maintainer calling a change breaking. Every other hit in the ten files was read and is a
  real one (fs 3 releases, tibble 5, dplyr 8, magick 2, chk 1, crate 1; exiftoolr's 124 lines
  and digest's 1,653 hold none). (inside a round-1 fix: yes)
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: bug]** `research/dependencies.md:295-296` — "For the packages marked use or
  wrap, each one's NEWS or ChangeLog was read". Thirteen candidates carry a verdict that
  starts "use" or "wrap", and the table script treats all thirteen as "use" in its guard. Ten
  were read. tidyr, purrr and stringr ("use when a function needs it") are not in the list,
  and the section does not say they were left out. The scope clause predates round 1; the
  sentence around it was rewritten by the fix, which added "the whole file, for every line".
  (inside a round-1 fix: yes, the sentence; the clause itself is older)
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** `data-raw/dependencies_checksums.R:57-62`, `:75`, with `:49` — the
  script ends "checksums agree" with exit 0 whenever two or more of its four ways are
  available and agree, and writes that to a log named `..._four-functions.txt` whatever the
  count. Run in a worktree with base R's function marked unavailable, as it is on any R
  before 4.5.0 (flick supports R 4.1 and up): "3 of 4 ways available", "all 3 agree",
  "checksums agree", exit 0, same file name. Base R is the member the write-up leans on ("it
  can replace digest later without changing a stored checksum"), and it is the one most
  likely to be absent. Only the log's first two lines say so. On this machine all four are
  present and the committed log reproduces to the character, both hashes included. Stopping
  unless every listed way ran, or naming the log by the count, would close it. (inside a
  round-1 fix: yes)
  - **Rule:** code-check.md "A guard that fails toward pass"

- **[severity: bug]** `planning/active/findings.md:166-168`, and `:90-92` — two statements in
  the findings log that the tree contradicts. (1) "No change to the rule after the first
  measurement ... The rule check changed once after it." The round-1 fix changed the rule
  (`Perl5` counts as Perl) and the rule check a second time (two known answers), and edited
  the two bullets directly above this one to their present state while leaving it. The
  section's own later entry and `research/dependencies.md` say the right thing. (2) "Lines
  that differ from that copy (`diff`, lines added or removed): measure 9, rule 11, rule check
  26, mutation table 15, forced-failure check 21." Against the copy of the sibling's scripts
  saved in the session's scratch directory three minutes before the first commit, the first
  commit's files differ by 11, 13, 27, 14 and 23 lines added or removed (9 and 11 are the
  additions alone for the first two), and at `HEAD` by 41, 30, 82, 24 and 60. I could not
  confirm that the saved copy is the commit the counts were taken from. (inside a round-1
  fix: (1) was made false by it; (2) no)
  - **Rule:** code-check.md "The probe is broken before the world is"

## Checked and holding

- **Rule check:** passes, 86 of 86 known answers, 27 of 30 rows clean and each changed in turn
  as expected; the stored `rule_out`, `rule_untested` and `needs_named` are what the rule as it
  now stands gives, so the `Perl5` change moved no cell.
- **Mutation table:** 101 entries, no duplicate key and no duplicate replacement, each text
  found once; `101 of 101` on a fresh run. The thirteen entries this branch added or changed
  (four for Perl, three for visibility and the public source, six for the deadline) were run
  one at a time with stderr kept: each stops on a named assertion, none on a parse or run-time
  error, and each replacement is a defect a known answer or a failed-read row names.
- **Table script:** re-run in a worktree it rewrites `research/dependencies.md` to the same
  bytes. With `DEPENDENCIES_CSV` set and no `--rows` it exits 1 before reading anything, also
  when the variable is set and empty; with `--rows` it prints and writes nothing.
- **Tests:** `devtools::test()` in a worktree: `FAIL 0 | WARN 0 | SKIP 0 | PASS 6`.
- **Checksums:** the script re-run in a worktree gives the committed log exactly.
- **Owner fix:** `row_owners` and `owner_ok` read with `[[`, drop missing owners before
  matching, and give an empty set for a row with no repository. The committed forced-failure
  log shows rlang and cli going from TRUE to FALSE with fs's commits unread. No row's `repo`
  differs from its `repo_named`. Ownership is not followed through a third row (old owner
  unread, a second row tying old to new, a third under new): inside the limit the comment
  states.
- **Deadline counts:** the measuring log prints 116, 68, 48, 555 and 27, and the write-up, the
  findings and the open question in the plan quote those. 68 and 48 sum to 116.
- **"The rule" paragraph:** the rule file's commits are the first add, the amendment and the
  `Perl5` fix; the amendment is the parent of the commit that first adds `dependencies.csv`.
  One nuance, not a finding: the untested outcome for an unread fix-by date is in the rule's
  first commit, and what the amendment commit changed is what counts as read (in the measuring
  script). Both came after the gate and before the first CSV, which is what the sentence says.
- **"What differs":** the sibling's copy has the three defects the section says it shares (the
  any-cell test in the forced-failure check, the unguarded `DEPENDENCIES_CSV`, the owner taken
  from the name as given).
- **The CSV against the prose not on round 1's list:** exif states no system requirement and
  has no NEWS file; crate has 16 releases; imager is the only fork and CRAN names it; no row is
  archived, a mirror or behind CRAN; the 30 repositories read are all public; no deadline on
  any row; 13 "use" or "wrap" verdicts and none ruled out or untested; the rule check's part 5
  lists nothing the "no word for" section leaves unclassed, and crate is the only "use" package
  bringing the clipboard requirement.
- **Boundary:** the `resize_batch` row matches fpr's code (no handler around the map, `recurse
  = FALSE`, the copy named for the original); janitor is called through two functions; fpr's
  photo files are at the cited commit. "What flick would contradict" was read against the
  store package's source: MD5 for its snapshot files, a source's own checksum passed through,
  and a documented note that file names carry local time while records are UTC. The photo
  table's columns and key are the same in `research/boundary.md` and the crate draft; the
  draft alone gives the offset a column name. The 11 Camtrap DP fields are split 5, 2 and 4.
- **CLAUDE.md above the marker:** #4 to #8 resolve to the five family issues in the order
  given; the files it names exist; nothing below the marker moved.
- **Public text:** the organisation's 76 private repository names as whole words, and the
  nearest neighbours' names and function prefixes as substrings, against the 26 changed files
  other than `CLAUDE.md` and against the branch's commit messages: no hit. No absolute path,
  host, user name or project name. Every package `research/boundary.md` names is outside the
  private list.

## Noted, below the bar

- `data-raw/logs/dependencies_measure/README.md:23-25`: the "Naming" line lists three log
  names; the checksum log, described in the paragraph above it, is a fourth.
- `research/dependencies.md:345`: the checksum script is the one command there without
  `TZ=UTC`, and it names its log by `Sys.Date()`; the committed log carries the UTC date.
