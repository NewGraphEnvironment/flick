# Code-check round 1, branch review for #21 (2026-11-23, head 72cd68c, base origin/main 41810ed)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (tables skipped); plus "Documentation Staleness", "A link to a repo-hosted artifact must be *tracked*, not merely present", "Bare `y`, `n`, `on`, `off`, `yes`, `no` are booleans in YAML 1.1". 17 of 38 headings read, 21 not.
- code-check-r.md: "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`cffr::cff_create()` writes a CRAN DOI for any package that shares a name with a CRAN package". 2 of 130 read, 128 not (the diff carries no R code beyond a test comment).
- code-check-shell.md: "git pathspec excludes: use the long form", "An Actions `run:` step with no `shell:` has no `pipefail`". 2 of 73 read, 71 not.
- code-check-spatial.md: none apply; 0 of 96 read.

## What was checked and held

- `git grep -iwE` over the tree (CLAUDE.md excluded) with the live private list (80 repos, flick and
  common-word names `mm [private repo] [private repo] [private repo] [private repo] [private repo] [private repo] [private repo] [private repo]` handled separately): no
  private repo name; no `~`, `~/Projects`, host names. Every
  `name#N` left is `flick#`, `crate#` or `fs#` (public). Every repo the README, CLAUDE.md and
  archives name (link, fresh, wet, flooded, drift, fly, cd, knowledge, floodplains, crate,
  stac_floodplains_bc, flows, bag, fpr, ngr, spacehakr, xciter) reads `public`.
- Archive rewrites: a porcelain word diff of `planning/archive`, `dev`, `tests`, `.github`: every
  removed token containing a digit is a private ref or a local path; no number, date, verdict or
  count changed (44 claims, 0/0/1, 11 minutes, 10m54s, 1.6/2.8 min, lines 564-566, etc. intact).
- Branch commit messages: no private name, path or host.
- pkgdown.yaml matches the shared workflow's documented caller (`permissions: read-all`, job
  `contents: write`); flows@v1 removes `CLAUDE.md` before the build, deploys only on a non-PR event
  with `clean: true`. DESCRIPTION/NEWS/CITATION.cff agree on 0.1.0 and 2026-11-23; no DOI in the
  cff; `.Rbuildignore` still excludes `planning`, `research`, `dev`, `.claude`, `CLAUDE.md`, `.git`.

## Findings

- **[severity: security]** planning/active/task_plan.md:24-27 and :86 (decision 1, the history
  rewrite) — `git filter-repo` plus a force-push of `main` does not take the old commits off
  GitHub. Each merged PR keeps a read-only `refs/pull/N/head` (PRs #2, #9, #10, #12, #16, #18,
  #20 merged, plus this branch's PR), so every pre-rewrite commit stays reachable at
  `/pull/N/commits` and `/commit/<sha>` once the repo is public: the 24 `internal` CLAUDE.md
  blobs (R&D-claim conventions), the three host names, the 59 home-path lines and the 15 commit
  messages findings.md counts. This branch adds one more: its baseline commit `0758145` writes
  `~/Projects/repo/flick` and `~/Projects/repo/<private>/skills/_shared/coordinator_lease.sh` into
  `planning/active/progress.md` (rewritten later, but the blob is in history, and outside the
  origin/main counts in findings.md "Phase 4"). The plan, as recorded, would report the history
  clean while it is still published. Removing PR refs and cached views needs GitHub Support, or
  option (c) (a fresh root commit / fresh repo); either way this belongs in the owner's decision
  before the flip.
  - **Rule:** code-check.md "Written data outlives the fix"

- **[severity: fragile]** Bare private issue numbers survive the sweep with only the repo name
  removed: planning/archive/2026-11-issue-1-scaffold/review-round2.md:15 (`"#282, #284"`,
  `#284's` twice), :16 (`#284's`), review-round4.md:66 (`added in #282`), review-plan.md:178
  (`Our conventions repository's #551`). They are a private repo's issue numbers and now read as
  flick's own #282/#284/#551 (on GitHub a bare `#N` in a rendered file view is not linked, but in
  any issue/PR text copied from it it would link the wrong repo). findings.md "Phase 1" says
  "no bare `#N` above flick's own range remains", which is false for these four lines, so the
  sweep's re-run reported clean on content it does not match.
  - **Rule:** code-check.md "A guard that fails toward pass"

- **[severity: bug]** planning/active/task_plan.md:14-18 — commit 27171f5 deleted the whole
  body of "Decided at the gate" (the baseline's ~11 mechanism decisions: every text public-safe
  from its first commit, scrub in place keeping numbers and verdicts (G5), "camera-trap" not a
  hit (B2), the scanners used (B3, G4), `.claude/visibility` committed with CLAUDE.md (G1), the
  CLAUDE.md rewrite scope (G10, O3), v0.1.0 bumped in the branch because the merge skill cuts no
  tag for a dev version (B1), README order (S1), deploy at merge and never dispatched from the
  branch (A4), the ecosystem row, and the planning measurements) plus the Open decisions' option
  text, while inserting the owner's decisions. What is left is a truncated sentence, "the real
  forks are under `` `## Owner's decisions (2026-11-23) ``", whose unclosed backtick also stops
  that heading rendering. Lines 50 and 59 still cite "(Decided, above)" and "(Decided)", which
  no longer exist. This file is archived as the record of #21, so the reasons for the release
  bump, the deploy timing and the sweep's scope are lost from it (review-plan.md keeps only
  one-line summaries).
  - **Rule:** code-check.md "A proxy is not the property" (compare the remainder for "nothing else moved")

- **[severity: fragile]** CLAUDE.md:45-46 — the tagline list now reads "flick's two rows in our
  ecosystem registry (its package-boundaries issue and its `ecosystem.yml`)". The
  package-boundaries umbrella is an issue in the conventions repository, not a row of the
  ecosystem registry; the old text named them as two different things ("a private issue's flick row,
  and flick's row in [private repo]'s `ecosystem.yml`"). A session changing the tagline from this list
  looks for two registry rows, finds one, and leaves the umbrella issue's copy stale, which is the
  eighth place the list exists to keep in step.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (compression runs both ways: a rewording that adds a claim)

- **[severity: fragile]** Statements false on `main` from the merge until the owner's owed steps
  run: CLAUDE.md:3-4 ("made public at its first release"), :37-38 ("Pages serves `gh-pages` at
  `/`"), :82 ("Everything in flick is public"), and `.github/workflows/pkgdown.yaml:28` ("flick
  is public (owner, 2026-11-23); Pages serves the gh-pages branch at its root"). Measured now:
  the repo is `private` and `GET repos/NewGraphEnvironment/flick/pages` is 404. Harmless if the
  flip and Pages POST follow the merge closely, but a session reading these in between acts on a
  public repo that is not (e.g. treats Pages as live).
  - **Rule:** code-check.md "A guard that fails toward pass" (a comment stating a property is an unexecuted claim)
