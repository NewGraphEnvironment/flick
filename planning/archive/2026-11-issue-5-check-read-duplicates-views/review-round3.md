# Code-check round 3 — branch `5-flk-check-report-missing-views-duplicate`

## Checklist read

- `code-check-python.md`: in full (no Python in the diff; nothing applies).
- `code-check-r.md`: by heading, 27 of 122 read: Tests that silently do not run; testthat
  counts an uncaught error under `error`; A `skip_if_not()` skips only its own block; Base
  name shadowing in formal args; Cross-function consistency for label/string normalization;
  `$` on a list partial-matches; Inserting a helper between a roxygen block and its function;
  `nzchar(NA)`; `paste()` with a zero-length argument; Under `R CMD check`, tests run from a
  temp dir; `sort()` and `order()` collate by `LC_COLLATE`; `vapply(..., USE.NAMES = FALSE)`;
  `match()` treats NA as a matchable VALUE; `expect_false(identical(x, y))`; `unlist()`
  prefixes a `split()` group's name; `cli` reads `{.name}` as a STYLE; `[[` on a named ATOMIC
  vector; `data.frame()` recycles a scalar; `tempfile()` lives in the session tempdir;
  `sprintf("%g", x)` writes `Inf` and `NA`; Verify a float-formatting fix in its consumer;
  A `pkg::` call in a test; `c(name = x)` keeps `x`'s own name; `fs::file_move()`;
  `normalizePath()` renames through a symlink; Base `file.info()` has no inode column;
  `ifelse()` with an all-NA test. 95 not read (DB, spatial, rendering, parallel, I/O formats
  the diff does not use).
- `code-check-shell.md`: 0 headings read; the diff has no shell.
- `code-check-spatial.md`: 0 headings read; the diff has no spatial code.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms` (tables skipped), plus
  "A pluralisation marker takes the quantity of whatever was substituted last" and "An
  assertion that matches an interpolated value cannot see the claim around it" from the
  standalone rules. The other standalone, Security and Spreadsheet headings not read (no
  area of the diff).

## Mechanism

R1 and R2 are one assumption: **a path string in `x` is a file.** R1 broke it one way (two
strings, one file: a link, a folder listed twice), R2 the other way (one string, no file: a
stale row) and in its counting form (a count of strings printed as a count of files beside a
list built from files). The fixes replace the string with a fact read from the file system
*when the check runs* (`fs::file_info(follow = TRUE)`: device and inode, or NA). That makes
the family rest on two artifacts taken in two contexts: `x` (path strings and checksums, read
at index time, from the index's working directory, on the index's machine) and the file
system now (reached through those same strings, from the check's working directory). Every
place that turns a row's path string into "the file it was read from" is a place the two can
disagree. The places, each checked:

| place | what it assumes | verdict |
|---|---|---|
| `flk_check_duplicates()` `here` / "no longer exists" (L140-146, L151, L176-179) | a path string that does not resolve now names a file that is gone | **wrong for relative paths**: `flk_index_read()` keeps a relative path relative (its `@return`), so from another working directory an existing file reads as gone. Finding 1 |
| `flk_check_duplicates()` file identity `sprintf("%.0f:%.0f", device_id, inode)` (L144) | the inode fs returns identifies one file | **lossy above 2^53**: fs returns `st_ino` as a double. Finding 2 |
| `flk_check_duplicates()` `same_file` grouping (L172) | paths with one identity hold one file, so one checksum | no cross-check against the checksum each row carries; this is what lets Finding 2 report two different photos as one file. Folded into Finding 2 |
| `flk_check_duplicates()` counts and `paths` (`members()`, `groups()`) | one population per group | correct: every count, path list, key and `gone` count comes from `kept`; `ok()` is evaluated on the same `members(i)`; `members()` is idempotent. Probed with a link + target + copy (2 files, 3 paths) and a stale row + copy |
| `flk_check_duplicates()` checksum grouping vs identity at check time | the bytes a path holds now are the bytes `x` records | not re-read: a copy edited in place after indexing is still reported as `same_bytes`. Outside this diff's contract (`x` is a snapshot; only existence and identity are re-read), so not raised as a finding, but it is the same two-artifact split and the roxygen says only "Which file a path reaches is read from the file system when the check runs" |
| `flk_check_duplicates()` mixed group, one path here, others on another machine or an unmounted volume | an unreachable path is gone | accepted decision (brief); its wording "no longer exist" is the same over-claim as Finding 1, which is where it is reachable with a file that provably exists |
| `flk_check_duplicates()` `same_name` / `name` (L135-136) | basename of the listed path is the file's name | fine: a link is reached by its own name, which is what a name lookup sees |
| `flk_check_views()` `paths_of()` (L303) | every row holding the bytes | accepted contract (stale paths and links included, documented) |
| `flk_check_views()` counts (`photos_are()`, `view_repeated`) | a photo is its checksum | correct, counts distinct checksums, never strings |
| `flk_check_views()` stray guard (L282) | a checksum in `links` is in `x` | correct; NA handled; pluralisation probed for 1 and 2 strays ("1 checksum ... is ... its", "2 checksums ... are ... their") |
| `flk_check_read()` | one row per row of `x` | accepted and now documented as such |
| `check.R` `check_rows()` / `check_order()` | `paths` made unique and radix-sorted; order by `first` path | correct; empty groups give zero rows (zero-length inputs to `sprintf`/`paste0` produce `character(0)`, checked) |

The author's enumeration covers the counting form of the mechanism (strings counted as
files) and is right on each row it lists. It does not cover the resolution form: whether
the string resolves, now, to the file the row was read from. That is where both findings
below sit.

## Findings

- **[severity: bug]** `R/flk_check_duplicates.R:140-151,176-179` — Existence is judged by
  resolving `x$path` against the working directory at check time, but `flk_index_read()`
  returns a relative path as given ("not normalised, so a relative path stays relative").
  Indexed from one directory and checked from another (an Rmd under `reports/` is knitted
  with its own directory as the working directory; a saved `x` checked in a later session),
  every relative row reads as gone. In a group that also has an absolute path (a card or
  archive listed by absolute path beside a project folder listed relatively), the relative
  copy is dropped: with one absolute copy the duplicate is not reported at all; with two, the
  row says "1 other path listed no longer exists" about a file that is still on disk, and
  leaves it out of `paths`. The rows of `x` are identical in both runs; only `getwd()`
  differs.
  - Probe (run here, output abridged):
    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    src <- system.file("testdata", "photos", package = "flick")
    A <- tempfile("projA"); dir.create(A); file.copy(src, A, recursive = TRUE)
    card <- tempfile("card"); dir.create(card)
    file.copy(file.path(A, "photos/site_a/IMG_0002.JPG"), file.path(card, c("DSC_0002.JPG", "DSC_0002b.JPG")))
    setwd(A); x <- flk_index_read(c("photos/site_a", card), contains = "0002")
    flk_check_duplicates(x)$detail   # "3 files have the same bytes"
    setwd(tempdir())
    flk_check_duplicates(x)$detail   # "2 files have the same bytes; 1 other path listed no longer exists"
    # photos/site_a/IMG_0002.JPG still exists under A. With only DSC_0002.JPG on the card
    # the second call returns 0 rows: the duplicate is silently omitted.
    ```
    (`scratchpad/probe_rel.R`.)
  - Options, for the author: treat a path that does not resolve and is relative as unknown
    rather than gone (it stands for its own file, as rows read elsewhere do); or have the
    detail say "could not be found from here" rather than "no longer exist"; or make
    `flk_index_read()` record absolute paths, which its `@return` rules out today. The same
    over-claim applies, less provably, to an absolute path on an unmounted volume.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "One fact derived twice"

