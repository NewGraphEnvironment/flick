# Code-check review, round 2: flick `git diff bedc9a0...HEAD` (HEAD 3106b5d)

## Checklist read

- **code-check.md**: read the full prose of all 14 H3s under `## Mechanisms`, table rows skipped. Standalone rules checked against the index only, since nothing in the diff reaches past it: "A link to a repo-hosted artifact must be *tracked*, not merely present" (README links go to NEWS.md, CITATION.cff, LICENSE.md and man/figures/logo.png, all tracked), "Bare `y`, `n`, `on`, `off`, `yes`, `no` are booleans in YAML 1.1" (no bare booleans-by-accident in the workflows or `_pkgdown.yml`), "Secrets in Committed Files" (none). 0 standalone or Security headings read in full; 24 not read (index only).
- **code-check-r.md**: read in full "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`R CMD build` ships the `.git` FILE when you build from a worktree", "`.Rbuildignore` has no comment syntax — every line is a live regex", "`cffr::cff_create()` writes a CRAN DOI for any package that shares a name with a CRAN package", "Regenerated binaries churn git even when nothing changed", "A `data-raw/` script must load the source tree, not the installed package", "testthat's failure snapshots land in `tests/` and ride in on `git add -A`", "Under `R CMD check`, tests run from a temp dir against the INSTALLED package". 8 read, the rest (index only) not read.
- **code-check-shell.md**: no shell script in the diff; the workflow shell lives in flows. 0 read, all index-checked.
- **code-check-spatial.md**: nothing spatial. 0 read, all index-checked.

## Checks run

- **Round 1's fix (3106b5d, CLAUDE.md above the marker)**, checked against its sources:
  - the photo-lifecycle issue body (fetched today): the lifecycle "**probably** belongs in our storage package" and is filed in our trip-reporting repo "deliberately … Say the word and it moves". The new wording "the photo-lifecycle issue proposes the move-off-Mergin lifecycle (move, verify before delete, record where each photo went) go there too" matches. The three named steps ("Verify before delete", "Record the move", move) are in its sketch.
  - `photo_index()` on our trip-reporting repo origin/main (`scripts/gis/mergin_data-harvest.R`): `split(seq_along(paths), tolower(basename(paths)))`, lookup `index[[tolower(basename(ref))]]`. No checksum anywhere. "matches photos by lowercased basename today" holds.
  - "the photo-lifecycle issue's first piece": `photo_index()` was first written for the photo-manifest issue (276135d). A pull request in our trip-reporting repo, merged, rewrote it for the photo-manifest and photo-lifecycle issues: it indexes archive roots and reports `project`/`archive`/`absent`, which is the photo-lifecycle issue's piece 1. The present resolver is that issue's first piece as shipped, so the parenthetical holds.
  - "a resized copy sharing an original's basename defeats" it: the index is keyed by basename alone, and the dedupe (`f[!(f %in% paths)]`) is on full paths, so an original and a `photos_resized/` copy sharing a basename collide on one key (`n_match > 1`). Holds. The photo-lifecycle issue's own sketch names the same hazard.
  - "our conventions repository's registry row (its registry pull request)": The registry pull request is open on branch `flick-ecosystem-row`, touching `ecosystem.yml` and `README.md`. Its row carries the tagline verbatim. An open PR as the reference was accepted in conventions.md.
  - "The tagline is written in seven places": DESCRIPTION Title and Description, the test literal, README, GitHub About ("Photos and their metadata, offline: organise, clean, check", PRIVATE), the package-boundaries umbrella's flick row, and the registry pull request's `ecosystem.yml` row. All seven agree.
  - The package-boundaries umbrella's line-66 row now says the same as CLAUDE.md about the resolver (basename today, checksum as the separator). The two no longer disagree, and neither says more than our trip-reporting repo's code.
- **flows `v1`**: still at e2f6fd3. The `r-citation-cff.yaml` recipe drops CRAN-namesake DOIs and takes `Config/DOI` (absent here). The caller's workflow-level `contents: write` is inherited by the called job. The caller sets no concurrency group, as the shared workflow asks.
- **Re-read of the full contents of every changed file** at HEAD:
  - `.Rbuildignore` holds `^\.git$`, `^planning$`, `^dev$`, `^data-raw$`, `^\.claude$`, `^research$`, `^CITATION\.cff$` and `^pkgdown$`, with no comment lines.
  - `.gitignore` covers testthat's `_problems/` and the `testthat-problems.rds` file.
  - `inst/CITATION`'s URL split `",\\s*"` handles the newline-continued `URL:` field.
  - The test reads `utils::packageDescription("flick")`, which resolves under both `load_all()` (loaded namespace path) and an installed check, and uses no undeclared `::` package.
  - `make_hexsticker.R` reads only DESCRIPTION, never the package namespace. Its logo is committed, so the download branch does not run on a fresh clone.

## Findings

## Clean
No issues found. Round 1's fix is accurate against the photo-lifecycle issue's body and our trip-reporting repo's `photo_index()` on origin/main. The code, the build configuration, the workflows and the citation files are unchanged since round 1 and remain clean.
