# Code review, round 4 (#13)

Branch `13-a-non-ascii-path-not-marked-utf-8-aborts` at 7333ed1, against origin/main 1d13139.
R 4.5.2, macOS, fs 2.1.0, cli 3.6.6, crate 0.21.0. Every probe ran in detached worktrees of HEAD
and origin/main (both removed after), under `LC_ALL=en_US.UTF-8` and `LC_ALL=C`. Non-ASCII
names were built from bytes (`rawToChar(as.raw(c(0xc3, 0xa9)))`, checked by `charToRaw`). The
checkout was not touched.

## Checklist read

- code-check-python.md: read in full. Nothing in it applies, because the diff has no Python.
- code-check-r.md: read by heading. 6 sections read: "`sort()` and `order()` collate by
  `LC_COLLATE`, so a canonical form is locale-dependent"; "`file(open = "wb", encoding = )` does
  not re-encode on write" (all its C-locale bullets); "A `skip_if_not()` skips only its own
  `test_that()` block"; "Tests that silently do not run"; "Under `R CMD check`, tests run from a
  temp dir against the INSTALLED package"; "`identical()` on two reader results tests the reader,
  not the file". The other ~150 were not read.
- code-check-shell.md: read by heading. None read, because the diff has no shell.
- code-check-spatial.md: read by heading. None read, because the diff has no spatial code.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped. No other
  heading read.

## Findings

- **[severity: fragile]** R/check.R:70-73 (`check_text()`). In a C locale, a column that holds
  a non-ASCII value marked "unknown" and one marked UTF-8 makes `trimws()` abort with "input
  string 1 is invalid UTF-8", after warning "unable to translate '<c3><a9>' to UTF-8".
  `trimws()` runs `sub(perl = TRUE)`, which converts the whole vector to UTF-8 as soon as one
  element is marked UTF-8. The checks call `check_text()` on `symlink`, `site`, `view`,
  `media_type` and `problem`, so it aborts with a plain `simpleError`:
  - `flk_check_duplicates(data.frame(path = .., checksum = "aa", symlink = c("/t/<unknown é>", "/t/<UTF-8 é>", NA)))`
    aborts.
  - `flk_check_views()` aborts when a links table has `site = c(<unknown é>, <UTF-8 é>)`.

  Measured: all-unknown and all-UTF-8 vectors are fine under C, and every combination is fine
  in UTF-8. The behaviour is the same on origin/main, so the branch did not cause it, and it is
  C-locale only. But round 3 listed `check_text()` as "byte-safe for any mark in either locale.
  OK", and the owed follow-up in task_plan.md names "mixed marks in `unique()`/`%in%`", not this
  abort. So the place is in none of (a), (b) or (c). Remedy: add it to the follow-up item; the
  code needs no change on this branch.
  - **Rule:** code-check-r.md "`file(open = "wb", encoding = )` does not re-encode on write"

- **[severity: fragile]** R/flk_index_read.R:194-208 (`Sys.readlink()`, `normalizePath()`).
  In a C locale, a non-ASCII **symbolic link** given by a path marked UTF-8 is read as broken.
  The row says "the symbolic link cannot be followed: its target is gone or cannot be reached"
  and has no checksum, although the link is healthy. Such a path comes from `file.path(d,
  "é.jpg")`, readr, jsonlite, or an `.rds` saved in a UTF-8 session. Why it happens:
  - fs converts UTF-8 correctly, so `index_is_link()` says yes and the path passes L97.
  - `fs::link_path()` fills `symlink`.
  - `normalizePath()` cannot translate the path to native, so it returns the path unchanged,
    and `fs::file_info(real)` then reports `symlink`.

  The same path in UTF-8 gives a correct row (checksum, `symlink` set, `problem` NA). Origin/main
  gives the identical wrong row, so this is pre-existing and C-only. Round 3 called L194/L207
  "native bytes, correct under any locale", which holds for "unknown" input only. The owed
  item frames the C-locale class as "fs converts an 'unknown' name from native text", which is
  the opposite direction: here fs is right and R's own file functions are wrong. So the item
  does not name this case. A regular file at such a path aborts loudly at L97 ("Can't find");
  a link alone gets this quiet wrong row. Remedy: name UTF-8-marked paths under C in the
  follow-up item.
  - **Rule:** code-check-r.md "`file(open = "wb", encoding = )` does not re-encode on write" (its `file.exists()` bullet) ; code-check.md "A guard that fails toward pass"