- **[severity: fragile]** `R/flk_check_duplicates.R:142-144,172` — File identity is
  `sprintf("%.0f:%.0f", device_id, inode)` over fs 2.1.0's `inode`, which is a double
  (`typeof(fs::file_info(f)$inode)` is `"double"`, measured). A 64-bit file id at or above
  2^53 loses its low bits, so two different files can share an identity. On Windows, libuv
  reports NTFS's file reference number as `st_ino`, with the record's sequence number in
  the top 16 bits, so any file whose MFT record has been reused 32 or more times has an id
  above 2^53 (granularity 2, rising to 2048). Two files then collide when they share a
  sequence number and their record numbers round together: plausible for photos imported in
  one batch into records freed by earlier import-and-delete cycles. Unverified on a real NTFS
  volume here (this machine is APFS, whose inodes are small); the precision loss itself is
  measured. Consequences: two true copies read as one file, so their `same_bytes` row is
  omitted and a `same_file` row says "one file is reached by 2 paths", inviting the caller to
  keep both; and two unrelated photos with different checksums form a `same_file` row whose
  `key` is one of the two checksums. Nothing cross-checks identity against the checksums the
  rows carry, though one file cannot have two checksums in one listing.
  - Probe (mocks fs's answer with the doubles it would return for ids 2^53 and 2^53 + 1):
    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    sprintf("%.0f", c(2^53, 2^53 + 1))   # "9007199254740992" "9007199254740992"
    d <- tempfile(); dir.create(d); f <- file.path(d, c("a.jpg", "b.jpg"))
    writeLines("one", f[1]); writeLines("two", f[2])
    real <- fs::file_info
    fake <- function(path, fail = TRUE, follow = FALSE) {
      i <- real(path, fail = fail, follow = follow); i$inode <- c(2^53, 2^53 + 1); i$device_id <- 7; i
    }
    x <- data.frame(path = f, checksum = c(strrep("a", 64), strrep("b", 64)), size = 4)
    testthat::with_mocked_bindings(flk_check_duplicates(x), file_info = fake, .package = "fs")
    #> same_file, key "aaaa...", "one file is reached by 2 paths" (two different photos)
    x$checksum <- strrep("a", 64)
    testthat::with_mocked_bindings(flk_check_duplicates(x), file_info = fake, .package = "fs")
    #> same_file only; no same_bytes row for two real copies
    ```
    (`scratchpad/probe_ino.R`.)
  - Cheap guard within flick: a `same_file` group holding more than one checksum is not one
    file; treat its identities as unknown (fall back to the path) and say so, or treat any
    inode at or above 2^53 as unknown. The double itself is fs's representation (upstream);
    per the repo's rule on upstream gaps, it is worth surfacing there rather than only
    working around it.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "One fact derived twice"

No test in the three test files was found that cannot fail for the defect it names; the
R1 and R2 guards' tests were read against the code paths they reach (link, folder listed
twice, stale row, name group through one file, rows not on this machine), and each asserts
a value the defect changes.
