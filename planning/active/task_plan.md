# Task: Scaffold flick to NGE package conventions (#1)

`flick` exists as a private repo holding only `planning/`. Before its names and functions are
settled it needs the package skeleton our conventions expect.

**Parked 2026-11-15: baseline only.** The owner approved this plan as a park, so no phase has
run. The run to the PR starts at the resume instruction in `progress.md`.

## Context

`flick` is the new package for photos and their metadata, wherever they come from (umbrella
a private issue, prefix `flk_`). The repo exists, private, holding only `planning/`
(root commit `bedc9a0` on `main`). Until it has a package skeleton, checks, a citation and a
registry row, no function issue has anywhere to land. The owner's instruction (2026-11-15):
start private until proven reliable, abstract and robust, and set the citation up in the
scaffold.

The model is [private repo]'s scaffold of the same day (a private issue, [private repo] PR #6, [private repo] PR
#868), read in full: every hand-written file, its archived plan and its lessons. #1 has no
comments.

- Work repo: `~/Projects/repo/flick`, branch `1-scaffold-flick-to-nge-package-convention` from
  `origin/main` (`bedc9a0`). A fresh clone no other session uses, so no worktree there.
- [private repo]'s registry row: its own worktree, `~/Projects/repo/soul-flick-row`, branch
  `flick-ecosystem-row`, clear of any other session's [private repo] worktree.

## Decided at the gate (owner, 2026-11-15, plan approval)

- **Tagline, Title and GitHub About** say the same thing: "Photos and their metadata,
  offline: organise, clean, check". "Field" is dropped (owner at the gate, 2026-11-15): the
  photos can come from an online camera-trap database or from anywhere. "Offline" stays and
  means flick never touches the network: fetching is bag's, and flick starts once the files
  are on disk. The About and a private issue still carry the old wording and are edited in Phase 1;
  #1 has no instance.
- **No functions and no `flk_` exports.** Names, the boundary with bag, crate, [private repo] and [private repo],
  and the dependency survey are the next issue; functions wait on a private issue and a crate
  photo-table schema. The README says so instead of describing what is not built.
- **Storage is not flick's, and gets no package of its own** (owner's question at the gate,
  2026-11-15). [private repo] is the store: on `main` (0.13.0) it exports `trp_backend_dir`,
  `trp_backend_s3`, `trp_store_key` and `trp_form_photos`; a private issue sends `ngr_s3_*` there and
  a private issue puts the move-off-Mergin lifecycle there. flick stays offline on files on disk and
  writes rows for crate's photo table; checksum and path or key are the seam. Where photos
  live is a private issue's convention. Read from [private repo]'s exports, README and help, not its backend
  code: whether the backends carry image files today is for the boundary survey to confirm.
  The scaffold is the same either way.
- **Private:** `.claude/visibility` internal, `deploy: false`, Pages off, no Zenodo DOI (it
  needs a public repo), no release or tag at `0.0.0.9000`.
- **R CMD check badge goes in the README**, as `readme.md` asks of the PR that adds the check.
  [private repo]'s scaffold left it out; flick follows the convention. It reads "no status" until the
  first run on `main`.
- **No "Protect main" ruleset** while a private issue is open: the ruleset in `r-packages.md` blocks
  nothing as written. [private repo] made the same call.
- **Files written by hand from [private repo]'s**, not `usethis::create_package()`, which prompts in a
  non-empty directory; `dev/dev.R` records it.
- **Actions minutes:** flick is private, so its CI spends them. [private repo]'s scaffold PR measured
  about 1.6 min for the check and 2.8 min for the site build, one runner each, per push.
- **`build_favicons()` sends the hex sticker to realfavicongenerator.net once.** Without the
  committed files every site build does it again.
- **No machine changes.** usethis, devtools, roxygen2, testthat, pkgdown, cffr, hexSticker and
  lintr are installed; none of the stale first-party installs is used here.
- **CRAN has no `flick`** (404, 2026-11-15), so cffr has no stranger's DOI to attach; the
  recipe strips one regardless.

## Changed by the plan review (2026-11-15, before the baseline)

One `Plan` agent read the approved plan against #1, [private repo]'s scaffold and [private repo]'s conventions.
Its report and the verdict on each finding are in `planning/active/review-plan.md`. What moved:

- **The [private repo] registry row is Phase 1, not Phase 5.** [private repo]'s daily check fails while a live
  owner repo has no row, and the row needs nothing from the package.
- **The scaffold README links no open issues.** #1 is flick's only issue and this PR closes it.
- **The R CMD check badge lands with the workflow** (Phase 3), and Citation goes before License.
- **The sticker script and `pkgdown.yaml` are copied from [private repo]'s,** not [private repo]'s templates: the
  template script fails lint on one long line, and the template workflow's header says it deploys.