- **[severity: fragile]** tests/testthat/test-flk_index_read.R:754 (the test "outside a UTF-8
  locale, a non-ASCII file path comes back as given"). This test errors when the session itself
  runs in a C locale. Run under `LC_ALL=C` (devtools::test or test_file), it errors in setup:
  `file.copy(..., file.path(dir, paste0(e_acute, ".jpg")))` fails with "unable to translate
  '.../<U+00E9>.jpg' to native encoding". The cause is that `e_acute` is `"é"`, marked
  UTF-8. The test only passes when it starts in UTF-8 and switches with
  `withr::local_locale()` after the file exists. The whole suite under `LC_ALL=C`: 127 tests, 1
  failed (this one), 8 skipped. In en_US.UTF-8: 0 failed, 1 skipped.

  It does not affect CI (ubuntu-24.04 runs in C.UTF-8) or 7333ed1, which only renamed the test.
  But it is the branch's own test of the C locale, and it cannot run in a C-locale session.
  Remedy: give `file.copy()` the bytes, unmarked, as the target. That is
  `as_unknown(file.path(dir, paste0(e_acute, ".jpg")))`, the same string the test later passes
  to `flk_index_read()`. The probes here created files under C from unknown-marked names this
  way.
  - **Rule:** code-check-r.md "`file(open = "wb", encoding = )` does not re-encode on write" ("Build C-locale test strings from bytes") ; code-check.md "A fixture that cannot reach the failure mode"

- **[severity: fragile]** #13's issue body, "## Proposed Solution", still describes the round-1
  fix: "`enc2utf8()` the strings each of the three sorts receives ... The paths flick returns
  are then marked UTF-8 whatever route they came by." The branch does neither. `sort_bytes()`
  converts nothing, and in UTF-8 the paths come back with the mark they were given: "unknown"
  in gives "unknown" out, and so do UTF-8 and latin1 (measured through `flk_index_read()` and
  `check_rows()`). NEWS and the roxygen say "as given", which is right; the issue body
  contradicts them. Remedy: edit the body to `sort_bytes()` and "returned as given".
  - **Rule:** code-check.md "Written data outlives the fix" (enumerate every artifact quoting a changed value, issue bodies included)

## Enumeration

Round 3's places, at 7333ed1. (a) means the caller's string comes back unchanged; (b) means
the place does not depend on the locale; (c) means it is wrong only outside a UTF-8 locale and
the owed item in task_plan.md names it. "By reference" means the item cites round 3's
enumeration rather than listing the place itself. Every UTF-8 result below was measured
correct.

**R/flk_index_read.R**
- L97 `file.exists(path)`: (c), by reference. In UTF-8 it is TRUE for unknown, UTF-8 and latin1
  marks. Under C, unknown is TRUE; a UTF-8 mark aborts `flick_error_path` "Can't find", which is
  loud.
- L97, L180-183 `index_is_link()`: (c), named. In UTF-8 a link with either mark gives
  `symlink`. Under C an unknown link gives FALSE, so the link is read as a file.
- L100 `cli_abort("{.path}")`: (c), named. In UTF-8 a missing path gives `flick_error_path`;
  under C it gives `simpleError`.
- L106 `grepl(contains, ...)`: (c), named. In UTF-8 both a UTF-8 and an unknown `contains`
  keep `é.jpg` and `lé.jpg`.
- L124, L147 `dir.exists()`: (c), by reference, as at L97. Round 3 did not list it.
- L139 `fs::dir_info(d)` on a non-ASCII folder: (c), named. In UTF-8 it lists 3 rows for an
  unknown or a UTF-8 folder. Under C it gives 0 rows and "1 directory could not be opened".
- L144 `join(d, basename(..))`: (c), named ("mangled"). In UTF-8, both `d` and `d/` list `é.jpg`
  and `lé.jpg`. Under C they are dropped (type NA, and `sort_bytes()` drops the NA), with the
  warning "0 directories could not be opened".
- L160, L174 `sort_bytes()`: (a). In both locales the bytes and marks are unchanged, including
  a mixed unknown/UTF-8/NA vector, and the order is by bytes (`/p/b` < `/p/é` < `/p/é0`).
- L172 `fs::path_ext()`: (b), used only to filter.
- L194 `Sys.readlink()`, L196 `fs::link_path()`, L207 `normalizePath()`: (b) for unknown
  input. A UTF-8 mark under C fits none of the categories: Finding 2.
- L228-241 `file.size()`, `digest()`, `readBin()`: (b) for unknown input. Under UTF-8 a
  latin1-marked path is read too (checksum set, mark kept).
- L208 `fs::file_info(real)`: (c), named. In UTF-8 a FIFO `fé.jpg` gives "it is a FIFO, not a
  file". Under C it hangs (round 3; not re-run).

**R/exiftool_read.R**
- L30 `exif_read()`: (c), named ("ExifTool's argument file"). In UTF-8 the HEIC
  `sé/é.heic` gives "Apple iPhone 15". Under C it gives "ExifTool returned nothing", and "File
  not found" leaks to stderr.
- L85 `file.exists() | dir.exists()`: (c), by reference. Round 3 did not list it.
- L102 `match(args, SourceFile)`: (c), by reference.

**R/check.R**
- L35 `sort_bytes()`: (a).
- L42-43 `check_order()`: (b). The first key is `check`, which is ASCII (accepted).
- L70-73 `check_text()`: fits none of the categories under C with mixed marks: Finding 1. In
  UTF-8 it is correct, with values unchanged.

**R/flk_check_duplicates.R**
- L92, L102 `path_tidy()`: (b). It is a key only and is never returned.
- L93 `%in%`, L108 `split()`, `unique()`: (c), named ("mixed marks").
- L97 `basename()`: (c), named. In UTF-8 a UTF-8-marked path gives "same_bytes". Under C it
  aborts "unable to translate".
- L98 `tolower()`: (c), named. In UTF-8, `É.jpg` and `é.jpg` give "same_name"; under C they do
  not.
- L114-123 group paths: (a). In UTF-8, CSV-unknown rows give "same_bytes 2 ... 1 symbolic link".

**R/flk_check_read.R**
- L36, L58: (a). L40-42 go through `check_text()`, see Finding 1.

**R/flk_check_views.R**
- L100 `paths_of()`: (a).
- L79-143 `%in%`, `unique()` on site and view: (c), named. In UTF-8 a UTF-8 site against an
  unknown `sites` gives no row. Under C it gives a false `site_empty`. L73-76 go through
  `check_text()`, see Finding 1.

**R/flk_index_link.R**
- L104 `order(checksum, ...)`: (b), accepted.
- L135 `regexpr(perl = TRUE)`: (c), by reference. In UTF-8 a UTF-8 pattern places 1 row
  against an unknown path.
- L140 `substring()`: (b).
- L165 `{.path {dup}}`: (c), named. In UTF-8 it gives `flick_error_rule`; under C it gives
  `simpleError`.
- L169 `match()`: (c), named ("mixed marks").

**Claims, in UTF-8**
- NEWS "read ... as `list.files()` or `read.csv()` returns it", "a folder given with a trailing
  `/`", "The paths come back as given": true, measured (bytes and marks kept).
- Roxygen "in a UTF-8 locale one from [list.files()] or a CSV is read like any other": true for
  a regular file, a link, a FIFO, HEIC through ExifTool, and a `contains` filter.
- The test names hold when the suite runs in UTF-8. The C-session caveat is Finding 3.
- #13's body: Finding 4.

**7333ed1** changed only NEWS, roxygen and Rd, one test name and its comment, and planning
files. Its test body is identical to 08d1fc0's, and the suite is green in UTF-8. It broke
nothing.

## Notes (not findings)

- NEWS says "both aborted before". On origin/main in UTF-8 that held only when the non-ASCII
  path came first in the vector:
  - `a.jpg` + `é.jpg`: no abort, both by trailing `/` and by `list.files()`.
  - `IMG_0001.JPG` + `é.jpg` by trailing `/`: no abort.
  - `é.jpg` alone, and `list.files()` of `IMG_0001.JPG` + `é.jpg` (which lists `é` first):
    aborted.

  "could abort" would be exact. The current wording is not wrong about current behaviour.
- The owed item cites round 3's enumeration as `planning/archive/.../review-round3.md`. Places
  marked "by reference" above rely on that file being findable from the follow-up issue.
  Quoting them in the issue (`file.exists()` and `dir.exists()` with a UTF-8 mark,
  `regexpr()` with a UTF-8 pattern, `match()` in ExifTool) would make it self-contained.
- `tools:::.check_package_ASCII_code()` reports nothing. The only non-ASCII byte in the tests,
  `"Café"` at test-flk_index_read.R:679, is on main already.
