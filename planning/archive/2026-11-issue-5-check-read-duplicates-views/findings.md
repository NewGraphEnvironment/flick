# Findings — `flk_check_*`: report missing views, duplicates and unreadable files (#5)

## Issue context

**If we do it:** one call says what is wrong with a set of photos (a site with no photos, a missing or repeated view, two files with the same bytes, a file that cannot be read), as rows a caller can act on. **If we never do:** each report keeps its own checks, with six views written into the code, and duplicates go on being judged by the second they were taken in.

## Problem

flick's only functions so far are the `index` family (#4); #3 set the names and families. The checks it covers are done today by four fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_qa()`, `fpr_photo_qa_df()` and `fpr_photo_qa_missing_all()` report which views each site has. The six views are written out twice in the code, a name must end `_<view>.`, a site with no folder returns nothing, a repeated view is detected by a column having turned into a list, and a site id is turned into a number, so a site named with letters becomes `NA`.
- `fpr_photo_remove_dupes()` calls two photos the same when they were taken in the same second by the same camera at the same ISO, so a burst loses frames, and two identical files with different times are not found.

## Proposed Solution

The `check` family, `flk_check_<detail>()`. Each function takes the rows the `index` family returns and returns rows: one per problem, saying what it is and which files it concerns. Nothing is deleted, moved or printed.

- **Views:** which of the views a caller names are missing or repeated for each site. The views are an argument with no default list.
- **Duplicates:** files that share a SHA-256, and separately files that share a name with different bytes (an original and its resized copy).
- **Unreadable files:** a file whose metadata or bytes could not be read is a row, never an omission.

Tests, each on fixture files, that the old code fails:

- a site id that is not a number is reported under its own name;
- a site with no photos is a row;
- two different photos taken in the same second are not duplicates, and two identical files with different names are;
- a repeated view is a row that says which files repeat it.

## Waits on

