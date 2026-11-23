# Findings — Scaffold flick to NGE package conventions (#1)

## Issue context

**If we do it:** the package starts with the structure, checks, docs and citation every NGE package carries, so the photo functions land in a working package. **If we never do:** each convention gets added by hand as it is missed, and the first function PR also carries the setup.

## Problem

`flick` exists as a private repo holding only `planning/`. Before its names and functions are settled it needs the package skeleton our conventions expect.

## Proposed Solution

- Package skeleton per our conventions repository `conventions/r-packages.md`: DESCRIPTION (with the tagline), NAMESPACE, `R/`, testthat, `.Rbuildignore` (including `^research$` and `^planning$`), LICENSE, README, NEWS.md, hex sticker
- `CLAUDE.md` through `/claude-md-init`, `.claude/visibility` set to `internal`: the repo stays private until it is proven reliable, abstract and robust (owner, 2026-11-15)
- CI and pkgdown set up but not published: R CMD check, and a site build that never deploys while the repo is private
- Citation: `CITATION.cff`, `inst/CITATION` so `citation("flick")` answers from DESCRIPTION, the `update-citation-cff` workflow that regenerates the `.cff` when DESCRIPTION changes on `main`, and a citation section in the README
- A `flick` row in our conventions repository's `ecosystem.yml` (kind `tool`, status `active`) and the README table it renders

The names, boundary and dependency survey, and the functions, are separate issues: the package-boundaries umbrella lists them and what each waits on.

Relates to the package-boundaries umbrella

## Measured at the gate (2026-11-15)

- **flick as it stands:** private, `main` at `bedc9a0`, only `planning/`; Pages off; About
  reads "Field photos and their metadata, offline: organise, clean, check" (to change, Phase 1).
- **Where the old tagline is written:** the About, and the package-boundaries umbrella's body twice (the flick row's
  subject; "field photos" in its our detection package's names-and-boundaries issue row). #1's body and our conventions repository's tracked files have none.
- **Tools installed:** usethis 3.2.1, devtools 2.5.2, roxygen2 7.3.3, testthat 3.3.2,
  pkgdown 2.2.0, cffr 1.4.2, hexSticker 0.5.1, lintr 3.3.0.1. Stale first-party installs
  (`check_pkg_stale.sh`): fresh, knowledge, link, ngr, a private package, spacehakr, our storage package (0.7.0 installed,
  0.13.0 on `main`), xciter. None is used by the scaffold.
- **CI cost, from our detection package's scaffold PR:** about 1.6 min (R CMD check) and 2.8 min (pkgdown build)
  per push. `flows` `r-cmd-check` defaults: `ubuntu-24.04`, 45 min timeout,
  `error-on: "warning"`, `--no-manual`.
- **CRAN:** `https://cran.r-project.org/web/packages/flick/index.html` is 404. The short
  `package=flick` URL answers 303 for any name, so it proves nothing.
- **Storage (owner's question):** our storage package's README says "our storage package owns the **store**, and nothing
  else"; `main` (0.13.0) exports `trp_backend_dir`, `trp_backend_s3`, `trp_store_key`,
  `trp_form_photos` (resolves a form's photo references against the files that exist) and the
  `trp_snapshot_*` family. The package-boundaries umbrella: "`ngr_s3_*` → our storage package, alongside the store it describes".
  The photo-lifecycle issue's piece 2: the move, verify-before-delete and archive lifecycle "probably belongs in
  our storage package". The photo-storage convention issue is the convention for where originals and resized copies live. Not read:
  our storage package's backend code, so whether the backends carry image files today is unconfirmed.
- **fpr's photo exports:** 22 `fpr_photo_*` on the installed fpr; the package-boundaries umbrella counts 12 as used.
  Which 12 is the survey issue's to list.

## Measured for the plan review (2026-11-15)

- **`flows` `v1` is a branch, at `e2f6fd3`.** In its `r-pkgdown.yaml` the deploy step (line 137)
  runs on `inputs.deploy && github.event_name != 'pull_request'`, so a pull-request run skips
  deploy whatever `deploy` is. The file declares no `permissions` of its own: the caller's
  job-level `contents: write` is what would grant the token write.
- **Our conventions repository's registry check fails on a live owner repo with no row** (`ecosystem_registry.py`
  lines 564 to 566). The scheduled run of 2026-11-15 (13:20Z) failed with "PROBLEM our detection package: an
  owner repo in neither `assets` nor `not_assets`", before our detection package's row merged. flick was
  created at 21:33Z and has no row, so the next scheduled run (cron `17 13 * * *`) fails the
  same way until the row lands. The check does not compare a row's tagline with the About.
- **flick's only open issue is #1.** No open our detection package issue names flick; our detection package's issue-7 archive
  README owes a re-measure of `data-raw/dependencies_candidates.csv` once flick's repo exists.
- **Templates against our detection package's copies:** our conventions repository's `templates/make_hexsticker.R` line 17 is 141
  characters and our detection package's copy carries `# nolint` on it; our detection package tracks
  `data-raw/nge-icon_white.png`; our conventions repository's `templates/pkgdown.yaml` opens "Build the pkgdown
  site, and deploy it from main." where our detection package's says deploy is off.
- **R here is 4.5.2**, and no `flick` is installed in its library.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| Claims copied from the package-boundaries umbrella and our detection package's scaffold, not read from their sources (the photo-lifecycle issue's storage-package home and checksum matching; our detection package's privacy condition in the README; "create_package() prompts in a non-empty directory", false for usethis 3.2.1, probed) | Code-check rounds 1 and 3: each claim checked against its primary source (44 in round 3's table) and corrected. The gate decision above repeats the `create_package()` reason; it stays as the record of what was decided, and this row corrects it |

## Measured on the branch head (2026-11-15, resume)

- **R 4.5.2's NEWS.md parser rejects `# flick (development version)`:**
  `tools:::.build_news_db_from_package_NEWS_md()` returns NULL for it, and `check()` notes
  "No news entries found". `# flick 0.0.0.9000` and `# flick 0.0.0.9000 (development
  version)` both parse (one entry, version `0.0.0.9000`), and the second still matches
  `/gh-pr-merge`'s `news_top_is_dev` pattern, so flick uses it. Our detection package's `main` carries the
  version-less heading (its post-merge `40aea88`), so our detection package's check carries the same NOTE.
- **The sticker run after `document()` makes the Rd stale:** roxygen adds the logo figure to
  `man/flick-package.Rd` once `man/figures/logo.png` exists. Regenerated and committed.
- **`flows` `v1`:** still `e2f6fd3a9424576768843fa8c7dfcf5efb7cc3aa`; `r-pkgdown.yaml` line 137
  is `if: inputs.deploy && github.event_name != 'pull_request'`; its header (lines 20-21) says
  the job inherits the caller job's token permissions.
