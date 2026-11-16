## Outcome

flick now has a naming scheme, a boundary, and a measured answer for every package it could
build on, before any function is written. Functions are named `flk_<family>_<detail>` with
five stems (`index`, `check`, `organise`, `derive`, `sheet`); a test fails on an export off
the scheme, another holds the pkgdown sections to the stems. The boundary is one subject:
photos on disk in, rows for a photo table in crate out, no store and no network.
[`research/boundary.md`](../../../research/boundary.md) checks every tool in our registry
against it, says what flick would contradict, maps all 22 of fpr's photo functions to a
family with what each got wrong, and lists the columns the photo table needs.
[`research/dependencies.md`](../../../research/dependencies.md) holds the survey: flick takes
digest, fs, tibble, dplyr, chk, cli and crate; magick for images and exif, with exiftoolr
wrapped, for metadata are provisional until tested on real photos. One issue per family is
filed (#4 to #8), and `draft_crate_issue.md` here is the schema issue for crate, not filed.

Decided by the owner at the plan gate (2026-11-15): the stems, with `sheet` in place of the
issue's `document`; the survey's scripts copied into flick's `data-raw/`; SHA-256 as the
checksum.

Learned:

- **The issue's "12 in use" was 16.** The earlier count searched for `name(`, which does not
  see a function passed by name. Four functions it marked unused are still called.
- **flick writes no matcher.** The package that holds the store already reports photo
  references and files in both directions from a file listing; flick's rows are that listing.
  A neighbour's function that removes a photo's metadata is a photo job and moves to `derive`.
- **A rule is only as good as its word list.** As copied, the survey's rule had no word for
  Perl, so the two packages that need ExifTool would have passed as importable. A plan review
  caught it before anything was measured.
- **The sentences drift unless they are written last.** Five review rounds found 34 defects
  and none moved a verdict. From round 2 on, each round's findings sat inside the previous
  round's fixes: counts written before the file they counted stopped changing, a figure that
  was never measured, "none marked" written from the top of a NEWS file. What ended it was
  scripts first, runs second, prose last, each number copied from a log or filled in by a
  script, and a script that stops when the document disagrees with its count.
- **An unsaved count is a guess.** The first count of who calls fpr's functions was a one-off
  search. Asked for a committed producer, the script that replaced it differed in most rows,
  and its own first version read a failed search as "no caller".

## Measurement

- **Survey:** 30 packages in 8 roles, 61 columns; 28 on CRAN, all 30 with a public repository
  read. Three measuring runs: the second differed from the first in 2 of 2,257 cells (a
  coverage service answered the second time), the third from the second in none.
- **The rule:** 3 of 30 ruled out of use (exifr, exiftoolr, camtrapR), no clause untested on
  any row. Counting a CRAN check error only where CRAN has set a fix-by date kept five
  candidates the clause as copied would have barred (dplyr, purrr, stringr, rlang, cli). On the
  day, 116 of 25,784 CRAN packages had a date: 68 with an ERROR or FAILURE, 48 with neither;
  555 had an ERROR or FAILURE and no date.
- **Checks on the rule:** 87 of 87 known answers; 103 of 103 restored defects noticed.
- **Checks on the measuring script:** 12 reads; each of the 10 that fill a column made to fail
  on every one of three candidates it is made for, each row as modelled. Three defects planted
  in the table script, each of which an earlier version of the check passed, now fail it.
- **Callers:** 16 of fpr's 22 photo functions have a caller across 175 repositories read; the
  four beyond the issue's twelve are called only in repositories named for 2021 to 2023.
- **Checksums:** base R (from 4.5.0), digest, openssl, secretbase and cli give the same
  SHA-256 for a png and for 50 MB of seeded bytes.
- **Package:** `devtools::test()` 6 pass; `lintr` 0 lints; `check_pkgdown()` clean;
  `devtools::check()` 0 errors, 0 warnings, 0 notes; the built package's top level is
  unchanged.
- **Reviews:** a plan review and five code-check rounds (9, 6, 9, 7 and 3 findings), six
  reviewer agents. Round 3 enumerated 211 statements: 190 held, 7 were contradicted, 14 had
  no committed producer. The last fix was not read by a reviewer; `findings.md` has the six
  planted faults that stand in for one.

## Evidence

`data-raw/logs/dependencies_measure/20261116_*`: the measuring run, the forced failures, the
mutation table and the checksum comparison. `data-raw/logs/callers_count/20261116_*`: who
calls each fpr photo function. The measurements are `research/dependencies.csv`.

## Owed

- The merge (`/gh-pr-merge`): a separate instruction.
- The crate issue for the photo-table schema: drafted and shown; filed on the owner's word.
- One home for the survey scripts: decided in the dependency-rule proposal, not here.
- Whether flick deletes the duplicates a check finds or only reports them: the owner's
      call, asked in the final report and recorded as open in `research/boundary.md` and #6.
      No job was left without a family.
- Whether a CRAN fix-by date alone should bar a candidate (48 packages had one with no
      check error on the day): the owner's call, asked in the final report.
- #4's body names the crate schema issue by number once it is filed.

Closes #3, from branch `3-function-names-families-and-boundaries-a`.
