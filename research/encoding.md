# Non-ASCII paths and R's encoding marks

**Verified:** 2026-11-19, R 4.5.2, fs 2.1.0, cli 3.6.6, exiftoolr 0.2.10, macOS · **Issues:** #13
(fixed the sort), #17 (the C locale) · **Produced by:** probes in #13's archive
(`planning/archive/2026-11-issue-13-non-ascii-paths/`, findings.md and review-round1..4.md) and
#17's (`planning/active/findings.md` until archived, "C-locale probe").

R marks a non-ASCII string `UTF-8`, `latin1`, `bytes` or `unknown` (native). `list.files()`,
`read.csv()`, `commandArgs()` and `basename()` give `unknown`; fs gives `UTF-8`.

- **A radix sort refuses an `unknown` non-ASCII string only when it comes first.**
  `sort(method = "radix")` and `order(method = "radix")` raise "Character encoding must be
  UTF-8, Latin-1 or bytes" when the first non-missing element, of `order()`'s first key only,
  is one. `c(u, "a")` and `c(NA, u)` abort; `c("a", u)` does not; a later key never does.
  So a test of it must put the string first: testthat collates in C, which puts `é.jpg` after
  `IMG_*` in `list.files()`, and a test fed that order passed on the unfixed code.
- **flick sorts with `sort_bytes()`** (`R/sort_bytes.R`): the order from a copy in which the
  `unknown` strings are marked `bytes`, the strings returned unchanged. Not `enc2utf8()`,
  which in a C or POSIX locale rewrites `é` as the text `<c3><a9>`, so a path names no file.
- **`identical()`, `==` and `match()` ignore the mark in a UTF-8 locale**, so a test that
  must see a rewritten path compares bytes (`lapply(x, charToRaw)`). In a C locale they do
  not: `match()` of an `unknown` `é` against the same bytes marked UTF-8 is `NA`, and
  `unique()` counts the pair twice. A copy of both marked `bytes` compares them as equal.

## In a C or POSIX locale (#17)

Measured on a folder holding a non-ASCII folder, a file in it, a link to that file and a FIFO,
under `LC_ALL=C Rscript` and again after `Sys.setlocale("LC_CTYPE", "C")` inside a UTF-8
session. **The two gave the same answer on every call**, so a test can switch `LC_CTYPE` in
process (`withr::local_locale()`) rather than start a child R.

- **Base R passes an `unknown` string's bytes through.** `list.files()` (names come back
  `unknown`, bytes kept), `Sys.readlink()`, `normalizePath()`, `file.exists()`, `dir.exists()`,
  `file.size()`, `readBin()`, `digest::digest(file = TRUE)`, `basename()` and `path.expand()`
  all answer right on the bytes as listed.
- **The same functions fail on a copy marked UTF-8**: `normalizePath()`, `file.exists()` and
  `Sys.readlink()` warn "unable to translate" and answer wrong; `basename()` aborts.
- **fs answers a lookup right only on a copy marked UTF-8.** `fs::file_info()` of the `unknown`
  path gives type `NA`; of a copy marked UTF-8 (bytes unchanged) it gives `file`, `symlink`,
  `FIFO` and `directory` correctly. `fs::dir_info()` of the `unknown` folder fails with ENOENT;
  of a copy marked UTF-8 it opens the folder but lists each name as the text `<c3><a9>`, so
  **fs can say whether a folder opens and what type a path is, and never what a folder holds**.
- **cli turns a non-ASCII path in a message into a warning** ("unable to translate ... to UTF-8")
  before the error, and a caller catching warnings first never sees the classed error.
  `encodeString()` of the path (`d\303\251`) keeps the class.
- **exiftoolr cannot be handed a non-ASCII path in a C locale.** It writes its argument file
  through `enc2utf8()`, which rewrites an `unknown` `é` as `<c3><a9>`; given a copy marked
  UTF-8 it first checks `file.exists()`, which is FALSE there, and stops the call. That is
  R's contract (an `unknown` string is in the native encoding, and C has no `é`), not a defect
  of exiftoolr's, so it is not raised upstream. ExifTool reads a file through an ASCII-named
  symbolic link to it.
- **Folding case:** `tolower()` of an `unknown` `É` leaves it in a C locale. Of a copy marked
  UTF-8 it gives `é` in a C locale on macOS (R's own case tables), but not on Linux, where
  R calls the C library's `towlower()` and the C locale folds only ASCII (measured on CI,
  ubuntu-24.04, 2026-11-20). So flick folds under a UTF-8 locale switched in for the call
  (`C.UTF-8` there) and restored (`fold_case()`, `R/encoding.R`).
  `gsub(useBytes = TRUE)` and `grepl(fixed = TRUE, useBytes = TRUE)` work on any mark.
- **Everything else measured on macOS held on Linux** (the CI run above: invalid-UTF-8 names,
  marks, links and FIFOs in a C locale); the one test that needs a file name not valid UTF-8
  runs only there, since macOS's file system refuses one.
