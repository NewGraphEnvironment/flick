# Task: Function names, families and boundaries, and a survey of the packages flick could build on (#3)

flick is scaffolded (#1) and has no functions. Nothing says how its functions are named or grouped, where flick stops and its neighbours start, or how candidate packages are chosen. These three are settled before any function is written.

Branch `3-function-names-families-and-boundaries-a`, cut from `origin/main` at `a1d3455`.

## Context

flick is a scaffold with no functions (#1). Nothing yet says how its functions are named or
grouped, where flick stops and its neighbours start, or how a dependency is chosen. Without
that, each function issue would pick its own names and whichever image or EXIF package its
author knows, and fpr's photo functions would move over with their hard-coded assumptions.
This issue settles all three before any function is written. It has no comments.

What exploration found:

- **A sibling package settled the same three things first**, and its work is the model: a
  names test over an internal vector of family stems, one pkgdown `reference:` section per
  stem, `research/boundary.md`, and a dependency survey of six scripts (measure, rule, two
  checks of the rule, a mutation table, a table writer) that measures a candidate list in
  about five and a half minutes with nothing installed. Four review rounds found 29 defects
  in those scripts; none moved a verdict.
- **fpr exports 22 `fpr_photo_*` functions** in `R/photo.R`, `R/fpr_photo_rename.R`,
  `R/fpr_photo_resize_batch.R` and `R/fpr_photo_amalg_cv.R`, about 900 lines. What they
  assume, read from the code: a fixed list of six views in the checks and the tile image;
  `data/photos/` and `getwd()` as the place photos live; fixed pixel sizes; `.JPG` forced on
  every output; duplicates found by EXIF time, model and ISO and removed with `file.remove()`,
  with no checksum; five `photo_extra` columns written out by hand; copies made with
  `overwrite = TRUE`; failures printed as alerts a caller cannot catch; defaults that name
  global objects. Its photo dependencies are `exifr` and `magick`.
- **Checksums in the neighbours:** crate's receipts carry SHA-256 for each file part; the
  package that holds the store records MD5 for its snapshot files and passes a source's own
  checksum through for photos; the field-data scripts match photos by lowercased file name.
- **Our package registry has 31 tool rows.** The package that holds the store is not one of
  them (it is registered as coordination), so the boundary walk adds it by name.
- **CRAN's package database has a `Deadline` field** (116 packages carry one today): the date
  by which CRAN has told a maintainer to fix check problems. That is a one-run measure of a
  check error that persists.
- Installed here: exifr, magick, digest, openssl, crate, bag, fpr, gh, httr2, jsonlite. Not
  installed: exiftoolr, camtrapdp. The survey needs none of them installed.
- `research/` does not exist; `^research$` is already in `.Rbuildignore`.

## Decided at the gate (owner, 2026-11-15)

1. **Stems: `index`, `check`, `organise`, `derive`, `sheet`.** `sheet` replaces the issue's
   `document`, which collides with `fpr_photo_document_all()` (it lists files) and with
   `devtools::document()`.
2. **The survey scripts are copied into flick's `data-raw/`**, changed only where they name
   the package they came from, so flick can measure again on its own once public. Two copies
   then exist; what had to differ is recorded in the dependency-rule proposal, where a shared
   home is decided.
3. **Checksum: SHA-256.** crate's receipts already carry it for file parts, so a photo row's
   checksum goes into a receipt with no second hash.

From the issue, with no reason found against them: prefix `flk_`, word order
`flk_<family>_<detail>` (our other packages also put the stem second).

Mine, not asked (mechanism or a conventional default):

- `organise` keeps the tagline's spelling. The tagline's "clean" gets no stem: it is what
  `check` reports and `organise` or `derive` then acts on.
- All 22 of fpr's photo exports are mapped, not only the 12 in use; an unused one gets a row
  saying it is not carried and why.
- **The rule that bars a candidate from use is fixed here, before any measurement is read.**
  It is the sibling survey's six clauses with one change that survey asked for. A candidate
  is ruled out of *use* by any one of: no public source, no stated licence, or a licence that
  bars redistribution or commercial use; archived, or the repo measured is a fork or mirror
  and not the package's home; **a CRAN check ERROR on any platform together with a CRAN
  fix-by deadline** (was: an ERROR on the day measured, which barred rlang and lme4 for one
  bad day); no commit by a person in 12 months and no CRAN publication in 24; something the
  user installs apart from R packages, which makes it wrap at most; not on CRAN, unless it is
  our own. A clause that cannot be tested is untested, never a pass. One consequence is known
  before measuring, from the issue itself: a package that needs ExifTool can be wrapped but
  not imported.
- Verdicts are use (in `Imports`), wrap (flick's function is the interface, the package a
  backend in `Suggests`) or build. No package is installed and no machine change is made:
  the survey reads CRAN, r-universe, Codecov and GitHub over HTTP from `data-raw/`. flick's
  own functions still never touch the network.
- Nothing is posted outside our repos. The crate issue is drafted and shown, not filed. (It was
  filed on 2026-11-16, after the review, on the owner's word.)
- The plan review runs in the background once the baseline is committed; `/code-check branch`
  runs once over the branch before the PR.

## Phase 1: Names and families

- [x] Add `tests/testthat/test-names.R`: every export matches
      `^flk_(<stems>)_[a-z0-9]+(_[a-z0-9]+)*$`, with a second test that the check tells
      known on-scheme names from off-scheme ones (`flk_bogus_x`, `index_read`, `flk_index`,
      `flk_index_`, `flick_index_read`, `flk_index_Read`, `flk_indexes_x`). Show the export
      test red with a temporary bad export, then remove the export.
- [x] Hold the stems in one internal vector, `flk_families`, in `R/flick-package.R`, which the
      test reads.
- [x] Add one `reference:` section per stem to `_pkgdown.yml`, selected by
      `starts_with("flk_<stem>_")`. Run `pkgdown::check_pkgdown()`.
- [x] Write "Names and families" above `CLAUDE.md`'s marker: the prefix, the rule, the stem
      table (what each family holds, one name of that shape), and that a function fitting no
      family is a question for the owner, since a new stem is a new family.

## Phase 2: The boundary, and where each inherited job goes

- [x] Count the callers of each of fpr's 22 `fpr_photo_*` exports across our repos (code search
      over default branches, confirmed in local clones), and record the method. Reconcile with
      the issue's "12 in use: eight called, four named"; correct #3's body if the count differs.
- [x] Map all 22 to a family and the shape of the redesigned function, or to the reason flick
      does not do it, with what the old code assumed or got wrong and the case a test must
      cover. Map the photo-matching job in the field-data scripts the same way, in words.
      A job that fits no stem goes to the owner as a question; no stem is added here.
- [x] Walk every tool row of our package registry, plus the package that holds the store and
      the packages the umbrella issue plans. For each, read its exports and the project part
      of its `CLAUDE.md`, match them against flick's subject (photo, image, exif, metadata,
      resize, checksum, camera, media, rename, duplicate, thumbnail, file) and read the hits.
- [x] Write `research/boundary.md`: the one-subject statement, each public tool by name with
      its relation to flick (no overlap, flick reads what it wrote, flick hands rows to it),
      the private ones counted and described in words, and the job map.
- [x] List what flick needs the photo table to carry, each column with the job that needs it:
      the issue's eight (record id, site, view, path, checksum, time, GPS, size), SHA-256 as
      the checksum, and whatever the job map adds (for example which original a resized copy
      came from). Compare it with the Camtrap DP media table.
- [x] Draft the crate issue for the photo-table schema to the public standard. Shown in the
      final report; not filed here.
- [x] Update `CLAUDE.md` above the marker: the Boundary section, and the "Scaffold only" line
      in Repository Context.

## Phase 3: The rule first, then the measurements

- [x] Copy the six survey scripts and the log directory's README into `data-raw/`, changing
      only what names the package they came from. Each header says in words where it was
      adapted from and when. Record every changed line in `findings.md`.
- [x] Change the CRAN clause in `data-raw/dependencies_rule.R` to the one above, read the
      `Deadline` field in the measuring script, and extend the rule's known-answer check and
      its mutation table to cover the changed clause. **Commit the rule before the first
      measuring run.**
- [x] Amend the rule for what the plan review found, still before any measuring run: `Perl`
      as an install word, a repository that is not public as no public source, and an unread
      deadline as untested (review B2, G1, G6).
- [x] Run the rule's known-answer check and its mutation table after the first measuring run:
      they read the measured CSV (review B1).
- [x] Write `data-raw/dependencies_candidates.csv`: roles metadata, images, checksums,
      camera-trap media, files, argument checks and our own. Start from the issue's list
      (exifr, exiftoolr, magick, digest, openssl, camtrapdp, crate, bag), add what fpr's photo
      functions import, and add what a search per role turns up. Every role gets a "build our
      own" row, and base R counts as one (`tools::md5sum()` for checksums).
- [x] Run `data-raw/dependencies_measure.R` in one process, writing
      `research/dependencies.csv` and a log under `data-raw/logs/dependencies_measure/`. Run it
      a second time and compare every field that does not depend on the clock.
- [x] Run the forced-failure check on three candidates, so a failed read is seen to be written
      as missing and never as a zero or an absence.
- [x] Spot-check three candidates' rows by hand against their CRAN and GitHub pages.

## Phase 4: Recommend

- [x] Read NEWS by hand for breaking changes, for the candidates recommended use or wrap, and
      record what was read (moved here by the plan review, O2: the verdicts come first).
- [x] Give each "build our own" row a written scope, and class every required item the rule
      has no word for (review G2, G4).

- [x] Write `research/dependencies.md`: provenance header (verified date, issue, produced by,
      log prefix), how to measure again, the rule, then one row per candidate with its
      measurements and a use, wrap or build verdict with the reason. Its tables are written
      from the CSV by the table script, not by hand.
- [x] Mark the metadata and image verdicts provisional: this survey measures maintenance,
      build quality and licence, and the family issue that reads real photos confirms or
      replaces each one with a test on fixture files.
- [x] Write `research/README.md`: the index and the naming line.
- [x] Add a pointer to `research/README.md` above `CLAUDE.md`'s marker, with "read the survey
      before adding a dependency".

## Phase 5: Carry the decisions to what depends on them

- [x] File one function issue per family, to the public standard. Each opens with what
      changes if we do it and what happens if we never do, names the old functions whose jobs
      it covers, what that code assumed or got wrong, the test that shows the new function
      handles that case, and what it waits on:
  - "`flk_index_*`: read photos and their metadata into rows" (waits on the photo-table
    schema in crate);
  - "`flk_check_*`: report missing views, duplicates and unreadable files";
  - "`flk_organise_*`: rename photos and sort them into folders";
  - "`flk_derive_*`: resized and converted copies" (waits on the photo storage convention);
  - "`flk_sheet_*`: one image made from many photos".

  The waits are confirmed against Phase 2's job map before filing.
- [x] Edit #3's body so it reads as decided: the stems, SHA-256, the measured caller count,
      and the paths of the two research files.
- [x] Edit the umbrella issue's flick rows (names and boundary settled, function issues by
      number), and add to the dependency-rule proposal what a second survey found, including
      that two copies of the scripts exist and what differed between them.
