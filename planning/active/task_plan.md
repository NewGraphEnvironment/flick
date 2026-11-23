# Task: Going public: release, README, ecosystem row and a private-reference sweep (#21)

**If we do it:** flick becomes a public package that anyone can install and that our public
packages can import without reaching into a private repo. **If we never do:** every public
package that wants flick's functions copies them or depends on a private repository, which an
outside user cannot install.

The owner wants flick public (2026-11-23). Before the flip: a tagged release and a GitHub
release; a README a stranger can start from; a row in our conventions repository's `ecosystem.yml`; the repo written
public-safe (`.claude/visibility` `pre-public`, `CLAUDE.md` rebuilt, no `comms/`); a sweep of
issues, PRs, commit messages, NEWS and roxygen for private references, each hit rewritten and
edit history listed for the owner; pkgdown deployed from `gh-pages`. The visibility flip and
deleting leaked revisions are the owner's.

## Decided at the gate

No plan gate in this pane: a `park review` dispatched by the coordinator, whose plan gate is at
the resume. These are mechanism choices (a promoted class); the real forks are under
`## Open decisions`. A Plan review ran before the baseline (`review-plan.md`); what it changed
is marked "(review)".

- **Every text this branch writes is public-safe from its first commit**: these planning files,
  commit messages and the PR body. A private neighbour is described in words, never named:
  our conventions repository, our storage package, our trip-reporting repo, our detection
  package, our private memory. The R&D tracking line `/gh-pr-push` writes is the one exception. (review B4, G8)
- **The tree is scrubbed in place, `planning/archive/` included**, as `CLAUDE.md`'s flip steps
  say. Each changed line is rewritten whole, so no `name#N` survives on it; numbers, verdicts
  and wrong turns stay, since the archive READMEs are the measurement record. (review G5)
- **"camera-trap media" is not a hit.** It is a role key read by `data-raw/dependencies_*.R`,
  `dependencies_tables.py` and `research/dependencies.md`'s table markers; the CSVs, the
  `dependencies_measure` log, `research/` and `dependencies_tables.py` are not touched. (review B2)
- **The sweep uses our conventions repository's scanners**, not a hand grep: `public_leak_scan`
  (in `filter_conventions.sh`, hosts and private names), `private_refs.sh . origin/main HEAD`,
  and `check_public_render.sh --above CLAUDE.md` / `--file CLAUDE.md`. Below the marker is
  generated text: a hit there is fixed at its source, never in place. (review B3, G4)
- **`.claude/visibility` becomes `pre-public` through `/claude-md-init --pre-public`**, committed
  together with `CLAUDE.md` (its step 8 commits `CLAUDE.md` alone). (review G1)
- **`CLAUDE.md` above the marker is rewritten to the public standard here.** The sentences that
  stop being true go: "This file is exempt until the flip rewrites it" and the pkgdown bullet's
  "never deploys" and its "When flick goes public" steps, written once in their post-deploy form.
  What a session needs about private neighbours moves to private memory outside the repo. (review G10, O3)
- **The release is v0.1.0, bumped in the branch**: `DESCRIPTION` `Version: 0.1.0` and its
  `Date`, NEWS heading `# flick 0.1.0`. `/gh-pr-merge` cuts no tag for a never-released dev
  version, and tags a bump that landed in the merge. (review B1)