- **`pkgdown.yaml` carries no `contents: write` while flick is private.** The shared workflow
  declares no permissions of its own and the deploy step is off, so nothing writes.
- **The deploy proof moved to the first run on `main`.** On a pull request the shared workflow
  skips deploy whatever `deploy` is, so a green PR run cannot show `deploy: false` works.
- **Proofs tightened:** run on the PR head, an exact allowlist for the tarball, `document()`
  once against a clean tree, the citation read from a temporary library.
- **Kept as it is, and stated:** the tagline says what flick is for before any function ships,
  which `readme.md`, "Describe nothing that is not fully built" counts as a claim. The owner
  set the wording at the gate, [private repo] carries the same, and the README opens by saying flick has
  no functions yet.

## Phase 1: [private repo]'s registry row, the About and a private issue ([private repo] worktree, its own PR)
- [ ] `ecosystem.yml`: `- repo: flick`, `kind: tool`, `tagline: "Photos and their
      metadata, offline: organise, clean, check"`, `status: active`, after `[private repo]`. If the row
      landed before the resume, confirm it and tick this
- [ ] `ecosystem_registry.py check` exits 0, then `render --readme README.md`; the committed
      block equals a fresh render and flick's row is in it
- [ ] [private repo] PR opened; worktree removed once it is pushed
- [ ] Re-read the GitHub About and a private issue's body, confirm neither moved since `findings.md`
      recorded them, then: About changed from "Field photos…" to the tagline, and a private issue's
      body edited to match (the flick row's subject, and "field photos" in its a private issue row)

## Phase 2: Package skeleton
- [ ] `DESCRIPTION`: `Package: flick`, Title "Photos and Their Metadata, Offline:
      Organise, Clean, Check", `Version: 0.0.0.9000`, `Date:` the day the scaffold is built,
      the canonical `Authors@R` block from `/citation-cff`, Description opening with the
      tagline and ending "Under active development.", MIT, `URL:` (GitHub repo, then the
      pkgdown address), `BugReports`, `Depends: R (>= 4.1)`, `Suggests: testthat (>= 3.0.0)`,
      testthat edition 3, `Encoding: UTF-8`, `Roxygen: list(markdown = TRUE)`, `RoxygenNote`
- [ ] `LICENSE` and `LICENSE.md` (`usethis::use_mit_license("New Graph Environment Ltd.")`)
- [ ] `.Rbuildignore` ([private repo]'s list: `^planning$`, `^research$`, `^CLAUDE\.md$`, `^\.claude$`,
      `^\.git$`, `^CITATION\.cff$`, `^pkgdown$`, `^dev$`, `^data-raw$`, `^\.github$`, …),
      `.gitignore` (with testthat's failure files), `.lintr`, `flick.Rproj`
- [ ] `R/flick-package.R` (`"_PACKAGE"`), then `devtools::document()` for `NAMESPACE` and
      `man/flick-package.Rd`
- [ ] `tests/testthat.R` and `tests/testthat/test-flick-package.R`: the installed Description
      starts with the tagline (testthat aborts on an empty test directory, so one real test)
- [ ] Hex sticker: [private repo]'s `data-raw/make_hexsticker.R` copied (it carries the `# nolint` the
      long line needs) and run, giving `man/figures/logo.png` and `logo_small.png`; the icon
      it downloads, `data-raw/nge-icon_white.png`, is committed with them
- [ ] `README.md` in `readme.md`'s section order: name and sticker, lifecycle experimental
      badge, tagline, an opening that says flick has no functions yet (no link to open
      issues), Installation (private-repo token note; functions change between releases, with
      an absolute link to `NEWS.md`; pin a release), License. Links to files the site does
      not publish (`NEWS.md`, `CITATION.cff`, `LICENSE.md`) are absolute. Citation lands in
      Phase 4, before License
- [ ] `NEWS.md`: development version, one line for the scaffold (#1)
- [ ] `dev/dev.R`: the setup steps as run

## Phase 3: CI and a pkgdown site that builds and never deploys
- [ ] `.github/workflows/R-CMD-check.yaml` from [private repo]'s `templates/` (calls `flows@v1`), and
      the R CMD check badge added to the README ahead of the lifecycle badge
- [ ] `.github/workflows/pkgdown.yaml` from [private repo]'s (header says deploy is off; `deploy: false`
      with the reason beside it: Pages from a private repo is public), without the job's
      `contents: write`
- [ ] `_pkgdown.yml`: `url:` and bootstrap 5 (`check_pkgdown()` needs the `url`)
- [ ] `pkgdown/favicon/` committed (`pkgdown::build_favicons()`), so no build writes them
      into the tree or fetches them again; any local site build comes after this commit

## Phase 4: Citation
- [ ] `inst/CITATION`: the `bibentry()` from `/citation-cff`, reading everything from
      DESCRIPTION, the firm as `organization`
- [ ] `CITATION.cff` by `/citation-cff`'s cffr recipe (firm as publisher in
      `preferred-citation`, no CRAN DOI, no `references:`), validated with `cff_validate()`
