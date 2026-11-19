# Progress — A non-ASCII path not marked UTF-8 aborts flk_index_read() and the checks (#13)

## Session 2026-11-19

- Plan-mode exploration — phases approved by user
- Created branch `13-a-non-ascii-path-not-marked-utf-8-aborts` off origin/main
- Scaffolded PWF baseline from issue #13 with approved phases
- Next: start Phase 0
- Phase 0: crate 0.21.0 installed with pak (aef6de0); suite green, 417 passes
- Plan review (background) returned: scope rested on a single-key probe; only three sorts
  abort, and a `/`-ended folder aborts too. Plan corrected (decision 1), tests reworked
- Phase 1: seven tests, each failing on unfixed code with the encoding error
- Phase 2: enc2utf8() at index_list()'s two sorts and check_rows()'s paths sort; suite 438 passes, 0 skips; lint clean
- Phase 3: roxygen (paths marked UTF-8), NEWS bullet, #13 body edited to the corrected scope
- `R CMD check`: 0 errors, 0 warnings, 0 notes (on the enc2utf8 version)
- code-check round 1: one bug, confirmed: in a C locale `enc2utf8()` rewrites `é` as
  `<c3><a9>`, so the returned path names no file. Replaced by `sort_bytes()`, which keeps the
  strings; two C-locale tests fail on the old fix and pass on this one
- code-check round 2: Clean (sort_bytes() matches the old radix sort on every input it accepted)
- code-check round 3: two bugs in a C locale, confirmed: fs stats a non-ASCII "unknown" path
  as `<c3><a9>` (type NA: a link read as a file, a FIFO hangs) and fails on a non-ASCII folder.
  Tried marking paths UTF-8 for fs (`path_for_fs()`); fs's listing still mangles names inside a
  folder, so C-locale support needs a listing without fs: reverted, scoped the NEWS, roxygen
  and test to a UTF-8 locale, and moved the enumeration into the owed follow-up
- code-check round 4 (enumeration): every place round 3's mechanism reaches is (a) returned
  as given, (b) locale-independent, or (c) wrong only outside a UTF-8 locale and named in the
  owed follow-up; two (c) places were missing from it (`check_text()`'s `trimws()`, a
  UTF-8-marked link under C) and were added. Also fixed: the C-locale test errored when the
  whole session runs in C; NEWS "aborted" -> "could abort"; #13's Proposed Solution still
  described `enc2utf8()`. Loop ended on the enumeration
- Filed #17, the follow-up for non-ASCII paths outside a UTF-8 locale
