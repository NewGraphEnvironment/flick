# flick#1: scaffold flick to NGE package conventions

## Outcome

flick is a package with no functions: DESCRIPTION, an MIT licence, a testthat suite of one
test (the installed Description opens with the tagline), README, NEWS, a hex sticker, CI that
runs R CMD check and builds the pkgdown site without ever deploying it (`deploy: false`, and
the job has no `contents: write`), the citation (`inst/CITATION`, `CITATION.cff` and its
update workflow), `.claude/visibility` set to internal, and a `CLAUDE.md` that records the
boundary: files on disk in, rows for crate's photo table out, no store (our storage package holds storage).
The tagline is "Photos and their metadata, offline: organise, clean, check"; "Field" was
dropped at the plan gate, and the GitHub About and the package-boundaries umbrella were edited to match. Our conventions repository's
registry row is a pull request in our conventions repository. The plan was parked at the gate and resumed
the same day.

What was learned: the scaffold was copied from our detection package's, and that is how wrong facts got in.
`/code-check branch` ran four rounds. Round 1 found two CLAUDE.md claims about the photo-lifecycle issue copied
from the package-boundaries umbrella: it "puts" the lifecycle in our storage package, and its resolver matches by checksum. In fact
the issue only proposes our storage package, and `photo_index()` matches by lowercased basename. Round 3
named the mechanism, a claim restated from a document instead of read from its source. It
checked 44 claims and found three more: our detection package's privacy condition in the README, a false
`create_package()` reason in `dev/dev.R`, and a tagline list missing CLAUDE.md's own line. One
imprecision sat inside round 1's own fix. Round 4 re-walked the table and closed it.
The package-boundaries umbrella's checksum sentence was corrected too.

## Measurement

- **R 4.5.2 reads no NEWS entries under `# flick (development version)`:**
  `tools:::.build_news_db_from_package_NEWS_md()` returns NULL for it, and `check()` notes it.
  `# flick 0.0.0.9000 (development version)` parses, and `/gh-pr-merge` still reads it as a
  development heading. Before the change `check()` gave 0/0/1, after it 0/0/0. Our detection package's `main`
  carries the version-less heading, so our detection package has the same NOTE.
- **usethis 3.2.1 `create_package()` does not prompt in a non-empty directory:** run
  non-interactively on a directory holding `planning/`, it wrote its files.
- **Our conventions repository's README render took 11 minutes** locally (23:40Z to 23:51Z). On the conventions repository's registry pull request the
  `readme` job took 10m54s.
- **On the PR head before CI:** `check()` 0/0/0. The tarball's top level is exactly
  DESCRIPTION, LICENSE, NAMESPACE, NEWS.md, README.md, R/, man/, inst/ and tests/. The
  sticker is byte-identical across runs. The Rd, NAMESPACE, CITATION.cff, logos and CLAUDE.md
  regenerate with no diff. The favicons were not regenerated, since that would send the
  sticker to realfavicongenerator.net a second time. `citation("flick")`, read from a
  temporary-library install, gives key `flick` with the firm as organization.

## Owed

- Merge of the flick PR (`/gh-pr-merge`) and of our conventions repository row PR: separate instructions
- After the merge: R CMD check, pkgdown and `Update CITATION.cff` green on `main`, the
- The next two flick issues from the package-boundaries umbrella: the names, boundary and dependency survey
- A our detection package issue: `data-raw/dependencies_candidates.csv` gains flick now its repo exists,
- A our detection package issue for the NEWS heading NOTE (Measurement, above), drafted and not yet filed

Each of the first four continues in `task_plan.md`'s "Owed at the end".

Closed by: the PR from branch `1-scaffold-flick-to-nge-package-convention` (`Fixes #1`)