- [x] Attach the function issues to an open umbrella track if one fits.

## Owed at the end (reported, done after merge)

- [ ] The merge (`/gh-pr-merge`): a separate instruction.
- [x] The crate issue for the photo-table schema: drafted and shown; filed on the owner's word.
      Filed 2026-11-16 as NewGraphEnvironment/crate#67.
- [ ] One home for the survey scripts: decided in the dependency-rule proposal, not here.
- [x] Whether flick deletes the duplicates a check finds or only reports them: the owner's
      call, asked in the final report and recorded as open in `research/boundary.md` and #6.
      No job was left without a family. Answered 2026-11-16: report only.
- [ ] Whether a CRAN fix-by date alone should bar a candidate (48 packages had one with no
      check error on the day): the owner's call, asked in the final report.
- [x] #4's body names the crate schema issue by number once it is filed.

## Plan review (2026-11-16)

`planning/active/review-plan.md` holds the reviewer's findings and what each changed.

## Validation

- [x] Tests pass
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved:

- **Names test:** red with a bad export restored, green without it; the known-answer test
  rejects all seven off-scheme names.
- **pkgdown:** `pkgdown::check_pkgdown()` clean with the five sections and no topics.
- **Package:** `lintr::lint_package()` 0 lints; `devtools::test()`; `devtools::check()` 0
  errors, 0 warnings, 0 notes, as the scaffold left it; the tarball's top level unchanged
  (no `research/`, no `data-raw/`).
- **The rule:** its known-answer check and mutation table pass with the changed clause. The
  cases include an error with a deadline, an error alone, a deadline alone, a FAILURE with a
  deadline, the deadline unread and the checks unread; the mutants include the old clause
  restored, a deadline alone barring, and an unread deadline passing. The commit that first
  adds `research/dependencies.csv` descends from the rule's commits, and any later change to
  the rule is listed with whether a `rule_out` cell moved.
- **Survey:** the script runs end to end in one process; a second run reproduces every field
  that does not depend on the clock; three rows agree with a hand check; each forced failure
  is written as missing.
- **Boundary:** `research/boundary.md` accounts for every tool row in the registry, counted
  against the file, and for all 22 of fpr's photo exports, counted against its `NAMESPACE`.
- **Public standard:** the `git grep` in `CLAUDE.md` ("Write for the day flick goes public"),
  with "camera-trap" excluded, finds no private repo's name in any file this branch changed
  other than `CLAUDE.md`, in the branch's commit messages or in the PR body; each new issue
  body is read for hosts, clients and project names before filing.
- **CLAUDE.md:** nothing below the marker moved (`git diff` of the part below it is empty).
- **Issues:** each filed or edited body re-read from GitHub afterwards.
