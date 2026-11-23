# Code-check round 3: flick#1 scaffold (`git diff bedc9a0...HEAD`, HEAD 1ed5bde)

## Checklist read

- **code-check-r.md** (121 index headings): read in full "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`R CMD build` ships the `.git` FILE when you build from a worktree", "`.Rbuildignore` has no comment syntax", "Under `R CMD check`, tests run from a temp dir against the INSTALLED package", "testthat's failure snapshots land in `tests/`", "`cffr::cff_create()` writes a CRAN DOI", "Reproducibility", "A `data-raw/` script must load the source tree", "`lintr` also resolves against the installed package". 112 not read (index only; no tool, shape or pattern of theirs in the diff).
- **code-check-shell.md** (71): none read in full. The diff has no shell script; the workflow `run:` steps live in flows, not in this diff. 71 not read.
- **code-check-spatial.md** (94): none read; no spatial code. 94 not read.
- **code-check.md** (38): all 14 H3s under `## Mechanisms` (prose, tables and evidence skipped), plus "Documentation Staleness", "A link to a repo-hosted artifact must be *tracked*, not merely present", "Bare `y`, `n`, `on`, `off`, `yes`, `no` are booleans in YAML 1.1". 21 not read.

## The mechanism behind round 1

A claim about another system was **transcribed from a document that had already restated it**
(the package-boundaries umbrella's wording, a sibling package's file) instead of read from that system's own account
(the photo-lifecycle issue's body, our trip-reporting repo's code). The restatement reads as correct on its own, and nothing about it
looks stale, so re-reading the restatement confirms it. code-check.md, "A guard's scope, escape
hatches, and remedies": "a causal or historical claim about another system is settled by reading
that system's own account". The copy-from-the-detection-package route used to build this scaffold is the same
mechanism at file scale: every sentence copied from our detection package carries our detection package's facts, so each was checked
below against flick's own source. Three are wrong (findings 1 to 3); one is imprecise (note).

## Findings

