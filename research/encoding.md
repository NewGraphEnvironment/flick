# Non-ASCII paths and R's encoding marks

**Verified:** 2026-11-19, R 4.5.2, fs 2.1.0, macOS · **Issues:** #13 (fixed the sort), #17
(the C locale, open) · **Produced by:** probes in #13's archive
(`planning/archive/2026-11-issue-13-non-ascii-paths/`, findings.md and review-round1..4.md).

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
- **In a C or POSIX locale fs cannot be trusted with non-ASCII names.** It converts an
  `unknown` string from native text: `fs::file_info()` gives type `NA` (a link reads as a
  file, a FIFO as a file to read), and `fs::dir_info()` lists `é.jpg` as `<c3><a9>.jpg` with
  type `NA` whatever the folder's mark. Marking paths UTF-8 before fs fixes the lookups but not
  the listing. A path marked UTF-8 fails the other way in base R (`normalizePath()`,
  `basename()`, `file.exists()`). Open in #17.
- **`identical()`, `==` and `match()` ignore the mark in a UTF-8 locale**, so a test that
  must see a rewritten path compares bytes (`lapply(x, charToRaw)`).