- [ ] `.github/workflows/update-citation-cff.yaml` (calls `flows@v1`, fires on a `DESCRIPTION`
      change on `main`)
- [ ] README "Citation" section, before License: `citation("flick")` and an absolute link to
      `CITATION.cff`

## Phase 5: CLAUDE.md and visibility
- [ ] `.claude/visibility` = `internal`
- [ ] `CLAUDE.md` above the marker: what flick is, private until proven reliable, abstract and
      robust (owner, 2026-11-15); scaffold only; the site builds and never deploys, and the
      steps for going public (`deploy`, the job's `contents: write`, Pages, visibility, the
      comms and CLAUDE.md scrub); the places the tagline is written, by name (DESCRIPTION
      Title and Description, the test's literal, README, the About, a private issue, the registry
      row); the seam with [private repo] and bag from a private issue, and with [private repo]: flick works on files on
      disk and holds no store
- [ ] `/claude-md-init` for the conventions below the marker

## Phase 6: Review, archive, PR
- [ ] Re-read `flows` `r-pkgdown.yaml` at the SHA `v1` names; record the SHA and the deploy
      step's `if:` line in `findings.md` (2026-11-15: `e2f6fd3`, line 137,
      `inputs.deploy && github.event_name != 'pull_request'`)
- [ ] `/code-check branch` on flick, three-round floor
- [ ] `/planning-archive`, with the outcome README
- [ ] `/gh-pr-push`: flick PR, `Fixes #1`; the body names the About and a private issue edits. CI
      first runs here, after the archive: a fix it asks for lands as a follow-up commit and
      the archive README is amended to say so

## Owed at the end (reported, done after merge)

- [ ] Merge of the flick PR (`/gh-pr-merge`) and of the [private repo] row PR: separate instructions
- [ ] After the merge: R CMD check, pkgdown and `Update CITATION.cff` green on `main`, the
      last with nothing to commit; in the pkgdown run the deploy step reads skipped, and
      afterwards flick has no `gh-pages` branch and the Pages API answers 404
- [ ] The next two flick issues from a private issue: the names, boundary and dependency survey
      (ready once the scaffold merges; its PR adds the README's open-issues link), then the
      functions
- [ ] A [private repo] issue: `data-raw/dependencies_candidates.csv` gains flick now its repo exists,
      and the survey is measured again (owed by [private repo]'s issue-7 archive README)

## Validation

- [ ] Tests pass
- [ ] `/code-check` clean (each commit, or once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved, on the PR head commit, after the favicons are committed:
- `devtools::document()` run once leaves `git status --porcelain` empty; `devtools::test()`
  counted as `failed > 0 | error`; `lintr::lint_package()` clean
- Each generated file is regenerated and leaves no diff: the Rd and `NAMESPACE`,
  `CITATION.cff`, `CLAUDE.md` below the marker, the logos, the favicons
- `devtools::check()`: 0 errors, 0 warnings, 0 notes
- The tagline test is shown to fire: change the Description, watch it go red, restore it
- The tagline reads the same in DESCRIPTION, the README, the About, a private issue and the
  registry row, and a case-insensitive grep for "field photos" over the flick tree outside
  `planning/`, both issues and the [private repo] diff finds nothing
- `R CMD build`, then the tarball's top level equals this list exactly: `DESCRIPTION`,
  `LICENSE`, `NAMESPACE`, `NEWS.md`, `README.md`, `R/`, `man/`, `inst/`, `tests/` (plus
  `build/` or `MD5` only if R writes them). `^\.git$` and `^research$` are asserted against
  the `.Rbuildignore` file itself, since neither path exists here to be excluded
- The README has no relative link to `NEWS.md`, `CITATION.cff` or `LICENSE.md`
- `pkgdown::check_pkgdown()` passes; a site build into a temp directory leaves `git status`
  clean
- `cffr::cff_validate("CITATION.cff")`; `citation("flick")`, read from an install into a
  temporary library (no change to the machine's own), names New Graph Environment Ltd. as
  organization, the author alone, and key `flick`
- On the PR's SHA: `R-CMD-check.yaml` and `pkgdown.yaml` green, read by step, the site build
  passing without `contents: write`. That run does not prove deploy is off (Owed, above)
- [private repo]: `ecosystem_registry.py check` exits 0; the committed README block equals a fresh
  render and holds flick's row
- Plan review by an unnamed `Plan` agent before the baseline; findings and verdicts in
  `planning/active/review-plan.md`, each reproduced before it was acted on
