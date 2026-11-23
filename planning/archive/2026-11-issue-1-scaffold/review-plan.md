# Plan review — Scaffold flick to NGE package conventions (#1)

Reviewer: one unnamed `Plan` agent, spawned 2026-11-15 22:05Z, reported 22:17Z. It read the plan
against #1, our detection package's scaffold and our conventions repository's conventions and templates; it ran nothing. Its report is
below as it wrote it, taken from its transcript by script, with the home directory in paths
shortened to `~`. It reviewed the files before the baseline commit, so its finding A1 (no
`### Resume` block, files uncommitted) describes the state the park was in at that moment.
Phase numbers in its report are the plan's as it read it: the registry row was Phase 5 and is
now Phase 1, and the phases between moved down one.

## Verdicts (parent session, each reproduced 2026-11-15 before it was acted on)

| Finding | Verdict | How it was checked | What changed in `task_plan.md` |
|---|---|---|---|
| A1 resume block missing, baseline uncommitted | True at the time; closed by the park itself | `progress.md` and `git status` | Nothing: the block and the commit are the park's last two steps |
| A2 README diff is "the row and the as-of line" | Confirmed | our conventions repository `README.md:26` reads "as of 2026-11-15"; `ecosystem-check.yaml` `readme` job compares the whole block | Proof reworded: committed block equals a fresh render, flick's row present |
| A3 "four places" undercounts | Confirmed | our detection package `DESCRIPTION` holds the tagline in Title and Description; its test holds a third literal | CLAUDE.md lists the places by name |
| O1 our conventions repository's check fails while flick has no row | Confirmed | `ecosystem_registry.py:564-566`; the scheduled run of 2026-11-15 13:20Z failed with "PROBLEM our detection package: an owner repo in neither `assets` nor `not_assets`", the same state flick is in now | The row is Phase 1. Running it before the resume is the owner's call (asked in the park's report) |
| O2 README links open issues that will not exist | Confirmed | flick's only open issue is #1, which the PR closes | The scaffold README carries no open-issues link; the survey issue's PR adds it |
| O3 badge before its workflow | Confirmed | `readme.md`: "gets the badge in the PR that adds the check, never before" | Badge moved to the CI phase |
| O4 proofs have no stated point in time | Confirmed | `pkgdown-publishing.md`, "A local render writes `pkgdown/favicon/` into the source tree" | Proofs run on the PR head, after the favicons commit |
| O5 first CI run is at PR open | Confirmed | our detection package's callers trigger on `pull_request`, push to `main`, dispatch | A CI fix after the archive lands as a follow-up commit and the archive README is amended |
| G1 sticker template fails lint, writes an unnamed file | Confirmed | our conventions repository `templates/make_hexsticker.R:17` is 141 characters; our detection package's copy carries `# nolint`; our detection package tracks `data-raw/nge-icon_white.png` | Copy our detection package's script; the icon is a named committed file |
| G2 our conventions repository's `pkgdown.yaml` header says it deploys | Confirmed | our conventions repository template line 1 against our detection package's line 1 | Workflow copied from our detection package's |
| G3 README links and install text | Confirmed | `readme.md:126-129` and the lifecycle-badge rule | Both in the README checkbox, with a proof |
| G4 no enumeration of generated files | Accepted (our detection package's archive not re-read for this) | Follows from G1 to G3 and AC4 | One proof regenerates each on the PR head |
| G5 DESCRIPTION fields | Confirmed | our detection package `DESCRIPTION:4,20-22` | Fields named |
| G6 no re-read before patching the About and the package-boundaries umbrella | Accepted | The park leaves an unknown gap between read and write | Re-read step added |
| G7 our detection package owes a re-measure once flick's repo exists | Confirmed | our detection package's issue-7 archive README, lines 75-76; no open our detection package issue names flick | Added to Owed |
| AC1 the deploy proof cannot fail on a pull request | Confirmed at source | `flows` `r-pkgdown.yaml` at `v1` (`e2f6fd3`), line 137: `if: inputs.deploy && github.event_name != 'pull_request'`; the file declares no `permissions` of its own | Deploy proof moved to the post-merge run on `main`; the gate re-read before the PR; no `contents: write` while private |
| AC2 tarball exclusions that pass regardless | Confirmed | No worktree, so no `.git` file; flick has no `research/` | Exact allowlist of the tarball's top level |
| AC3 the "field photos" grep hits `planning/` | Confirmed | `grep -n -i 'field photos' planning/active/task_plan.md` finds it | `planning/` excluded, case-insensitive |
| AC4 `document()` twice tests idempotence | Confirmed by reading | A stale committed Rd passes it | `document()` once, then `git status --porcelain` empty |
| AC5 `citation("flick")` needs an install | Confirmed | No `flick` in the R library | Installed to a temporary library |
| S1 every issue bullet maps to a checkbox | No change needed | | |
| S2 checkboxes beyond the issue | No change needed | Each is a convention item or a gate decision | The About and the package-boundaries umbrella edits are named in the PR body |
| S3 the tagline names what is not built | Kept, recorded | `readme.md`, "Describe nothing that is not fully built" puts the tagline in the claim set | Stated in "Changed by the plan review": the owner set the wording at the gate, and the README opens by saying flick has no functions |

Not acted on: the reviewer's note that a second R library (4.3) holds older tools. `Rscript` here
is R 4.5.2 with the 4.5 library first, so the run uses the versions `findings.md` lists.

## The reviewer's report

### Review of flick scaffold plan (`<worktree>/planning/active/task_plan.md`)

No Blocker found. The plan has one false assumption that stops the resume (A1), one acceptance check that cannot fail on the thing it is meant to prove (AC1, the deploy proof), and one ordering problem that is probably already live in our conventions repository (O1). The rest are smaller gaps against our detection package's scaffold and proofs that pass regardless.

There is no checkout of `NewGraphEnvironment/flows` at `<flows checkout>` or anywhere under the projects directory to depth 3. Everything I say about `r-pkgdown.yaml` is second-hand, from our detection package's review archive and an archive in our conventions repository, and is marked so.

"Verified" below means I read the quoted line. "Inferred" means I reasoned from code or text I read but did not run or observe.

## Answers to the seven questions

1. **Issue bullets to checkboxes:** all five map (see Scope). Several checkboxes go beyond the issue; all are convention items or recorded owner decisions.
2. **Anything our detection package needed that is absent:** yes, seven items (G1 to G7).
3. **Contradictions with conventions as written:** three stated deviations (S2) and one unstated tension on the tagline (S3); G2 would copy a header line that is false for a private repo.
4. **Ordering:** five findings (O1 to O5).
5. **Private repo, publishing:** nothing publishes if `deploy: false` holds. Second-hand evidence says it does on push, release and dispatch, but the plan's own proof cannot show it (AC1). One third-party upload is already accepted by the owner (the favicon service).
6. **Can the proofs fail:** five cannot, or do not test what they claim (AC1 to AC5). Six can.
7. **Assumptions stated as fact that are false:** three (A1 to A3).

## Blocker

None found. I read the whole plan against every hand-written file in our detection package's scaffold (`f99ce6e`), its three review rounds and progress log, `r-packages.md`, `readme.md`, `pkgdown-publishing.md`, `code-check-r.md`, the citation-cff skill, the three templates, `ecosystem.yml` and `ecosystem_registry.py`. Nothing makes the plan unexecutable once A1 is fixed.

## Assumption

**A1. The resume instruction does not exist, and the baseline is uncommitted.**
- Plan line 7: "The run to the PR starts at the resume instruction in `progress.md`."
- Verified: `<worktree>/planning/active/progress.md` is 10 lines. Line 10 reads "Next: parked 2026-11-15; paste the block under ### Resume into a fresh session". No `### Resume` heading exists in any of the three files (grep re-run just now).
- Verified: `git status --short` shows all three `planning/active/*.md` files as `??`. The branch holds only `bedc9a0` "Initialize planning directory structure". Our detection package committed its baseline (`158c1ee` "Initialize PWF baseline for #1").
- Change: write the Resume block, then commit and push the baseline, so the parked plan survives outside this one clone.

**A2. "The diff is the new row and the 'as of' line" is not true as stated.**
- Plan lines 117-118 and 159-160.
- Verified: `<conventions repo>/README.md:26` already reads "Counts and dates as of 2026-11-15". A same-day render changes only the row.
- Verified: `<conventions repo>/.github/workflows/ecosystem-check.yaml` has a `readme` job that compares the whole block with a fresh render, date line excluded.
- Inferred: on a later resume, live counts in other rows may also move, and the proof as written would then fail for a reason unrelated to flick.
- Change: reword the proof to "the committed block equals a fresh render, and flick's row is present", and commit the whole render. Note that the render takes 15 to 20 minutes.

**A3. "The tagline lives in four places" is an undercount.**
- Plan line 109, against the plan's own proof at lines 148-150, which names DESCRIPTION, README, About, the package-boundaries umbrella and the registry row.
- Verified: our detection package's DESCRIPTION holds it twice (Title in title case, and the start of Description), and its package test file holds another hand-typed literal.
- Change: have CLAUDE.md list the places by name instead of giving a count.

**Assumptions I checked and found true:**
- Our detection package left the R CMD check badge out (our detection package `README.md:3-5` holds only the lifecycle badge).
- Our storage package is 0.13.0 with the exports the plan names (`origin/main` `5d00eba`).
- `flick: 12` is in our conventions repository `research/ecosystem-functions.md:19`.
- No "field photos" appears in our conventions repository tracked files.
- Our detection package's `.lintr` equals `r-packages.md:280-291`.
- NEWS "development version" matches our detection package's post-merge fix `40aea88`.
- The tool versions in `findings.md` match the DESCRIPTION files in `~/Library/R/arm64/4.5/library`. A 4.3 library with older versions also exists (pkgdown 2.0.7, no cffr or hexSticker), so the run must be on R 4.5.
- No branch for flick's row exists yet in our conventions repository (only the detection package's row branch).

## Ordering

**O1. The conventions repository's registry row should go first, not in Phase 5.**
- Plan lines 114-121.
- Verified: `<conventions repo>/scripts/ecosystem/ecosystem_registry.py`, in `check()`: `for n in sorted(live - seen - nocite): probs.append(f"{n}: an owner repo in neither `assets` nor `not_assets`")`.
- Verified: `ecosystem-check.yaml` runs on cron `17 13 * * *` and on every PR touching `ecosystem.yml` or `README.md`. `ecosystem.yml` has no `flick` entry.
- Inferred, not run: flick has existed since 2026-11-15 21:33 UTC, so the daily check goes red from 2026-11-16 13:17 UTC, and so does any other our conventions repository PR that touches those paths, for as long as the plan stays parked.
- The row needs nothing from Phases 1 to 4: the checker reads repo name, kind, tagline and status, not flick's branch.
- Change: do Phase 5 first and outside the park.

**O2. The README links "open issues" that will not exist at merge.**
- Plan lines 80-82 against Owed lines 133-134.
- Verified: our detection package `README.md:12-13` reads "our detection package has no functions yet; ... [open issues]", and our detection package had #2 to #5 filed before its PR.
- Inferred: flick has only #1, which closes via `Fixes #1`, and the next issues are filed after merge, so the link lands on an empty list.
- Change: file the first follow-up issue before the PR, or drop the sentence.

**O3. The badge is in Phase 1 but its workflow is in Phase 2.**
- Plan line 80 against line 89.
- Verified: `<conventions repo>/conventions/readme.md:270-271`: "A repo without the check gets the badge in the PR that adds the check, never before". Allowed within one PR, but an intermediate commit carries a badge for a workflow that does not exist.
- Change: move the badge to Phase 2, as the Citation section is already deferred to Phase 3. Say that Citation goes before License (`readme.md:176`: "...Citation, License and NOTICE").

**O4. The proofs have no stated point in time, and the Phase 2 site build runs too early.**
- Plan lines 93 and 153-154.
- Verified: `<conventions repo>/conventions/pkgdown-publishing.md:121-125`: "a local `build_home()` or `build_site()` builds favicons into the source tree, whatever `destination` says. Commit them once (`pkgdown::build_favicons()`)". The local build must therefore follow the favicons commit, or it dirties the tree and uploads the logo a second time.
- Inferred: a site build in Phase 2 precedes `inst/CITATION`, the README Citation section and `CLAUDE.md`, so it proves nothing about the PR head.
- Change: state that `document()`, `check()`, `check_pkgdown()`, the site build and the tarball listing are all run on the PR head commit.

**O5. The first CI run happens only at PR open (low severity).**
- Plan lines 124-126 and 157.
- Verified: our detection package's callers trigger on `pull_request`, push to `main` and `workflow_dispatch`.
- Inferred: dispatch needs the workflow on the default branch, so the first run is after `/planning-archive`, and any CI fix lands after the archive is written.
- Change: note that the archive's outcome is written after CI is read, or accept the amend.

**Ordering that is correct as written:** sticker before favicons; `.claude/visibility` before `/claude-md-init`; every `applies_when` trigger file exists before Phase 4; DESCRIPTION before the test and `document()`; the pkgdown URL in DESCRIPTION before `check_pkgdown()`.

## Gap

**G1. The hex sticker template fails lint as copied, and writes a file the plan does not name.**
- Plan lines 78-79 and 145 ("lint clean").
- Verified: `<conventions repo>/templates/make_hexsticker.R:17` is 141 characters; `.lintr` sets 120.
- Verified: our detection package `data-raw/make_hexsticker.R:17` adds `# nolint: line_length_linter.`, and our detection package's `progress.md:15` records "template's logo URL line carries `# nolint: line_length_linter.` (141 chars)".
- Verified: the script downloads `data-raw/nge-icon_white.png`, which our detection package tracks at `f99ce6e`.
- Change: copy our detection package's script rather than the template, and name the icon PNG as a committed file. Our detection package's `dev/dev.R` says "zero edits", which is wrong; do not carry that sentence over.

**G2. Copying our conventions repository's `templates/pkgdown.yaml` brings a header that says it deploys.**
- Plan lines 90-91 ("from our conventions repository's `templates/`").
- Verified: `<conventions repo>/templates/pkgdown.yaml:1`: "# Build the pkgdown site, and deploy it from main." It has no `with:` block.
- Verified: our detection package `.github/workflows/pkgdown.yaml:1`: "# Build the pkgdown site and check it. Deploy is off while the repo is private (below)." Lines 25-29 hold the `with:` comment and `deploy: false`. Our detection package's round 2 fixed exactly this ("the workflow header no longer says it deploys").
- Change: copy our detection package's `pkgdown.yaml`. This also contradicts plan lines 53-54, which say files are written by hand from our detection package's.

**G3. No checkbox or proof for absolute README links, and the Installation bullet is short.**
- Plan lines 80-83 and 103.
- Verified: `<conventions repo>/conventions/readme.md:126-129`: "Link a file the site does not publish ... by its absolute URL: pkgdown copies the README to the site's home page, where a relative link to such a file breaks". Our detection package's `review-round2.md` found "README.md:23, README.md:32 — two relative links are dead on the pkgdown home page".
- Verified: `readme.md:252`: "after the install command say that functions change between releases, link NEWS, and show how to pin one"; our detection package `README.md:21-24` does all three.
- Change: add both to the README checkbox, and add a proof that greps the README for relative links to `NEWS.md`, `CITATION.cff` and `LICENSE.md`.

**G4. No end-of-run enumeration of generated files.**
- Plan line 144.
- Verified: our detection package's `progress.md:43-47` ended its review loop by enumerating the six generated files (Rd, NAMESPACE, CITATION.cff, CLAUDE.md, logo, favicons), after round 3 found its package Rd file, lines 15-18, stale against DESCRIPTION's URL.
- Change: add one proof that regenerates each of the six on the PR head and expects `git status --porcelain` empty.

**G5. The DESCRIPTION checkbox omits three fields.**
- Plan lines 65-69.
- Verified: our detection package `DESCRIPTION:20-22` has `Encoding: UTF-8`, `Roxygen: list(markdown = TRUE)`, `RoxygenNote: 7.3.3`, and line 4 has `Date: 2026-11-15`.
- Verified: `<conventions repo>/skills/citation-cff/SKILL.md:29-31`: "`Date:` in DESCRIPTION drives `date-released:`".
- Inferred: because the plan skips `create_package()`, nothing adds these by default.
- Change: name the fields, and give `Date:` a value (the scaffold date, as our detection package did).

**G6. No re-read guard before editing the About text and the the package-boundaries umbrella body.**
- Plan lines 86 and 119.
- Verified: our detection package's `progress.md:29`: issue bodies "patched by hand, after checking each body was unchanged since it was read".
- Change: add "re-read, confirm unchanged since `findings.md` was written, then patch" to both. The plan is parked, so the gap between read and write is unknown.

**G7. Our detection package's owed item about flick's repo existing is not carried.**
- Plan Owed, lines 130-134.
- Verified: `<detection package>/planning/archive/2026-11-issue-7-names-boundaries-dependencies/README.md:75`: "`data-raw/dependencies_candidates.csv` gains flick's repo once it exists, and the survey is measured again". Our detection package `research/boundary.md:24,39` and `research/dependencies.md:279` still say flick "has no repo yet".
- Change: add it to Owed as an issue in our detection package, or say why it is out.

## Acceptance

**AC1. The deploy proof cannot fail on a pull request.**
- Plan lines 157-158: "On the PR's SHA ... no `gh-pages` branch or Pages site exists afterwards".
- Second-hand, not read at source: our detection package's `review-round1.md:16-17`: "the only write step in `r-pkgdown.yaml` is "Deploy to GitHub pages", gated on `inputs.deploy && github.event_name != 'pull_request'`". An archive in our conventions repository `review-round1-flows.md:80` says the same and adds "`release` and dispatch still deploy, as before".
- Inferred: a `pull_request` run skips deploy whatever `deploy` is set to, so this check passes with `deploy: true` as well. The first run that tests `deploy: false` is the push to `main` after merge, and Owed lines 131-132 check that run for green only.
- Verified: `v1` is a moving branch (an archive in our conventions repository `README.md:3`), with a move planned about 2026-11-19 (line 46). What our detection package's review read may not be what flick's run uses.
- Change, in three parts:
  - Move "no `gh-pages` branch, Pages API returns 404, Deploy step shown as skipped" to the post-merge `main` run, and make it an Owed proof.
  - Before merge, read `r-pkgdown.yaml` at the SHA `v1` names, and record the SHA and the `if:` line.
  - Consider dropping the job-level `permissions: contents: write` while private. Our detection package's `review-round3.md` notes the grant goes "to a job that, with `deploy: false`, never writes ... It works without the grant". Without it the token cannot push a branch even if the gate changed.

**AC2. Two of the tarball exclusions pass regardless, and four paths are not listed.**
- Plan lines 151-152.
- Verified: `<conventions repo>/conventions/code-check-r.md`: "Removing `^\.git$` changes nothing in a `.git`-*directory* checkout ... Assert the property directly". Plan line 23 says there is no worktree, so `.git` is never in the tarball.
- Verified: flick has no `research/`, so that also passes regardless.
- Verified: `data-raw`, `pkgdown`, `.github` and `_pkgdown.yml` are in our detection package's `.Rbuildignore` but not in the plan's list.
- Change: compare the tarball's top level with an exact allowlist. Our detection package's `review-round1.md:18` gives it: "DESCRIPTION, LICENSE, NAMESPACE, NEWS.md, README.md, R/, man/, inst/CITATION and tests/". Assert `^\.git$` and `^research$` against the pattern file itself.

**AC3. The "field photos" grep always hits `planning/`.**
- Plan lines 148-150.
- Verified: the phrase is in `task_plan.md` lines 86, 119 and 149, and in `findings.md` lines 26 and 28. Our detection package's `progress.md:34` ran its re-search with "(planning/ excluded)".
- Change: exclude `planning/` and match case-insensitively (the About text reads "Field photos"). The conventions-diff half can barely fail and adds little.

**AC4. "`document()` leaves no diff on a second run" tests the wrong thing.**
- Plan line 144.
- Inferred: this tests roxygen idempotence, not that the committed Rd is current. Our detection package's round 3 stale-Rd finding would have passed it.
- Change: on the PR head, run `document()` once and expect `git status --porcelain` empty.

**AC5. `citation("flick")` needs an installed package.**
- Plan lines 155-156, against lines 59-60 ("No machine changes").
- Verified: no `flick` directory in either R library.
- Verified: our detection package's `review-round2.md` records the check was run after it "built a tarball from a fresh clone ..., installed it to a scratch library ... from outside the source tree".
- Change: say the install goes to a temporary library, or read `inst/CITATION` with `utils::readCitationFile()` and state that.

**Checks that can fail as written:** the tagline test shown red; `failed > 0 | error`; `check()` at 0/0/0; `cff_validate`; our conventions repository `check` exit 0; the temp-dir site build leaving `git status` clean (subject to O4).

## Scope

**S1. Every "Proposed Solution" bullet maps to a checkbox.**

| Issue bullet (`findings.md` lines 13-17) | Plan lines |
|---|---|
| Package skeleton | 65-84 |
| CLAUDE.md and visibility | 106-112 |
| CI and non-deploying site | 89-94 |
| Citation | 97-103 |
| Registry row and rendered table | 115-117 |

**S2. Checkboxes beyond the issue.** All are convention items or recorded owner decisions, none invented:
- GitHub About edit (line 86).
- The package-boundaries umbrella body edit (line 119).
- Favicons commit, with the one-time upload to realfavicongenerator.net (lines 57-58, 93).
- R CMD check badge, `.lintr`, `.Rproj`, `dev/dev.R` and the tagline test.

Stated deviations from `r-packages.md`, each with a reason in the plan:
- No "Protect main" ruleset (convention lines 330-347; plan lines 51-52).
- No Pages on `gh-pages` (line 359: "Set GitHub Pages to serve from `gh-pages` branch").
- No `create_package()` or `use_pkgdown()` (lines 349-359).

Change: none needed, but the About and the package-boundaries umbrella edits act outside the repo and should be named in the PR body.

**S3. The tagline names capabilities that are not built.**
- Plan lines 29-34: "Photos and their metadata, offline: organise, clean, check".
- Verified: `readme.md:102`: "Leave out every capability that has not shipped", and lines 137-139 put the tagline, Title, Description and About in the claim set. Our detection package's `progress.md:14` dropped a DESCRIPTION sentence for this reason.
- This is an owner decision already taken, the same as our detection package's. Change: record it in the plan as a stated deviation, so the plan review does not reopen it.

## Private repo: what publishes

- **Pages:** nothing, if `deploy: false` holds (second-hand; see AC1).
- **Third party:** `build_favicons()` sends the sticker to realfavicongenerator.net once (plan lines 57-58, owner-accepted).
- **Pushes to `main`:** `update-citation-cff` pushes only `CITATION.cff`, on a `DESCRIPTION` change.
- **Registry:** the row lands in our conventions repository, which is private, and `--public` renders exclude it.
- **Dead links, not publishing:** the DESCRIPTION, `_pkgdown.yml` and `CITATION.cff` URLs point at a site that does not exist (our detection package's `review-round3.md` noted the same).
- **Releases:** no release, tag or DOI.

## Could not read or check

- `NewGraphEnvironment/flows` itself: no local checkout, so the `deploy` gate, the `permissions` inheritance and what `v1` names today are all second-hand.
- Live GitHub state: the flick#1 and the package-boundaries umbrella bodies, the About text, the Pages API, whether our conventions repository's daily check is already red, and whether the workflow badge renders in a private repo's README.
- The photo-storage convention issue, the protect-main ruleset issue and the photo-lifecycle issue, which the plan cites.
- The CRAN 404 for the name, and whether the sticker script's icon URL is reachable (no network used).
- `ecosystem_registry.py check` and `render` were read, not run; O1 and A2 rest on reading the code.
- R was not run, so nothing about `document()`, `check()`, lint or pkgdown behaviour is observed. Those claims come from our detection package's archive and the conventions.

### Critical Files for Implementation
- <worktree>/planning/active/task_plan.md
- <worktree>/planning/active/progress.md
- <detection package>/.github/workflows/pkgdown.yaml
- <detection package>/data-raw/make_hexsticker.R
- <conventions repo>/scripts/ecosystem/ecosystem_registry.py
