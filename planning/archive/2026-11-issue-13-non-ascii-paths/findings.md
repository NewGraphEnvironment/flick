# Findings — A non-ASCII path not marked UTF-8 aborts flk_index_read() and the checks (#13)

## Issue context

**If we do it:** a path with a non-ASCII name read from `list.files()`, a CSV or the command line is indexed and checked like any other. **If we never do:** `flk_index_read()` and every `flk_check_*()` abort with an unclassed error on such a path, and the rest of the set is not read.

## Problem

`sort(method = "radix")` raises "Character encoding must be UTF-8, Latin-1 or bytes" on a string whose encoding is `unknown`, even in a UTF-8 locale. `list.files()`, `read.csv()` and `commandArgs()` return non-ASCII strings marked `unknown`. Measured on main and on #11's branch:

- `flk_index_read(list.files(d, full.names = TRUE))` aborts when `d` holds `é.jpg` (`R/flk_index_read.R`, `index_list()`'s final sort).
- `flk_check_duplicates()` on rows read back from a CSV holding that path aborts in `check_rows()` (`R/check.R`), which every check uses.

flick's own listing is unaffected, because fs returns paths marked UTF-8, and every path fixture is ASCII or made by fs, so no test reaches this.

## Proposed Solution

`enc2utf8()` the paths where they enter: `path` in `flk_index_read()`, and `x$path` in each check. Add a fixture path with a non-ASCII name marked `unknown`.

Relates to #11, #5


## Plan-mode probes (2026-11-19, R in en_US.UTF-8)

- `sort()` and `order()` with `method = "radix"` both abort on a non-ASCII string marked
  `unknown`; `split()` and `unique()` do not.
- `enc2utf8()` of such a string is marked UTF-8, `identical()` to the original, and sorts.
  On bytes that are not valid UTF-8 (`caf\xe9`) it marks UTF-8 anyway and radix still sorts.
- `paste0()` of an `unknown` string keeps `unknown`; `file.path()` of a UTF-8 one is UTF-8.
- ~~Beyond the issue: `check_order()` and `flk_index_link()` abort on an `unknown` site.~~
  Wrong: the probe sorted a single key. See "Which strings abort" below.
- crate installed here is 0.20.0; DESCRIPTION needs >= 0.21.0, so `load_all()` refuses.

## Which strings abort (2026-11-19, R 4.5.2)

- A radix sort aborts only when the **first non-missing** element is a non-ASCII `unknown`
  string: `c(u, "a")` and `c(NA, u)` abort; `c("a", u)` and `c("a", u, v)` do not.
- `order()` checks only its **first key**: `order(c("a", "a"), c(u, "b"))` does not abort,
  ties or not. So `check_order()` (first key `check`) and `flk_index_link()` (first key
  `checksum`) never abort; the Plan review found this and two draft tests passing unfixed.
- testthat collates in C, where `list.files()` puts `\u00e9.jpg` after `IMG_*`, so a test fed
  `list.files()` as is passed on the unfixed code; outside testthat (en_US) it sorts first and
  aborts. Tests put the non-ASCII string first on purpose.
- `basename()` drops fs's UTF-8 mark, and `index_list()`'s `join()` uses `paste0()` for a
  folder ending in `/`, so `flk_index_read("dir/")` aborts on a non-ASCII name inside it:
  flick's own listing is affected, contrary to the issue's "unaffected" (Plan review B1).
- `exiftoolr` already applies `enc2utf8()` to its argument file, so the fix gains nothing there.

## Outside a UTF-8 locale (code-check rounds 1 and 3, 2026-11-19)

- `enc2utf8()` in a C locale rewrites `é` (c3 a9, "unknown") as the text `<c3><a9>`, so the
  path returned names no file. Hence `sort_bytes()`, which keeps the strings.
- fs converts an "unknown" string from native text too: under C, `fs::file_info()` of a
  non-ASCII link or folder gives type NA, and marking the copy UTF-8 fixes that. But
  `fs::dir_info()` of a folder holding `é.jpg` lists the name as `<c3><a9>.jpg` with type NA,
  whatever the folder's mark, so a listing under C cannot be repaired by marks. Measured,
  then reverted: C-locale support is the follow-up's design call.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `load_all()`: The package "crate" (>= 0.21.0) is required | Upgrade crate (Phase 0) |
| New test passed on unfixed code (testthat's C collation) | Put the non-ASCII string first |
| Literal `é` landed in helper-photos.R through a heredoc | Write `"\\u00e9"` with Python |
