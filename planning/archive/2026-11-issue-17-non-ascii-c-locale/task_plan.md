# Task: Non-ASCII paths outside a UTF-8 locale: fs and base R convert them, so links, FIFOs and folders are misread (#17, with #14 and #15)

## Problem

In a C or POSIX locale, R holds a non-ASCII name read from disk as bytes marked `unknown`, and several libraries flick calls convert such a string from native text, which there turns `é` (bytes `c3 a9`) into the text `<c3><a9>`. Measured on R 4.5.2 under `LC_ALL=C` (#13's code-check rounds 3 and 4):

- `fs::file_info()` of a non-ASCII link or folder gives type `NA`, which `index_is_link()` and `index_fill()` read as "not a link" and "not a FIFO" (`R/flk_index_read.R`).
- `fs::dir_info()` of a non-ASCII folder fails, and of a folder holding `é.jpg` lists the name as `<c3><a9>.jpg` with type `NA`, whatever the folder's mark. Marking the paths UTF-8 before fs fixes the first and not the second, so a fix cannot be marks alone.
- A path marked UTF-8 fails the other way: `normalizePath()` cannot translate it, so a healthy link is reported unfollowable; `basename()` in `flk_check_duplicates()` and `file.exists()` abort.
- ExifTool is handed `<c3><a9>.heic` and returns nothing for the file.
- `trimws()` in `check_text()` aborts on a column holding both marks; `unique()`, `%in%` and `split()` count one value held under two marks twice; `tolower()` folds `É` and `é` together only in a UTF-8 locale; cli's `{.path}` turns a classed error into a plain one; `grepl(contains)` with a UTF-8 pattern drops every file.

On Linux a file name whose bytes are not valid UTF-8 adds two more: `tolower()` in `flk_check_duplicates()` aborts, and `regexpr(perl = TRUE)` in `flk_index_link()` warns.

Most of this is on main before #13. #13 removed an unclassed abort that, by accident, stopped some of these inputs when the non-ASCII path sorted first.


Planned with #14 (a socket or block device is reported as a directory) and #15 (record each file's resolved path), one PR, in this order.

## Context

[flick#17](https://github.com/NewGraphEnvironment/flick/issues/17): in a C or POSIX locale
(a container or cron job with no `LANG`), fs and some base R functions convert non-ASCII
names, so a non-ASCII link reads as a copy, a FIFO hangs the read and a folder "cannot be
opened". [flick#14](https://github.com/NewGraphEnvironment/flick/issues/14): `dir.exists()` is
TRUE for a socket or block device, so one is reported as a directory. [flick#15](https://github.com/NewGraphEnvironment/flick/issues/15):
rows cannot join one file reached by two paths (a linked folder, `x/..`, relative and absolute).
All three change `index_list()` and `index_fill()` in `R/flk_index_read.R`; #17's issue body
carries a `## Plan` putting them in one PR in this order. #17 has no comments; #14 and #15 none.

What the code does now (origin/main `f9b50dc`):
- `index_list()` (`R/flk_index_read.R:123`): `dir.exists()` for the paths given (`:124`) and for
  links found (`:147`); lists with `fs::dir_info()` (`:139`), which misreads non-ASCII in C.
- `index_is_link()` (`:180`) and the followed type (`:208`) use `fs::file_info()`; `:207`
  already computes `normalizePath()` (realpath) for every row, the value #14 and #15 need.
- `contains` is `grepl(fixed = TRUE)` on `basename()` (`:106`); the missing-path abort uses cli
  `{.path}` (`:99`).
- Checks: `check_text()` `trimws()` (`R/check.R:70`); `flk_check_duplicates()` `basename()`,
  `tolower()`, `split()`, `unique()` (`R/flk_check_duplicates.R:97-123`); `flk_check_views()`
  `unique()`/`%in%` throughout; `flk_index_link()` `regexpr(perl = TRUE)` (`R/flk_index_link.R:135`).
- `sort_bytes()` (`R/sort_bytes.R`) is the existing pattern: compare a copy marked `bytes`, return
  the strings unchanged. `research/encoding.md` (from #13) holds what is measured so far.
- crate 0.21.0's `crt_schema_conform()` keeps a column it does not declare (measured now:
  an extra column survives `flk_conform()`).

## Decided at the gate (owner, 2026-11-19, in plan mode)

- **#17: keep the bytes**, not refuse. List and stat so names keep their bytes in any locale;
  anything a measurement shows cannot be made right in a C locale gets a classed error
  (`flick_error_locale`) naming the locale to set.
- **#15: record the resolved path** (realpath), not a device and inode pair.
- **#15: the column goes in crate's `photo_files`**, through a crate issue (as crate#76 did for
  `symlink`); flick raises its crate floor once crate releases it.

## Phase 0: crate issue for the resolved-path column

- [x] File in NewGraphEnvironment/crate (public): "photo_files: the resolved path of each file,
  so one file at two paths can be joined". Body: If we do it / If we never do; the column
  (proposed name `path_resolved`, string, optional): the path with every link followed and `.`
  and `..` removed (realpath), absolute, naming the indexing machine's folders, so it joins only
  rows indexed on one machine at one time and is stale once folders move; `NA` where the path
  cannot be resolved. Notes that it lets a consumer join a file reached through a linked folder,
  through `..`, or written relative and absolute. Public text: no private repo, host or client.
  Name the column as crate settles it; flick uses crate's name. Filed as NewGraphEnvironment/crate#78.

## Phase 1: measure the primitives in a C locale (#17)

- [x] Probe, in a C locale, each call on a non-ASCII link, FIFO, folder and file in a folder:
  `list.files()`, `Sys.readlink()`, `normalizePath()`, `file.exists()`, `file.size()`,
  `digest::digest(file = TRUE)`, `readBin()`, `fs::file_info()` and `fs::dir_info()` given a
  copy marked UTF-8 (bytes unchanged), cli `{.path}`, `grepl(fixed = TRUE, useBytes = TRUE)`,
  `tolower()` on bytes vs UTF-8, and how exiftoolr writes its argument file.
- [x] Measure whether `withr::local_locale(c(LC_CTYPE = "C"))` inside a test reproduces each
  misread `LC_ALL=C Rscript` shows; the answer picks in-process tests or a child `Rscript`.
- [x] Revise `research/encoding.md` with the verdicts (Verified line, producer, issues).
- [x] If exiftoolr itself converts the path, that is a third-party defect: draft a fork issue
  (`upstream-draft`, nothing posted upstream) and pass ExifTool bytes flick controls. Measured: exiftoolr follows R's contract for `unknown` strings, so no upstream issue; flick hands ExifTool an ASCII link (findings, "C-locale probe").

## Phase 2: the index keeps the bytes (#17)

- [x] Tests first, in a C locale (per Phase 1): a non-ASCII link is a link (`symlink` set, not a
  copy in `flk_check_duplicates()`); a non-ASCII FIFO is a row with a problem and does not hang;
  a non-ASCII folder is listed and `é.jpg` inside it keeps its bytes; a non-ASCII HEIC is read
  by ExifTool (skipped without it); `contains` with a UTF-8 pattern keeps matching files; a
  missing non-ASCII path aborts with class `flick_error_path`. Compare bytes (`charToRaw`).
- [x] `index_list()`: names from `list.files()` (bytes kept, `unknown`); types and the
  can-it-be-opened probe from fs given a UTF-8-marked copy, through one helper used by
  `index_is_link()` and the followed type in `index_fill()` too.
- [x] `contains`: byte-wise match; missing-path message keeps its class.
- [x] ExifTool gets the path's bytes.
- [x] Anything Phase 1 finds cannot be made right: `flick_error_locale`, tested. Not needed: Phase 1 found every call can be made right; the one case left (no ASCII link can be made for ExifTool) is a row whose `problem` says to set a UTF-8 locale, not an abort.
- [x] Roxygen of `flk_index_read()` says a non-ASCII path is read the same in every locale.

- [x] Review follow-ups (review-17.md): test a path marked UTF-8 given in a C locale (G1); a
  Linux test for a file name that is not valid UTF-8 (G2, skipped where the file system refuses
  one); alias a path that is not valid UTF-8 for ExifTool too (G6c); close a folder only when no
  entry can be typed (G8); `local_c_locale()` sets `LC_ALL` for child processes (G9); the
  resolved-type helper (O2).

## Phase 3: the checks compare bytes (#17)

- [x] Tests first: one value held under two marks counts once in `flk_check_duplicates()` and
  `flk_check_views()`; `check_text()` does not abort on mixed marks; `basename()` of a
  UTF-8-marked path in a C locale; `ignore_case` folds the same in every locale (rule set by
  Phase 1's measurement and documented); on Linux, a name whose bytes are not valid UTF-8 does not
  abort `flk_check_duplicates()` nor warn in `flk_index_link()` (skipped elsewhere).
- [x] Text held as its bytes marked `unknown` (`text_native()`, latin1 converted first, G4) at
  each check's entry, so `unique()`, `%in%` and `match()` compare bytes; grouping by `match()`,
  not `split()` on strings; byte-safe blank test in `check_text()` and `strsplit(useBytes = TRUE)`
  in `path_tidy()` (G3); case folded by `fold_key()`, ASCII-only where Linux's C locale does not
  fold (A1, measured on CI).
- [x] `flk_index_link()` (G5): a pattern written in UTF-8 places an `unknown` path; invalid
  UTF-8 matched by bytes; table `match()`/`duplicated()` on bytes; `{.path}` keeps its class.
- [x] Push the branch so CI (Linux) measures the Linux-only cases (A2). Run 44659016506: only the case fold failed (A1 confirmed); fixed by folding under a UTF-8 locale.

## Phase 4: a socket or block device is a row (#14)

- [x] Tests first: a Unix socket made on the fly (python3, bound by a relative name after a
  `chdir`, since macOS caps a socket path near 104 bytes; skipped where it cannot be made) given
  by path, and reached through a link and a link to a link, is a row whose `problem` says socket,
  with no `flick_unlisted` warning; a socket listed in a folder gives no row and no warning; a
  link to a link to a folder is reported, not read; a block device from `/dev`, if one is found,
  is a row (AC1).
- [x] "Is a directory" from the type of the resolved path (`normalizePath()`, then lstat via the
  Phase 2 helper) for the paths given and for links found while listing, never `dir.exists()` or
  `fs::is_dir()`. Fix `index_list()`'s comment.

## Phase 5: each row keeps its resolved path; duplicates join on it (#15)

Moved to its own PR (review S1, 2026-11-20): crate has not released the column
(NewGraphEnvironment/crate#78, open), so this PR closes #17 and #14 only. The boxes below stay
unticked here and are carried in #15's body ("Plan, from the review at #17").

- [ ] Tests first: a file reached through a linked folder, through `x/..`, and written relative
  and absolute is one path, not `same_bytes`; rows without the column behave as now; old rows
  (no column) bound with new ones still join (B2); the link test (`test-flk_check_duplicates.R`,
  "a symbolic link to a file is not a copy of it") passes unchanged (B1); the column-name tests.
- [ ] Add the column to `flk_proto_files()`, filled from `index_fill()`'s `normalizePath()` only
  where the followed type is a regular file that exists (G7; macOS realpath of a hard link can
  name nothing), `winslash = "/"`; works on crate 0.21.0 (extra column kept).
- [ ] `flk_check_duplicates()`: two paths are one place when their `path_tidy()` text or their
  resolved paths match (components over both keys, so the column only merges, B2); a row with
  `symlink` is keyed by its own path, never its target's (B1); rewrite the caution paragraph.
- [ ] Raise `crate (>= x.y.z)` once crate releases the column, checked against the released
  crate, not main (O4). If crate has not released by the time Phases 1-4 are ready, Phase 5
  moves to its own PR and this PR closes #17 and #14 only (S1).

## Owed at the end (reported, done after merge)

- [ ] #15 (Phase 5) once crate releases the column: NewGraphEnvironment/crate#78. Carried in #15's body.

Plan corrected by the plan review (review-17.md), 2026-11-20: Phase 2 follow-ups, Phase 3's
`flk_index_link()` scope and Linux measurement, Phase 4's socket test, Phase 5's join rule and
the split if crate has not released.

## Validation

- [x] Tests pass (`devtools::test()`), in the session's UTF-8 locale and under `LC_ALL=C Rscript` (AC3)
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] `lintr::lint_package()` adds no lint; `pkgdown::check_pkgdown()`; `devtools::check()`
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved: every misread in #17's list gets a test that fails on main in a C
locale and passes after (restore-the-bug check during code-check); #14 by a real socket; #15 by
the three path shapes the duplicates docs name. CI runs on the shared flows workflow (Linux),
which exercises the Linux-only invalid-UTF-8 tests.

