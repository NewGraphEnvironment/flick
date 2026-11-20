## Outcome

`flk_index_read()`, the `check` functions and `flk_index_link()` now read non-ASCII text the same
in every locale, a C or POSIX one (a job with no `LANG`) included (#17), and a socket or block
device is a row that says what it is instead of a folder that "could not be opened" (#14). The
design rests on measurement: base R passes an "unknown" string's bytes through in any locale, fs
answers a type lookup right only on a copy marked UTF-8 and never lists names right, so names
come from `list.files()` and fs is asked only types and whether a folder opens; text is held as
its bytes (`text_native()`) before any comparison; ExifTool gets an ASCII link where exiftoolr
would rewrite the path; case is folded under a UTF-8 locale switched in for the call. #15 (the
resolved-path column) was planned here and moved to its own PR, since its column waits on
NewGraphEnvironment/crate#78. Settled findings are in `research/encoding.md` ("In a C or POSIX
locale").

## Measurement

- In a C locale (R 4.5.2, fs 2.1.0, macOS), every base R file call tried kept a non-ASCII
  name's bytes; `fs::file_info()` gave type `NA` on the name as listed and the right type on a
  copy marked UTF-8; `fs::dir_info()` listed `é.jpg` as `<c3><a9>.jpg` either way. Switching
  `LC_CTYPE` in process gave the same answers as `LC_ALL=C Rscript`, so tests switch in process.
- On Linux (CI, ubuntu-24.04) `tolower()` in a C locale did not fold `É`; macOS did (R's own
  tables). The first CI run failed only that test, which set `fold_case()`'s design.
- macOS realpath of a file with two hard links named a path that does not exist (findings),
  which shaped the #15 plan: fill the resolved path only where it resolved to an existing file.
- Wrong turn kept: a first C-locale probe of `anyDuplicated()` on two marks of one string said
  they were equal; a second, with the strings made before the switch, said they were not (round
  2's finding). The first was put down to when the strings were made, but a later reviewer could
  not reproduce equality under any construction, so the cause of the first reading is not known:
  a test of it asserts the two marks differ before asserting the comparison.
- Tests: 529 in a UTF-8 session, 508 under `LC_ALL=C`; `R CMD check` 0/0/0 in both.

## Evidence

Plan review `review-17.md`; code-check `review-round1.md` to `review-round4.md`, its enumeration
`review-enumeration.md` and `review-verdict.md` (ended on an enumeration after a defect was found
inside round 2's fix). CI runs 44659016506 (fold failure) and 44659509355 (green).

## Owed

- #15 (Phase 5) once crate releases the column: NewGraphEnvironment/crate#78. Carried in #15's body.

Closed by: PR for branch `17-non-ascii-paths-outside-a-utf-8-locale-f` (#17, #14)
