# Plan review (#13), 2026-11-19

Plan agent, run in the background beside Phase 0; its reply, condensed here by the session,
with each finding's verdict.

- **B1 Blocker: a folder given with a trailing `/` still aborts after the planned fix.**
  `basename()` drops fs's UTF-8 mark and `join()` pastes onto a `/`-ended folder, so the
  listing reaches the sort with an `unknown` name. Confirmed by probe; fixed at the sort, with
  a test (`flk_index_read(paste0(dir, "/"))`).
- **B2 Blocker: decision 1's widened scope rested on a false probe.** A radix `order()`
  checks only its first key; `check_order()` and `flk_index_link()` never abort. Confirmed;
  scope narrowed to the three sorts, two draft tests that passed unfixed dropped, #13 edited.
- **G1 Gap:** `same_name` keys come out `unknown`; moot once the "marked UTF-8" claim went.
- **G2 Gap:** the views test lacked `skip_if_not_utf8()`; that test was replaced.
- **G3 Gap:** a literal `é` in `helper-photos.R`, against decision 3. Confirmed; now an escape.
- **A1 Assumption:** `list.files()` marks `unknown` on macOS and Linux, not perhaps on
  Windows: the assertion became a `skip_if_not()`.
- **A2:** identity holds across marks (`identical()`, `match()`). Accepted.
- **A3:** exiftoolr already applies `enc2utf8()` to its argument file; the plan's ExifTool
  sentence was dropped.
- **A4:** probed on R 4.5.2 only. Noted in findings.md.
- **Scope note:** byte-invalid names on Linux; carried into #17.
