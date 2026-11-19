# Task: A non-ASCII path not marked UTF-8 aborts flk_index_read() and the checks (#13)

`sort(method = "radix")` raises "Character encoding must be UTF-8, Latin-1 or bytes" on a string whose encoding is `unknown`, even in a UTF-8 locale. `list.files()`, `read.csv()` and `commandArgs()` return non-ASCII strings marked `unknown`, so `flk_index_read()` and every `flk_check_*()` abort with an unclassed error on such a path, and the rest of the set is not read.

## Context

R 4.5.2's radix `sort()` and `order()` abort on a non-ASCII string marked `unknown` when it
is the first non-missing element of the vector, or of `order()`'s first key; later keys are
compared by bytes and never abort (findings.md). `list.files()`, `read.csv()` and
`commandArgs()` return such strings. The places in flick that abort, measured on the unfixed
code:

- `index_list()`'s final sort (`R/flk_index_read.R:173`), for paths given marked `unknown`,
  and for a folder given with a trailing `/`: `join()` pastes onto it a name `basename()` has
  stripped of fs's UTF-8 mark, so flick's own listing reaches it too.
- the sort of the `flick_unlisted` warning's paths (`R/flk_index_read.R:159`), by the same route.
- `check_rows()`'s sort of each row's paths (`R/check.R:34`), which every check uses.

`check_order()` (first key `check`) and `flk_index_link()` (first key `checksum`) do not abort.

## Decided at the gate (owner approved the plan, 2026-11-19)

1. **Scope** (corrected after the Plan review disproved the first probe, 2026-11-19): the
   three sorts above, not `flk_index_link()` or the checks' `project`/`site`/`view`/`key`,
   which never reach a radix sort's first key. #13's body is edited to say so.
2. **Where: at the sorts.** `enc2utf8()` on what each of the three sorts receives, so the
   paths flick returns are marked UTF-8 whatever route they came by, and a future caller of
   the same helper cannot miss it.
3. **The non-ASCII file is made in the test, not shipped in `inst/testdata/`.** Test sources
   stay ASCII (`"é"`); tests skip where the locale is not UTF-8.
4. **Machine change: crate 0.20.0 -> 0.21.0 on this Mac**, which flick's DESCRIPTION has
   required since #11 (`pak::pak("NewGraphEnvironment/crate@v0.21.0")`).

## Phase 0: Environment
- [x] Upgrade crate 0.20.0 -> 0.21.0 (decision 4); suite green on the branch before any
      change (417 passes)

## Phase 1: Failing tests (restore-the-bug first)
- [x] `test-flk_index_read.R`: a non-ASCII name as `list.files()` gives it, first in the
      vector; paths and a folder marked `unknown` by hand; a folder given with a trailing `/`;
      a non-ASCII HEIC path through the ExifTool backend
- [x] `test-flk_check_duplicates.R`, `test-flk_check_read.R`, `test-flk_check_views.R`: rows
      read back from a CSV (paths come back `unknown`) give the same rows as the rows themselves
- [x] Run them on the unfixed code: all seven fail with the encoding error. Two first drafts,
      for `flk_index_link()` and views with non-ASCII sites, passed unfixed and were dropped
      (decision 1)

## Phase 2: Fix
- [x] `R/flk_index_read.R`: `enc2utf8()` in `index_list()`'s two sorts
- [x] `R/check.R`: `enc2utf8()` in `check_rows()`'s sort of `paths`; comments say why
- [x] Phase 1's tests pass; whole suite, `lintr::lint_package()`, `devtools::document()`

## Phase 3: Docs and issue
- [x] Roxygen: `flk_index_read()`'s `path` column and the checks' `paths` are marked UTF-8
- [x] NEWS.md bullet under the development heading
- [x] Edit #13's body to the corrected scope (decision 1)

## Owed at the end (reported, done after merge)

- [ ] File a follow-up: on Linux a file name whose bytes are not valid UTF-8 makes
      `tolower()` in `flk_check_duplicates()` abort and `regexpr(perl = TRUE)` /
      `grepl(fixed = TRUE)` warn (Plan review; APFS cannot hold such a name, so not probed here)

## Validation

- [ ] Tests pass
- [ ] `/code-check` clean (once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved: every new test fails on the unfixed code with "Character encoding
must be UTF-8, Latin-1 or bytes" and passes after the fix. `devtools::check()` before the PR.