- **[severity: fragile]** README.md:19-21 — "The repository is private until a well-tested release" is **our detection package's** condition, carried over with the rest of the line from our detection package's README (the line is otherwise identical to our detection package's `origin/main` README). flick's owner decision is "private until it is proven reliable, abstract and robust (owner, 2026-11-15)": flick#1's body, CLAUDE.md:3-4, `pkgdown.yaml`:26-27, the package-boundaries umbrella's flick row and the conventions repository's registry pull request all say that. Our detection package's own `pkgdown.yaml` carries "until a well-tested release (owner, 2026-11-14)", which is where the README wording comes from. A reader of the README takes a release as the trigger for going public, which is not the decision. The same paragraph says "its functions change between releases", also our detection package's sentence, while README:11 says flick has no functions and there are no releases.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** dev/dev.R:4-6 — "written by hand from our detection package's, since usethis::create_package() prompts in a non-empty directory" is false for the installed usethis 3.2.1. `create_package()` prompts only in `challenge_nested_project()` (the *parent* directory is inside a project) and `challenge_home_directory()`; `create_directory()` returns silently when the directory exists; `check_directory_is_empty()` is called only from `create_from_github()`. Probe: `usethis::create_package(<dir holding planning/active/task_plan.md>, open = FALSE)` in a non-interactive `Rscript` wrote DESCRIPTION, NAMESPACE, R/ and the .Rproj and returned with no prompt (any `ui_nah()` would have errored non-interactively); `proj_find("<projects dir>")` is NULL, so the nested prompt would not fire for flick either. The sentence is copied from our detection package's `dev/dev.R`:5 ("from flooded's, since usethis::create_package() prompts in a non-empty"), and the same reason sits in task_plan.md's "Decided at the gate". The files themselves are fine; the recorded reason for hand-writing them is not, and the next scaffold will repeat it.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

- **[severity: fragile]** CLAUDE.md:22-25 — "The tagline is written in seven places, and they change together" lists DESCRIPTION Title, Description, the test literal, README, the About, the package-boundaries umbrella's row and `ecosystem.yml`, but **CLAUDE.md:3 is an eighth hand-written copy** ("Photos and their metadata, offline: organise, clean, check. An R package, …"). `git grep -i offline HEAD` outside `planning/` finds it beside the seven. A tagline change made by that list leaves CLAUDE.md's opening sentence stale. The other copies the grep finds are generated and follow on their own: `CITATION.cff` title and abstract (the update-citation workflow on a DESCRIPTION push to main), `man/flick-package.Rd` (`document()`), and our conventions repository's README table (rendered from `ecosystem.yml`).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

Note, not a finding: CLAUDE.md:44 "our trip-reporting repo's resolver (`photo_index()`, the photo-lifecycle issue's first piece)". `photo_index()` predates the photo-lifecycle issue: it was added in our trip-reporting repo `276135d5` (2026-09-04, "Fix the harvest photo resolver"), whose roxygen cites the photo-manifest issue. The photo-lifecycle issue's first piece is *teaching* it about archives, which has landed (`d9f6b023`, `44ffe336`, `cc6d090c`; `photo_archives()` cites the photo-lifecycle issue). The sentence's substance (matches by lowercased basename today) is right; "the photo-lifecycle issue's first piece" reads as if the photo-lifecycle issue introduced the resolver. The package-boundaries umbrella's flick-functions row has the same "the photo-lifecycle issue's resolver" phrasing, which is where it came from.

## Claim table

| claim | file:line | source | verdict |
|---|---|---|---|
| Private until proven reliable, abstract and robust (owner, 2026-11-15) | CLAUDE.md:3-4 | flick#1 body | true |
| Prefix `flk_`; umbrella is the package-boundaries umbrella | CLAUDE.md:4-5 | the package-boundaries umbrella Packages table | true |
| flick#1 built skeleton, checks, citation and our conventions repository's registry row (its registry pull request) | CLAUDE.md:12-13 | the conventions repository's registry pull request (open; adds flick row to `ecosystem.yml` and README) | true as accepted (PR open) |
| Names, families, boundary with bag, crate and our detection and table-serving packages and dependency survey are the next issue (the package-boundaries umbrella lists it) | CLAUDE.md:13-14 | the package-boundaries umbrella "to file, after the scaffold" row | true |
| Functions wait on the photo-storage convention issue's storage policy and crate's photo-table schema | CLAUDE.md:14-15 | the package-boundaries umbrella flick-functions row; the photo-storage convention issue title | true |
| Site builds in CI, never deploys: `deploy: false`, no `contents: write` | CLAUDE.md:16-17 | `pkgdown.yaml`:21-30; flows r-pkgdown.yaml@v1 (e2f6fd3) line 137 | true |
| Pages from a private repo is public | CLAUDE.md:17-18; pkgdown.yaml:27-28 | our conventions repository conventions/pkgdown-publishing.md "Repo visibility does not protect you" | true |
| Going public: deploy true, `contents: write`, Pages from `gh-pages`, flip visibility, publication flip (`/claude-md-init --public-clean`, comms purge) | CLAUDE.md:18-21; pkgdown.yaml:28-29 | flows r-pkgdown.yaml:138-143 (`branch: gh-pages`); flows header lines 16-21; comms_peers.md "Publication flip procedure" | true (peer-list removal n/a: flick is not a peer) |
| Tagline written in seven places | CLAUDE.md:22-25 | `git grep` of HEAD; About; the package-boundaries umbrella; the registry pull request | **false: eight hand-written (CLAUDE.md:3 omitted)**, finding 3 |
| Setup steps in `dev/dev.R`; sticker is `data-raw/make_hexsticker.R` | CLAUDE.md:26 | tracked files | true |
| flick works on files on disk, never touches the network (owner, 2026-11-15) | CLAUDE.md:32 | task_plan.md "Decided at the gate" | true (recorded owner decision) |
| Fetching is bag's | CLAUDE.md:34 | the package-boundaries umbrella bag row "Fetch public data and field files to disk" | true |
| our storage package owns the store; exports `trp_backend_dir`, `trp_backend_s3`, `trp_store_key`, `trp_form_photos` | CLAUDE.md:37-38 | our storage package origin/main NAMESPACE (0.13.0); our storage package README:17 | true |
| the package-boundaries umbrella sends `ngr_s3_*` to our storage package | CLAUDE.md:38 | the package-boundaries umbrella "What else moves" | true |
| the photo-lifecycle issue proposes the lifecycle (move, verify before delete, record where each went) go to our storage package | CLAUDE.md:39-40 | the photo-lifecycle issue "2. The durable capability probably belongs in our storage package" | true |
| Where originals and resized copies live is the photo-storage convention issue's convention | CLAUDE.md:40-41 | the photo-storage convention issue title | true |
| flick holds no store, no storage package of its own | CLAUDE.md:41-42 | task_plan.md gate decision (owner) | true |
| Checksum and path/store key are the intended seam with our storage package | CLAUDE.md:43-44 | the package-boundaries umbrella crate schema row (path, checksum) | true (stated as intent) |
| `photo_index()` is the photo-lifecycle issue's first piece | CLAUDE.md:44 | our trip-reporting repo `276135d5` (the photo-manifest issue), `d9f6b023`; the photo-lifecycle issue body | imprecise (see note) |
| `photo_index()` matches by lowercased basename; a resized copy sharing a basename defeats it | CLAUDE.md:44-46 | our trip-reporting repo origin/main `scripts/gis/mergin_data-harvest.R` `photo_index()` (`split(..., tolower(basename(paths)))`), `photo_manifest()` picks one path and reports `n_match` | true |
| our detection package takes detection records; camera images and metadata are flick's | CLAUDE.md:47-48 | the package-boundaries umbrella survey row; our detection package's names-and-boundaries issue "camera images and their metadata belong to flick" | true |
| Private until a well-tested release | README.md:19 | flick#1; our detection package README and our detection package `pkgdown.yaml` | **false: our detection package's condition**, finding 1 |
| Installing needs a token with access (`GITHUB_PAT`) | README.md:19-20 | pak reads `GITHUB_PAT` for private GitHub repos | true |
| Functions change between releases | README.md:20-21 | README:11; no tags/releases | false for now (our detection package boilerplate), finding 1 |
| CITATION.cff rendered as "Cite this repository" | README.md:30 | GitHub citation-file feature | true |
| MIT © New Graph Environment Ltd. | README.md:34 | LICENSE, LICENSE.md | true |
| Description opens with the tagline; "Under active development" | DESCRIPTION:2,11-12 | owner's tagline (task_plan gate; About; the package-boundaries umbrella) | true |
| ORCID 0000-0002-3495-2128, affiliation | DESCRIPTION:7-8 | same in our detection package, our table-serving package, crate, drift, flooded… DESCRIPTION | true |
| Files written by hand from our detection package's | dev/dev.R:4-5 | diff vs our detection package origin/main: `.Rbuildignore`, `.gitignore`, `.lintr` identical | true |
| create_package() prompts in a non-empty directory | dev/dev.R:5-6 | usethis 3.2.1 source; probe | **false**, finding 2 |
| make_hexsticker.R copied from our detection package's, logo line carries `# nolint` | dev/dev.R:9-10 | identical to our detection package's; differs from our conventions repository template only by `# nolint` | true |
| nge-icon_white.png is committed | dev/dev.R:10 | `git ls-files` | true |
| R-CMD-check.yaml copied from our conventions repository's templates/ | dev/dev.R:13 | identical to our conventions repository `templates/R-CMD-check.yaml` | true |
| `url` set because check_pkgdown() requires it | dev/dev.R:15-16 | pkgdown 2.2.0 `check_urls()`: `{.field url} is missing` abort | true |
| pkgdown.yaml copied from our detection package's with `deploy: false` and no `contents: write` | dev/dev.R:16-17 | diff vs our detection package: only the permissions block and comment differ | true |
| Favicons committed so no site build fetches them again | dev/dev.R:18 | pkgdown 2.2.0 `init_site()`: `if (has_logo && !has_favicons && !on_ci()) build_favicons()` | true |
| inst/CITATION and update-citation-cff.yaml copied from our detection package's | dev/dev.R:21-22 | identical to our detection package origin/main | true |
| Check runs on every PR and push to main | R-CMD-check.yaml:1 | its `on:` | true |
| Inputs: runs-on, timeout-minutes, error-on, extra-packages, build-args | R-CMD-check.yaml:6 | flows r-cmd-check.yaml@v1 inputs | true |
| Inputs: allowed-pages, deploy, extra-packages, runs-on, timeout-minutes; an allowed-pages entry is a decision the page is public | pkgdown.yaml:6-7 | flows r-pkgdown.yaml@v1 inputs and descriptions | true |
| No `contents: write`: token read-only, cannot push even if the gate changed | pkgdown.yaml:22-23 | caller `permissions: read-all`; flows r-pkgdown declares no permissions (header line 20) | true |
| Regenerates CITATION.cff from DESCRIPTION when it changes on main | update-citation-cff.yaml:1 | its `on:`; flows r-citation-cff.yaml@v1 | true |
| Tagline places change together (our conventions repository conventions/readme.md) | test-flick-package.R:1-3 | readme.md "Write the tagline, the description field, the GitHub About and the opening together" | true |
| The test holds the installed Description to the tagline | test-flick-package.R:2-3 | `utils::packageDescription()`; installed under R CMD check | true |

Mechanical checks (no finding): `.Rbuildignore` covers `^\.git$`, `^planning$`, `^research$`, `^dev$`, `^data-raw$`, `^pkgdown$`, `^CITATION\.cff$` and has no comment lines; `.gitignore` covers testthat's `_problems/` and `testthat-problems.rds`; README links target tracked files; CRAN has no `flick`, and the flows recipe strips a CRAN DOI regardless.
