# Findings — Going public: release, README, ecosystem row and a private-reference sweep (#21)

## Issue context

**If we do it:** flick becomes a public package that anyone can install and that our public packages can import without reaching into a private repo. **If we never do:** every public package that wants flick's functions copies them or depends on a private repository, which an outside user cannot install.

## Going public (the owner, 2026-11-23)

The owner wants flick public. Before the flip, each of these holds:

- [ ] a tagged release, and a GitHub release for it
- [ ] a README a stranger can start from: what flick does, how to install it, one runnable example, and links to its pkgdown site
- [ ] a row in our conventions repository's `ecosystem.yml` with its public visibility (the owner's PR there)
- [ ] the repo written public-safe: `.claude/visibility` set to `pre-public`, `CLAUDE.md` rebuilt with `/claude-md-init --public-clean`, and no `comms/` directory
- [ ] a sweep of the repo's issues, PRs, commit messages, NEWS and roxygen for private repo names, hosts, client or project identifiers and links to private repos (the feature-workflow convention's public-repo rule), each hit rewritten; edit history that carries one is listed for the owner to delete in the web UI
- [ ] pkgdown deployed from `gh-pages`, never the branch root

The flip of the repo's visibility on GitHub, and deleting leaked revisions, are the owner's.


## Phase 1: the tracked-file sweep (2026-11-23, tree at `0758145`)

Scanners: `public_leak_scan` from our conventions repository's `filter_conventions.sh`, run over
every tracked text file but `CLAUDE.md` (`/tmp` wrapper; flick removed from its private-repo list,
since a reference to itself points nowhere private), and the bare-name grep in `CLAUDE.md`'s
"Write for the day flick goes public", with the live private-repo list from `gh repo list`.

- **flick's own name is on the scanner's private list**, so a first run reported 171 hits,
  every URL to flick's own repo among them. Removed from the list, 50 remained.
- **A trailing separator in the edited list made every `private_repo` scan exit 2**, loudly, so no
  file was reported clean on a failed scan. Fixed with `paste -sd" "`.
- **Hits, by file:** the #1 scaffold archive (9 files, 406 tokens of four private names, plus
  local paths); local paths in the #4, #5, #11 and #13 archives; one `name#N` in the #5 archive's
  `findings.md`; `dev/dev.R` (6 lines), `tests/testthat/test-flick-package.R:1`,
  `.github/workflows/pkgdown.yaml:27`; this branch's own resume block. Every "camera-trap"
  line was checked to hold no other private name (none does).
- **Rewrite:** a substitution table (each private repo to its description in words, each
  cited issue to its subject, each path to a `<worktree>`-style placeholder), then the word
  diff read for grammar and a dozen lines fixed by hand (foreign pull request numbers, a
  sentence start, a test filename and an Rd filename carrying a private name).
- **Re-run:** both scans return nothing outside `CLAUDE.md`, and no bare `#N` above flick's
  own range remains.
