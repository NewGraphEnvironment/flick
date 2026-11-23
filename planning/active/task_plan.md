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
`## Owner's decisions (2026-11-23)

The owner answered both open decisions at the plan gate and said build it (also in #21's
`## Decisions`):

1. **Git history: (b).** Rewrite with `git filter-repo` after this PR merges and before the
   tag (old `CLAUDE.md` blobs and commit messages), then force-push `main`. Order: merge,
   rewrite, tag and release, flip.
2. **When `--public-clean` runs: (a).** As the last step before the flip, in the commit pushed
   just before it; not in this branch.

## Open decisions

None.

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
- [ ] After any merge of `origin/main` (unattended syncs push `internal` text): rebuild with
      `--pre-public` and re-run the heading check (review G6)

## Phase 3: README and pkgdown

- [ ] README in the full order (Decided); drop the private-repo/`GITHUB_PAT` note; tagline untouched
- [ ] Run the README's two chunks by hand against the installed branch and compare the output
- [ ] `.github/workflows/pkgdown.yaml`: `deploy: true`, job `permissions: contents: write`
- [ ] `pkgdown::check_pkgdown()`; build from `git archive HEAD` in a temp dir with `CLAUDE.md`
      removed, run the shared workflow's allowed-pages loop on it, and scan `search.json`
- [ ] `check_public_render.sh --above CLAUDE.md` again

## Phase 4: GitHub text sweep

- [ ] Scan all 14 issues and 7 PRs: titles, bodies, comments, `RenamedTitleEvent` titles, for
      private names, hosts (the two Macs' short names included), paths and client or project identifiers;
      leave the R&D tracking line in PR bodies (review G2)
- [ ] Rewrite each current hit, this issue's body included (it names our conventions repository)
- [ ] List each earlier revision (GraphQL `userContentEdits`) and leaked title that carries a hit,
      for the owner to delete in the web UI
- [ ] History evidence for the history rewrite (decision 1): hosts, credentials and client identifiers in
      `git log -p --all`, as counts

## Phase 5: Verify and open the PR

- [ ] `DESCRIPTION` to 0.1.0 and its Date, NEWS heading `# flick 0.1.0` with a bullet true at
      release (a pkgdown site; installable once the repo is public) (review B1, G9)
- [ ] `devtools::test()`, `lintr::lint_package()` (no new lint), `devtools::check()` clean
- [ ] `private_refs.sh . origin/main HEAD` and `public_leak_scan` clean over the branch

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

- [ ] Tests pass
- [ ] `/code-check` clean (each commit, or once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

Each sweep is proved by its grep returning nothing (Phase 1 and 5 for the tree, Phase 4 for
GitHub text, re-run after every rewrite); the site by `search.json` and the page list of a local
build from `git archive`; the README by its chunks run by hand against the installed branch; the package by `devtools::check()`.