- The `index` family (#4), whose rows these functions read.

Relates to #3


## What fpr's duplicate finder does on the test cases (measured 2026-11-17)

`fpr::fpr_photo_remove_dupes(dry_run = TRUE)` on temp copies of the fixtures:

- With no ISO tag on any file (the fixtures carry none) it errors: "Must group by variables
  found in `.data`. Column `iso` is not found." So it cannot run on a folder of photos that
  lack the tag at all.
- With `-ISO=100` written to the copies: the original `IMG_0001.JPG` and its resized copy, put
  in one folder, are returned as duplicates (2 rows), though their bytes differ. Two identical
  files in two folders are not found (0 rows): it groups by folder first.
- So the tests put the "one second, one camera" pair in one folder and the identical pair in
  two. The issue's "two identical files with different times" cannot be built: identical bytes
  carry one EXIF time. The folder is what the old code missed them by.

## Plan review

`review-plan.md` (Plan agent). Disposition:

| # | verdict | what was done |
|---|---|---|
| 1 | confirmed by the fpr probe above | the pair is put in one folder in the test |
| 2 | confirmed | the identical pair stays in two folders; comment says why |
| 3 | real | `flk_check_views()` paths: every path in `x` holding the bytes; documented and tested (Phase 3) |
| 4 | already handled | precedence unreadable > empty > not_a_photo > metadata, documented in `@return` |
| 5 | partly | required columns are `path` and `checksum` everywhere; the rest are used where present, documented |
| 6 | real | `key` lower case under `ignore_case`, documented; `view_unnamed` puts the view in `view` |
| 7 | real | identical non-photos are compared (documented); a name group lists every path (test added) |
| 8 | real | `no_view` code added (Phase 3) |
| 9 | real | a link whose checksum is not in `x` is a classed error (Phase 3) |
| 10 | real | `project` taken from the links; NA where there are none |
| 11 | real | `views`, `sites` character, no NA; duplicates refused; matched case-sensitively |
| 12 | real | site-id test asserts `site_empty` rows for `"07a"` and `"007"` |
| 13 | real | mutation recorded as "count paths, not checksums" |
| 14 | checked | the clean case is the `IMG_` files only, all JPEG read by flick; `metadata` detail compared to the index's text, not a literal |
| 15 | not hit | the lower-case copy goes to `site_b`, which has no `IMG_0001.JPG` |
| 16 | already | empty files are excluded by `size`, not the checksum |
| 17 | partly | the `rbind()` test lives in the duplicates file now (read + duplicates) and is extended in Phase 3; base `rbind` keeps the list column (test passes) |
| 18 | real | README strips the prefix (Phase 4) |

## Mutation checks (2026-11-17)

Each guard restored to its defect in a scratch worktree, its test file run
(`scratchpad/mut.R`, not committed); the count is failures plus errors.

| mutation | file | red |
|---|---|---|
| `views` given a default list | flk_check_views.R | 1 |
| site ids made numeric (fpr's `as.numeric`) | flk_check_views.R | 1 |
| a repeat counted by paths, not checksums | flk_check_views.R | 1 |
| missing-view rows given a path (`NA`) | check.R | 2 |
| empty files compared | flk_check_duplicates.R | 1 |
| rows with no checksum compared | flk_check_duplicates.R | 0, then 1 after the test below |
| `same_name` without differing bytes | flk_check_duplicates.R | 1 |
| fpr's rule: folder, time and camera, not bytes | flk_check_duplicates.R | 10 |
| `not_a_photo` takes precedence over `empty` | flk_check_read.R | 2 |
| rows with only a problem text dropped | flk_check_read.R | 1 |

The survivor: the only no-checksum test had both rows unreadable, so their name group held
one unique checksum (NA) either way. Added: an unreadable file sharing a name with a readable
one gives no row; with the guard removed it is a `same_name` row.

## Code-check rounds

| Round | Findings | Fixed | Accepted | Inside previous fix? |
|-------|----------|-------|----------|----------------------|
| 1 | 2 | 2 | 0 | — |
| 2 | 2 | 2 | 0 | y (both) |
| 3 | 2 | 2 | 0 | y (both, inside round 1's file-system read and round 2's drop rule) |
| 4 | 3 | 3 (1 by fix, 2 by removing the disk read) | 0 | y (1 and 2, inside the file-system read) |
| 5 | 3 (+1 noted) | 4 | 0 | y (1, inside the rows-only rewrite) |

Round 1 (`review-round1.md`):
1. A link to a file, or a folder listed twice, read as copies ("2 files have the same
   bytes" for one file). Reproduced. `flk_check_duplicates()` now counts files by device and
   inode (`fs::file_info(follow = TRUE)`), and paths reaching one file are a `same_file` row,
   reported rather than hidden. A path that no longer exists is a file of its own. Tests: a
   link, a link beside a real copy, a folder listed twice, a missing path; red with the file
   identity disabled (4 failed, 1 error).
2. The "one photo at two paths at one view" test could not reach `flk_check_views()`'s
   `unique()`, because `flk_index_link()` de-duplicates first. Reproduced (13 blocks green with
   it removed). The test now also passes two link rows for one photo (two form records); red
   with the `unique()` removed.

Round 2 (`review-round2.md`), both inside round 1's fix:
1. A path that no longer exists was counted as a file, so a stale row beside the moved file
   read "2 files have the same bytes" (reproduced). Decided (agent, check behaviour, not
   stored data): in a group where any path exists, a gone path is no copy: it is left out of
   `paths` and counted in `detail` ("1 other path listed no longer exists"); where no path
   exists on this machine, paths stand for files as before. Red with the rule removed (3).
2. The `same_name` sentence still counted paths ("3 files" for 2; reproduced). Now every
   count and path list comes from one `members()` rule. Red with paths counted (1).

### Enumeration (mechanism: a count or list of "files" taken from path strings)

Every count and every sentence naming files, photos or paths in the family
(`grep -n -E 'sprintf\(|"[^"]*(file|photo|path)[^"]*"'` over `R/flk_check_*.R`, plus the
row-count claims in roxygen, README and NEWS):

| place | counts | verdict |
|---|---|---|
| duplicates `same_bytes` detail and `paths` | files via `members()`, gone paths left out | correct (round 2) |
| duplicates `same_file` detail | distinct paths in a group all on this machine | correct: paths are what it counts |
| duplicates `same_name` detail and `paths` | files and checksums via `members()` | correct (round 2) |
| views `no_site`, `no_view`, `view_repeated` | distinct checksums, called photos | correct: a photo is its bytes (the index's link contract) |
| views `paths` | every path in `x` holding the bytes | accepted contract, documented |
| read: "one row per file not fully read" | rows of `x` | wrong: a folder listed twice gave 10 rows for 5 files (probe). Wording fixed to one row per row of `x`, pointing to `same_file` |
| README, NEWS: "one row per problem, with the files it concerns" | rows per problem | correct |

Nothing else counts files.

Round 3 (`review-round3.md`). Mechanism named by the reviewer: rounds 1 and 2 broke one
assumption, "a path string in `x` is a file", in both directions; the fixes read the file
system now through strings read at index time, from a possibly different working directory.
1. Relative paths checked from another working directory read as gone, so round 2's rule
   dropped a real copy, or omitted the duplicate altogether (reproduced with the reviewer's
   probe). **Round 2's decision is reversed** (agent): the check cannot tell gone from not
   found from here, so a path not found is counted as a file of its own, kept in `paths`, and
   the detail says how many were counted that way. A silent omission is worse than an
   over-count that says what it could not see. Tests: a moved file beside its stale row; one
   row set checked from two working directories gives the same paths.
2. fs returns `inode` as a double; ids at or above 2^53 lose low bits, so two files could share
   an id (reasoned for NTFS, precision loss measured by the reviewer). Ids are used only
   where a double holds them exactly; above that the resolved real path is the id. A
   `same_file` group must hold one checksum. Both tests mock `fs::file_info()`; each goes red
   with its guard removed (2 and 1), which also shows the mocks take effect.

While checking README output again: its check example ran on `x$path` already shortened to
paths relative to the fixtures, from another working directory, so the `same_name` detail
gained "counting 2 paths not found from here", hidden by the table's truncation. The README
now re-reads `x` and shortens only for display. Same mechanism, found in my own example.

### Enumeration 2 (mechanism: a path from `x` read against the file system now)

`grep -n -E "fs::|file\.(exists|info|access)|normalizePath|dir\.exists|getwd|setwd"` over
`R/check.R R/flk_check_*.R`, and every path rewrite before a check in examples, README and
tests:

| place | verdict |
|---|---|
| `flk_check_duplicates.R:85` `fs::file_info()` | the one read; every path passes through it; a path not found is counted and named in `detail` |
| `flk_check_duplicates.R:90` `normalizePath()` | only for found paths whose ids a double cannot hold |
| `flk_check_read()`, `flk_check_views()` | read no file system; depend on `x` alone |
| roxygen example `flk_check_duplicates.R:55` | shortens after the check, for display |
| README index example (`x$path <- sub(...)`) and check example | check example re-reads `x` first (fixed) |

Round 4 (`review-round4.md`), all reproduced with the reviewer's probes (`scratchpad/r4/`):
1. A path found now at a different file than the one indexed (same layout, `b/IMG.jpg` now a
   link to `a/IMG.jpg`) takes that file's identity: a real name clash gives 0 rows, and with a
   third photo the sentence reads "2 files ..., with 3 different checksums".
2. The reverse: two indexed copies, one path now a link to the other, give `same_file` only,
   and the duplicate is relabelled. Checksums and sizes agree, so no guard on `x` can see it.
3. A blank checksum, site or view (a CSV round trip writes NA as "") was read as a value: blank
   checksums formed one `same_bytes` group and `flk_check_read()` reported none as unreadable.
   **Fixed:** `check_text()` in `R/check.R` reads a blank as missing, used for `checksum`,
   `media_type`, `problem`, `site` and `view` across the family; tests red before the fix
   (read 2, duplicates 1, views 2).

Mechanism of 1 and 2, and of rounds 2 and 3: one fact derived twice. Which file a path is,
is read from `x` (a snapshot, from the index's directory and machine) and again from the disk
now, from wherever the check runs, and nothing can make the two agree in every case: case 2
is undetectable. Rounds 2 to 4 each found a defect inside the previous fix to this read. The
fork went to the owner (below) instead of a fifth guard.

### Owner decision after round 4 (2026-11-17): rows only

Asked whether the duplicate check should keep reading the disk or read the rows only; the
owner chose **rows only**. `flk_check_duplicates()` no longer calls `fs::file_info()`: it
counts paths, joins one path written two ways from its text (`fs::path_norm()`, measured
lexical: it leaves a link and a missing path as written), and reports that as `same_path`
(was `same_file`), only where the spellings share one checksum. A symbolic link to a file is
a second path with its target's bytes, documented with a warning to check before deleting;
recording links is the index's job, filed as #11 and attached to the package-boundaries umbrella's
package-boundaries track. This removes round 4's findings 1 and 2, and rounds 2 and 3's
context cases, with the read that caused them: a test now runs one row set from two working
directories and after deleting the files, and gets one answer. Mutations: normalisation
removed (5 red), one-checksum rule removed (1 red).

Round 5 (`review-round5.md`), on the rows-only rewrite. Mechanism named: identity moved
from the disk to the path's text, so everything built on the old identity has to be
re-derived from what the text alone shows.
1. `fs::path_norm()` also collapses `..`, so `d/lnk/../a.jpg` joined `d/a.jpg` as `same_path`
   where `lnk` is a link and they are different files: a copy hidden (reproduced). Now
   `path_tidy()` removes only `.` segments and repeated `/`, keeping `..`; documented. Red
   with `fs::path_norm()` put back (2 failed, 1 error).
2. `flk_check_read()`'s roxygen still said `flk_check_duplicates()` reports two paths as one
   file, left from the disk design. Sentence cut to what is true: one file under two paths
   is two rows.
3. The blank-`problem` test could not fail: every fixture row with `problem = ""` had a blank
   checksum or media type first. A row read in full with `problem = ""` added; red with
   `check_text()` removed from `problem` (1).
4. (noted, not raised) `check_rows()` dropped an `NA` path, since `sort()` drops `NA`. Now
   kept last; red with `na.last` removed (1).

### Enumeration 3: the loop's end (mechanism: identity from the path's text)

- Where identity is derived: `path_tidy()` alone (`grep` for `fs::`, `normalizePath`,
  `file.info`, `getwd`, `readBin` over `R/check.R R/flk_check_*.R`: no disk read remains).
  It joins `.`, `//` and a leading `./`, keeps `..`, a leading `/`, `NA` and `""` (probed:
  `C:/a/./b` gives `C:/a/b`).
- Every sentence about one file, a link, a folder listed twice, reaching, the disk or the
  file system in `R/flk_check_*.R`, `R/check.R`, README, NEWS and `research/boundary.md`
  (`grep -n -iE "one file|same_file|reach|link|two paths|folder listed twice|disk|file system"`):
  each describes text identity or is about the index, not the check.
- Every count in a `detail` sentence: `same_bytes` and `same_name` count distinct tidied
  paths, `same_path` counts spellings, views counts checksums (as photos).
- Mutation table for the guards rounds 4 and 5 introduced: normalisation removed (5 red),
  `same_path` one-checksum rule removed (1), `path_norm()` back (2 + 1 error), blank
  `problem` read (1), `NA` path dropped (1), blank checksum/site/view (5, round 4).

Nothing sits outside these sets, so the loop ends on this enumeration rather than on a
sixth round.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `test-flk_check_views.R`: paths did not exist | `photos_copy()` called as a helper's default argument tied the temp dir to the helper's frame; pass the test's frame (`env = parent.frame()`) |
