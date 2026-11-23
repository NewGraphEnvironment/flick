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
- **Re-run:** both scans return nothing outside `CLAUDE.md`. A bare `#N` left from a private
  repo was not caught by either scan: code-check round 1 found five in the #1 archive (the
  sweep had removed the repo name and left its number, which then reads as a flick issue),
  fixed, and a grep for `#N` of three or more digits, or 30 to 99, then reads only crate's
  and flick's own.

## Phase 3: README and site (2026-11-23, at `1ad2579`)

- **README chunks, run against the branch installed to a scratch library:** the ten JPEG and
  unreadable rows and their checks match the README exactly. This machine has neither ExifTool
  nor exiftoolr, so `photo.heic` and `photo.png` come back with no metadata and a
  "metadata not read: … is read through ExifTool" check row each; the README's output is the
  one with ExifTool present, and its text already says those two rows need it. Not installed
  here: a machine change outside this issue.
- **Site built from `git archive HEAD`, `CLAUDE.md` removed** (as the shared workflow does):
  `check_pkgdown()` clean; the shared workflow's allowed-pages loop, with its default list,
  passes, and reports `CLAUDE` when a `CLAUDE.html` is planted; `search.json` and `llms.txt`
  carry no `CLAUDE` and `public_leak_scan` finds nothing in them or `index.html`. Every link
  on the home page is public.
- The Ecosystem block was rendered with the registry's `render --readme --member flick`;
  every row is public.

## Phase 4: GitHub text (2026-11-23)

Dumped every issue and PR, #1 to #21 (14 issues, 7 PRs): title, body, comments, review
comments, every `userContentEdits` revision, `RenamedTitleEvent` titles, and each PR's commit
messages (GraphQL, `/tmp` script). Scanned with `public_leak_scan` and the bare-name grep.

- **Current text:** hits only in the bodies of #1, PR #2 and #21 (private repo names, private
  issue and PR numbers). Each rewritten in words, re-read before the edit to confirm it had
  not moved, and read back after. The R&D tracking line in PRs #9, #10, #12, #16, #18 and #20 is
  the one pointer the rule allows and stays. No comment, review comment or title carries a hit;
  no host, local path or client identifier appears anywhere.
- **Earlier revisions carrying a private repo name, for the owner to delete** (the web UI's
  "edited" menu on each body; the API cannot):

| item | revision (`editedAt`) |
|---|---|
| #1 body | 2026-11-15T21:34:07Z, 2026-11-16T00:30:43Z |
| PR #2 body | 2026-11-16T00:11:49Z, 2026-11-16T00:14:52Z |
| #21 body | 2026-11-23T06:32:41Z, 2026-11-23T16:31:24Z |

  No renamed title carries one.
- **Git history, for the rewrite (decision 1), on `origin/main`:** 127 commits; 15 messages
  name a private repo; all 24 committed versions of `CLAUDE.md` were built `internal` (each
  carries the R&D-claim conventions heading); three host names (6, 3 and 3 diff lines) and 59
  lines with a home path. No credential-shaped line and no client or project slug.
- `diff` in this shell is a function, not the binary: `cmp` was used to compare bodies.
