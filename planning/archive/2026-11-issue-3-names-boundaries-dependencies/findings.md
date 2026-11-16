# Findings — Function names, families and boundaries, and a survey of the packages flick could build on (#3)

## Issue context

**If we do it:** every flick function gets a name and a home from one agreed scheme, and each dependency is taken because it was measured against the alternatives, including writing our own. **If we never do:** the function issues start one at a time, each picking its own names, its own idea of where flick stops, and whichever image or EXIF package its author knows; fpr's photo functions move over as they are, with their hard-coded assumptions, names and dependencies.

## Problem

flick is scaffolded (#1) and has no functions. Nothing says how its functions are named or grouped, where flick stops and its neighbours start, or how candidate packages are chosen. These three are settled before any function is written.

flick is a full refactor, not a port (owner, 2026-11-15). What the code below does is the specification of the jobs flick must cover; how it does them is not carried over. Each job is redesigned to be abstract (no fixed project, folder layout, view list or camera), robust (it says what it could not do instead of failing silently or guessing) and flexible (arguments with defaults where the old code hard-coded a value), and is tested against the cases that broke the old code.

The jobs, as the existing code shows them:

- **fpr's photo functions.** Of the `fpr_photo_*` functions fpr exports, 12 are in use, and their jobs are flick's: eight are called directly (`pull_by_str`, `qa`, `qa_df`, `qa_missing_all`, `remove_dupes`, `rename`, `resize_batch`, `resize_convert`) and four are referenced only by name (`amalg_cv`, `document_all`, `folders`, `paths_to_copy`). The rest are unused. Required views and tile count, fixed in fpr, are an example of what becomes an argument.
- **Photo matching in field-data scripts.** Scripts that match a form's photo references to the files on disk do it by lowercased file name, which a resized copy sharing an original's name defeats. A checksum is what separates them.

## Proposed Solution

### 1. Names and families

- **Prefix `flk_`**, word order `flk_<family>_<detail>`, unless this issue finds a reason not to.
- **Families** follow what happens to a set of photos. Candidates to settle at the plan gate: index (read files and their metadata into rows), check (missing views, duplicates, unreadable files), organise (rename, sort into folders), derive (resized and converted copies), and document (sheets and amalgamated images for reports). Each gets a name stem, a `reference:` section in `_pkgdown.yml`, and a place in an `flk_families` vector that a test holds every export to.
- **Every inherited job is mapped** to the family and the redesigned function that covers it, or to a reason flick does not do it, together with what the old code got wrong or assumed.

### 2. The boundary: one subject

flick works on photos already on disk and their metadata, and nothing else.

- **In:** files on disk. Fetching them is bag's, whatever the source: a camera card, a phone, an online camera-trap database.
- **Storage is not flick's.** Where originals and resized copies live, and the store that holds them, belong to a separate package; flick holds no store.
- **Interface:** rows for a photo table registered in crate (record id, site, view, path, checksum, time, GPS, size), keyed by checksum plus path or store key. Decide what flick needs that schema to carry before it is registered.
- **Out:** rows, files written where the caller says, and checks that report what is wrong. Never formatted tables or report prose.
- **Detections:** a package that models detections takes the records made from camera images; the images and their metadata stay flick's.
- Check the neighbouring packages for anything flick would repeat or contradict.

### 3. The dependency survey: use, wrap, or build our own

Measure each candidate for activity (commits by people, releases, how quickly issues get answered, whether the repo is the package's real home, reverse dependencies), build quality (CRAN check results across platforms, tests, system dependencies, breaking changes) and licence. Write the rule that bars a candidate before reading the measurements, and keep the measuring script in `data-raw/` so the survey can be run again.

Candidates, as a start:

- **Metadata:** exifr (reads through ExifTool, which needs Perl), exiftoolr, and reading EXIF ourselves.
- **Images:** magick (ImageMagick as a system dependency) and its alternatives for resizing and converting.
- **Checksums:** digest, openssl.
- **Camera-trap media:** camtrapdp and the Camtrap DP media table, where flick's rows and a camera-trap package's could share a shape.
- **Ours:** crate, bag.

**Output:** `research/boundary.md` and `research/dependencies.md` (with `research/README.md`), the naming and boundary decisions above the marker in `CLAUDE.md`, and one function issue per family, each saying what it waits on. Settled at this issue's plan gate.

Relates to #1

## Who calls fpr's photo functions (2026-11-16)

Counted by `data-raw/callers_count.py`; its log under `data-raw/logs/callers_count/` holds the
numbers, and `research/boundary.md` quotes it. The method is in the script's header.

- 16 of 22 exports have a caller; the log names the six that have none.
- The issue's "12 in use: eight called, four named" was taken by searching for `name(`. Its
  four "named" are passed to `purrr::map()`. Four it left out as unused (`rotate`,
  `sort_metadat`, `sort_plan`, `time_prep`) are called in repositories named for 2021 to
  2023; the log has the counts.
- The first count here was taken by an unsaved one-off search. A reviewer asked for a committed
  producer, and the script's counts replace it; the two differ in most rows, and the first
  should not be used.
- GitHub's code search named two repositories that mention these functions and are not cloned
  where the script ran. They are not in the count.

## The neighbours (2026-11-16)

- The registry at its `origin/main` has 60 rows, 31 of them tools (26 public, 5 private).
  Exports were read from each `NAMESPACE` through the API; none failed to read. Nine have no
  `NAMESPACE` (not packages).
- Word matches read and dismissed: a network walk whose name ends `md5`; a camera model for
  air photos; `files`, `shape`, `share` inside longer names.
- Real overlap, both in private repositories: a function that reports photo references and
  files in both directions from a listing (so flick writes no matcher), and a function that
  removes a photo's metadata through ExifTool (the job comes to flick's `derive`).
- Camtrap DP media table read from the standard's repository at tag 1.0.2: 11 fields, key
  `mediaID`, no checksum.

## The survey scripts, as adapted (2026-11-16)

Copied from the sibling package's default branch at its commit of 2026-11-16T00:32Z. No line
counts are given: the copy they would be measured against is not in this repository, so
nothing committed could reproduce them, and the scripts kept changing through the review.
Counts were written here twice and were wrong twice: first as figures that were never
measured (the command printed 0 for every file; Errors Encountered), then as figures measured
in the same commit that went on to change one of the files. What differs is described below
and in `research/dependencies.md`.

- **Every script:** the header names this issue and says where the script was adapted from.
- **Measure:** two columns, `cran_deadline_read` and `cran_deadline`, from the `Deadline`
  field of CRAN's package database.
- **Rule:** the CRAN clause fires on an ERROR or FAILURE only where a deadline is set; with
  the field unread it is untested (`CRAN deadline`). Both columns join `rule_inputs`.
- **Rule check:** eleven known answers for the clause in place of three, covering an error
  with and without a deadline, a deadline with no error, and the field unread or unknown.
- **Mutation table:** the entry for "check error passes" follows the new text, and five
  entries are added for the new branches.
- **Forced-failure check:** its three candidates are `digest`, `exifr` and `crate`, and its
  same-owner group is `fs`, `rlang` and `cli`. The originals were that package's candidates.
- **Not changed:** the words the rule matches for a separate install (JAGS, Stan, ExifTool,
  Python) and the role name `our own`, which the rule reads.

Candidates: 30 packages and 7 "build our own" rows in 8 roles. `rows` and `checks and
messages` are added to the plan's roles to hold what fpr's photo functions import. From a
search of CRAN titles and descriptions per role: `exif`, `jpeg`, `png`, `fastpng`,
`secretbase`, `camtrapR`, `R2camtrapdp`. `xxhashlite` was found and left out: it cannot
compute SHA-256. `tools::sha256sum()` is in base R from 4.5.0, so base R is a real "build"
row for checksums.

## The rule, amended before any measuring run (2026-11-16)

The plan review read CRAN's `SystemRequirements` for two candidates and found the copied rule
had no word for what they state (`Perl`), so the clause the plan said was known in advance
(a package that needs ExifTool can be wrapped, not imported) would have passed both. Three
amendments, committed before the first measuring run:

- `Perl` is an install word: Windows does not come with it.
- Off CRAN, a repository that is not public is "no public source read", and one whose
  visibility was not read is untested. The copied rule asked only whether the reader's token
  could open the repository.
- The deadline field counts as read only when some package carries a deadline.

`SystemRequirements` was then read for all 30 candidates, to see what else the rule has no word
for: `libjpeg`, `libpng`, `OpenSSL`, `libuv`, `fftw3`, `libtiff`, `X11`, `libarmadillo` and
zoneinfo. The rule check's new part 5 lists these after each run. None was added to the rule:
they are classed by hand in `research/dependencies.md`.

## First measuring run (2026-11-16, 03:47Z to 03:50Z)

- 37 rows, 61 columns; 28 of 30 packages on CRAN, all 30 with a public repository read. Two
  reads failed, both Codecov answering HTTP 500 (`fastpng`, `imager`): written as not read.
- CRAN's database: 116 of 25,784 packages carry a fix-by deadline; no candidate does.
- Ruled out of use: `exifr` (unmaintained; needs Perl), `exiftoolr` (needs Perl), `camtrapR`
  (needs ExifTool). No clause untested on any row.
- Five candidates have a check ERROR today and no deadline (`dplyr`, `purrr`, `stringr`,
  `rlang`, `cli`): the clause as copied would have barred all five.
- No candidate is on CRAN with no repository, which the known-answer check needs as a base
  row. The check now makes that row from its first base, with the columns a repository fills
  emptied, as the measuring script writes one (read from the script).
- Rule check: 84 of 84 known answers. Mutation table: 99 of 99 restored defects noticed.

## Second run, forced failures, hand check (2026-11-16)

- **Second run** (03:52Z to 03:55Z, into a scratch directory): 2 of 2,257 cells differ, both
  `coverage_read` going from FALSE to TRUE where Codecov had answered HTTP 500 the first time
  (`fastpng`, `imager`). No rule column moved. The second run's CSV and log replaced the
  first's as the record, since it read more; the first is in the branch's history.
- **Forced failures** (03:55Z to 03:59Z): 12 reads in the measuring script; each of the 10
  that fill a column was made to fail on every one of `digest`, `exifr` and `crate` it is made
  for (download counts are asked of CRAN only, so on two), and each row came out as modelled. With `fs`'s commits unread, `rlang` and `cli` went from "owner's repos all
  read" to not.
- **Hand check:** `exif`, `magick` and `digest` agree with their CRAN pages (version, date,
  licence, system requirements) and with GitHub (fork, archived, visibility, releases).
- **Deadlines across CRAN** on the day: 116 packages with one; 68 of them with an ERROR or
  FAILURE and 48 with neither; 555 packages with an ERROR or FAILURE and none. 27 share one
  date. First counted by hand; the measuring script now writes these to its log.
- **SHA-256:** base R (`tools::sha256sum()`, added in R 4.5.0 by R's NEWS), digest, openssl,
  secretbase and cli give the same 64 lower-case hex characters for a png and for 50 MB of seeded bytes
  (`data-raw/dependencies_checksums.R` and its log).
- **The rule changed once after the first measurement in a way that touches a clause:**
  `Perl5` counts as Perl (code-check round 1). The rule check recomputes the stored columns
  from the CSV on every run and they match, so no `rule_out` cell moved.

## Code check, round 1 (2026-11-16)

Nine findings, in `planning/active/review-round1.md`: four statements a source contradicts and
five weak spots in the scripts. All fixed; no verdict and no `rule_out` cell moved.

- **Third measuring run** (04:32Z to 04:35Z), with the owner fix and the deadline counts in
  the log: 0 of 2,257 cells differ from the second run's CSV.
- **Rule check** 86 of 86 known answers; **mutation table** 101 of 101, after `Perl5` was
  made to count as Perl.
- **The tightened forced-failure check** passes on the scripts as they are, and fails on a
  copy whose table script prints an unread licence as "none stated": `DESCRIPTION, crate:
  column 4 reads 'none stated', not 'not read'`. Before the fix that defect passed.
- **Breaking changes** were first read from the top 250 lines of each NEWS file, which is how
  "none marked" was written for tibble, cli and fs. The whole of each file was then searched.

## Code check, round 2 (2026-11-16)

Six findings, in `planning/active/review-round2.md`, five of them inside round 1's fixes. None
moves a verdict.

- The forced-failure check listed three cells for a failed repo read where six change off
  CRAN, so round 1's planted defect still passed one read over. It now lists all six and
  holds the complement: a cell not listed for a read must read as it did untouched.
- "secretbase was not installed" was written without looking; it is. The checksum script
  compares five ways now, and ends in an error unless all of them ran.
- A search for "breaking" is not a list of breaking changes: one hit in cli's NEWS is about a
  non-breaking space. Each hit was then read. tidyr, purrr and stringr were added to the read.
- Two statements in this file were false and are corrected above, one of them a set of line
  counts that were never measured.
- **The forced-failure check, run again** (04:56Z to 05:02Z, beside a second copy): passes
  with the complement held. Against a copy whose table script prints a licence as "none
  stated" when the repo itself was unread, it fails: `repo, crate: column 4 reads 'none
  stated', not 'not read'`.

## Code check, round 3 (2026-11-16)

Asked for the mechanism and an enumeration, in `planning/active/review-round3.md`.

- **Mechanism:** a statement and the thing it states are two artifacts written at different
  moments, and nothing runs the first against the second. A fix commit both moved the tree
  and wrote sentences about the tree, before the tree had stopped moving.
- **Enumeration A**, every checkable statement in the research files, the project part of
  `CLAUDE.md` and these planning files: 211, of which 190 held, 7 were contradicted and 14
  had no committed producer. **Enumeration B**, eight hand-written lists in the checks against
  what each must equal: all agree.
- **What was done with the 21:** the callers of each fpr function have a producer now
  (`data-raw/callers_count.py` and its log). Line counts against the copied scripts, how long
  a run takes, and how many clones and search hits there were are gone from the write-up. The
  rest were reworded. Round 4 found four of the rewordings wrong again; see below.
- **In the checks:** a cell holding two reads' results is held part by part, and against a
  copy whose table script prints coverage as "not read" whenever the tree was unread the
  check fails: `tree, digest: column 6 reads 'not read; not read', where part 1 should be
  'not read' and nothing else changed`. The check counts how many candidates each read failed
  on and its last line says so. Two rule conditions that had no mutation entry have one.
- **Order of work, changed for this round:** scripts first and committed, runs second, prose
  last, with each number copied from a log or filled in by a script.

## Code check, round 4 (2026-11-16)

Seven findings, in `planning/active/review-round4.md`, all inside round 3's fixes. None moves
a verdict.

- **The new callers script read a failed search as "no hit".** Clones whose `origin/HEAD` named
  a branch that no longer exists were counted as read and never searched. It now asks the
  remote for its default branch, reports a clone it cannot read, and stops on a failed search.
  It also no longer counts a name inside a quoted string, or outside an R chunk of an `.Rmd`
  file. The reviewer's independent recount and the corrected script agree.
- **The script now checks the document:** it stops when a callers cell in
  `research/boundary.md` differs from its count. It did, on nine functions, before the cells
  were filled in again from the log. (Round 5: it did not yet ask whether every function had
  a row. It does now.)
- **Four sentences round 3's fixes wrote were wrong again**, and were reworded.
- **One cell test passed only because of the candidate it ran on.** It now asks that the cell
  begin with the words, so a candidate that needs something more passes too.

## Code check, round 5, and how the review ended (2026-11-16)

Three findings, in `planning/active/review-round5.md`, all inside round 4's fixes. The
reviewer recounted the callers by two methods of its own and both agree with the log for all
22 functions; it found no stale count in any tracked file or in issues #3 to #8.

- **The document check did not ask whether it had found every function.** With a row deleted,
  or with every row renamed and every count wrong, it said "agrees". It now requires each of
  fpr's 22 photo functions in exactly one row with its count, and prints how many it compared.
- **Two sentences** (that the scripts' history is the record of what differs from the copy;
  that four reworded sentences were each shorter) were false and are deleted.

Findings by round: 9, 6, 9, 7, 3. Rounds 2 to 5 each found defects inside the previous
round's fixes, and none moved a verdict or a `rule_out` cell. The loop ended on an
enumeration, not on a quiet round: the last fix adds one guard and no new claim about the
tree, and the guard was run against six planted faults in a copy.

| planted in `research/boundary.md` | the script's answer |
|---|---|
| nothing | `agrees with this count: 22 functions compared`, exit 0 |
| the row for `rotate` deleted | `fpr_photo_rotate: named in 0 rows of the table, not one`, exit 1 |
| every row renamed to full names, every count 99, 99 | each function `named in 0 rows`, exit 1 |
| one count changed (`qa_df` 9, 34 to 9, 35) | `the document says '9, 35', the count is '9, 34'`, exit 1 |
| the row for `rotate` given twice | `named in 2 rows of the table, not one`, exit 1 |
| the grouped row's count changed (6, 6 to 5, 5) | three functions, `the document says '5, 5', the count is '6, 6'`, exit 1 |

Run from another directory the script stops with an error before it reaches the check. No
reviewer has read this last fix; the table above is what stands in for one.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `ModuleNotFoundError: No module named 'yaml'` reading the registry in Python | Parsed the rows with a regular expression; the survey scripts must not assume PyYAML |
| `pick_row(...)`: `any(keep) is not TRUE` in the rule check | No candidate is on CRAN without a repository; the base row is built instead |
| `diff a b \| grep -c '^[<>]'` printed 0 for files that differ | `diff` is a shell function in this profile, with other output; use `git diff --no-index --numstat` or `cmp`. The CLAUDE.md below-marker check was redone with `cmp` |