- **README follows the README convention's full order**: Installation, example, Learn more
  (pkgdown site and reference), Ecosystem (rendered by the registry's `render --readme
  --member flick`), Data and methods it builds on (crate, ExifTool), Citation, License. (review S1)
- **pkgdown deploy turns on at merge** (`deploy: true`, job `permissions: contents: write`);
  the shared workflow removes `CLAUDE.md`, deploys `docs` to `gh-pages` with `clean: true` on
  any non-PR event. Never dispatch it from the branch. (review A4)
- **The ecosystem row needs no edit for visibility**: the registry reads it from GitHub.
  `showcase`, `paragraph` and `readme: true` are the owner's PR after the flip.
- Measured at planning (2026-11-22, `41810ed`): real hits in the tree are
  `tests/testthat/test-flick-package.R:1`, `dev/dev.R` (6 lines),
  `.github/workflows/pkgdown.yaml:27`, the 9 files of the #1 scaffold archive, the #5 archive
  `findings.md:207`, and these planning files; local `/Users/` paths are in 5 archives (#1, #4,
  #5, #11, #13). 15 of 127 commit messages name a private repo. 14 issues and 7 PRs. crate and
  flows are public.

## Owner's decisions (2026-11-23)

The owner answered both open decisions at the plan gate and said build it (also in #21's
`## Decisions`):

1. **Git history: (b).** Rewrite with `git filter-repo` after this PR merges and before the
   tag (old `CLAUDE.md` blobs and commit messages), then force-push `main`. Order: merge,
   rewrite, tag and release, flip.
2. **When `--public-clean` runs: (a).** As the last step before the flip, in the commit pushed
   just before it; not in this branch.

## Open decisions

3. **Old commits stay reachable through pull-request refs** (code-check round 1, found
   2026-11-23). GitHub keeps a read-only `refs/pull/N/head` for every merged PR (#2, #9,
   #10, #12, #16, #18, #20, and this branch's PR), so after decision 1's rewrite and
   force-push, every pre-rewrite commit stays reachable at `/pull/N/commits` and
   `/commit/<sha>` once the repo is public: the 24 `internal` versions of `CLAUDE.md`, three
   host names, the home-path lines, and the 15 messages naming a private repo. This branch's
   own baseline commit adds local paths to that set (they are rewritten in its tip).
   Options: **(a) recommended:** before the flip, ask GitHub Support to remove the PR refs
   and cached views after the rewrite; (b) decision 1's option (c) instead: publish a fresh
   repository from one root commit, keeping the full history private; (c) accept the
   exposure. Needed before the flip, not before this PR's merge.

## Phase 1: Sweep tracked files

- [x] Run `public_leak_scan`, `private_refs.sh` and `git grep -l /Users/` over the tree; record
      hits per file in `findings.md`
- [x] Rewrite `tests/testthat/test-flick-package.R:1`, `dev/dev.R`, and the comment at
      `.github/workflows/pkgdown.yaml:27`
- [x] Rewrite the #1 scaffold archive (9 files) and the #5 archive `findings.md:207`; paths in
      the #1, #4, #5, #11, #13 archives to `<worktree>/`; every number and conclusion kept
- [x] Re-run the scanners: no hit outside `CLAUDE.md`

## Phase 2: Public-safe markers and `CLAUDE.md`

- [x] `/claude-md-init --pre-public`; commit `.claude/visibility` with `CLAUDE.md`; check
      `git show HEAD:.claude/visibility` is `pre-public` and
      `grep -cE '^# (Always Away|New Graph Environment Conventions)$' CLAUDE.md` is 0, and the
      R&D-claim conventions heading is absent
- [x] Rewrite `CLAUDE.md` above the marker (Decided, above), the pkgdown bullet once in its
      post-deploy form; private pointers to private memory outside the repo
- [x] `check_public_render.sh --above CLAUDE.md` and `--file CLAUDE.md` clean; no `comms/`;
      `.Rbuildignore` still excludes `.claude`, `planning`, `research`, `CLAUDE.md`
- [x] After any merge of `origin/main` (unattended syncs push `internal` text): rebuild with
      `--pre-public` and re-run the heading check (review G6); main did not move, so no merge

## Phase 3: README and pkgdown

- [x] README in the full order (Decided); drop the private-repo/`GITHUB_PAT` note; tagline untouched
- [x] Run the README's two chunks by hand against the installed branch and compare the output
- [x] `.github/workflows/pkgdown.yaml`: `deploy: true`, job `permissions: contents: write`
- [x] `pkgdown::check_pkgdown()`; build from `git archive HEAD` in a temp dir with `CLAUDE.md`
      removed, run the shared workflow's allowed-pages loop on it, and scan `search.json`
- [x] `check_public_render.sh --above CLAUDE.md` again

## Phase 4: GitHub text sweep

- [x] Scan all 14 issues and 7 PRs: titles, bodies, comments, `RenamedTitleEvent` titles, for
      private names, hosts (the two Macs' short names included), paths and client or project identifiers;
      leave the R&D tracking line in PR bodies (review G2)
- [x] Rewrite each current hit, this issue's body included (it names our conventions repository)
- [x] List each earlier revision (GraphQL `userContentEdits`) and leaked title that carries a hit,
      for the owner to delete in the web UI
- [x] History evidence for the history rewrite (decision 1): hosts, credentials and client identifiers in
      `git log -p --all`, as counts

## Phase 5: Verify and open the PR

- [x] `DESCRIPTION` to 0.1.0 and its Date, NEWS heading `# flick 0.1.0` with a bullet true at
      release (a pkgdown site; installable once the repo is public) (review B1, G9)
- [x] `devtools::test()`, `lintr::lint_package()` (no new lint), `devtools::check()` clean
- [x] `private_refs.sh . origin/main HEAD` and `public_leak_scan` clean over the branch

## Owed at the end (reported, done after merge)

- [ ] Decision 1 (b): rewrite history with `git filter-repo` after the merge, before the tag, and force-push `main`
- [ ] `/gh-pr-merge` tags v0.1.0 and writes its GitHub release; check `gh release view v0.1.0`
- [ ] Enable Pages: `gh api -X POST repos/NewGraphEnvironment/flick/pages -f 'source[branch]=gh-pages' -f 'source[path]=/'`,
      confirm `--jq .source`; `gh repo edit --homepage https://www.newgraphenvironment.com/flick/`;
      fetch the site and check the README's links (review G7)
- [ ] Re-run the Phase 4 scan just before the flip: the coordinator's in-flight comments name a
      host (the session name in `dispatch:<session>`), and the claim marker's format is fixed upstream (review G3)
- [ ] The owner, in order: delete the listed revisions; `/claude-md-init --public-clean` and push
      (decision 2: last step before the flip); flip visibility; the flip procedure's post-steps; `showcase` /
      `paragraph` / `readme: true` on flick's registry row (review O2)

## Validation

- [x] Tests pass
- [x] `/code-check` clean (each commit, or once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

Each sweep is proved by its grep returning nothing (Phase 1 and 5 for the tree, Phase 4 for
GitHub text, re-run after every rewrite); the site by `search.json` and the page list of a local
build from `git archive`; the README by its chunks run by hand against the installed branch; the package by `devtools::check()`.
