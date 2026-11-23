# Progress — Going public: release, README, ecosystem row and a private-reference sweep (#21)

## Session 2026-11-22

- Explored and drafted the phases; no plan gate in this pane: parked for the coordinator's plan gate
- Created branch `21-going-public-release-readme-ecosystem-ro` off origin/main
- Scaffolded PWF baseline from issue #21 with the drafted phases
- Next: parked 2026-11-22; paste the block under ### Resume into a fresh session

### Resume

```
Continue flick#21 from its parked PWF baseline. Repo <worktree>, branch `21-going-public-release-readme-ecosystem-ro`,
parked 2026-11-23 by `/planning-init flick#21 park review`, branched from origin/main at 41810ed.
Run these in order, and stop at the first that fails; each failure means what it says:

cd <worktree> && git fetch -q origin
git worktree list | grep -F '[21-going-public-release-readme-ecosystem-ro]' || echo none   # a path printed: that tree holds the branch; cd to it and skip the checkout
git branch --show-current; git status --porcelain --untracked-files=no   # another branch with changes, or one another session may be on: do not check out here; git worktree add ../flick-21 21-going-public-release-readme-ecosystem-ro and cd there
git checkout 21-going-public-release-readme-ecosystem-ro   # fails: the branch is not on origin
git pull --ff-only   # fails: this machine has commits origin lacks; resume where they were made
git diff --name-only 41810ed15a50bae548683780cc6fab2088f29779 origin/main -- planning/active/task_plan.md planning/active/findings.md planning/active/progress.md CLAUDE.md .claude/visibility   # plan files that moved on main since the park
git diff --name-only 41810ed15a50bae548683780cc6fab2088f29779 origin/main -- .Rbuildignore README.md NEWS.md DESCRIPTION _pkgdown.yml .github/workflows/pkgdown.yaml tests/testthat/test-flick-package.R   # plan files that moved on main since the park
git diff --name-only 41810ed15a50bae548683780cc6fab2088f29779 origin/main -- dev/dev.R planning/archive/   # plan files that moved on main since the park
git merge origin/main   # a conflict: main moved meanwhile; resolve it, commit, and go on

Then read planning/active/task_plan.md, findings.md, progress.md and review-plan.md if present.
The gate decisions, the measurements and the Plan-agent review are already folded in:
do not re-plan and do not re-ask them.
The Plan review ran before the park: do not run it again at this resume. This replaces
the review planning.md item 3 runs beside Phase 1. Check only what moved: each file a
git diff line above printed changed on origin/main since the park, so re-read it against
the phase that edits it and correct the plan where the code moved.
Nothing printed means the plan stands.
One exception: anything task_plan.md lists under its "## Open decisions" heading is not
settled. Ask me each before the phase that needs it, move it to the decisions once I
answer, and write a fork you meet yourself under that same heading.
Where <conventions repo>/skills/_shared/coordinator_lease.sh ledger holds a
`decisions:flick#21` note, its newest one dated 2026-11-23 UTC or later holds my answers
(a row's first column is epoch seconds: read it in UTC), joined by " | ": each is a
decision's number, its first words and my option. Record each under the decisions and do
not ask it. One whose words do not match its numbered decision is not an answer: ask that one.
Start Phase 1 and run every phase to the PR (/code-check branch, /planning-archive,
/gh-pr-push). This message is the resume instruction that starts the run-to-PR
mandate; the merge stays with me.
```

## Phase 1, 2026-11-23

- Resumed: nothing moved on main since the park; the owner's two decisions (ledger note dated
  2026-11-23 16:30Z, and #21's `## Decisions`) recorded in `task_plan.md`.
- Swept the tracked files; hits and method in `findings.md`, "Phase 1".

## Phase 2, 2026-11-23

- `/claude-md-init --pre-public`: marker `pre-public`, tracked; conventions rebuilt from our
  conventions repository's `origin/main@431d836d`, 570 lines of internal conventions dropped;
  the render check reads clean below the marker, and the three internal headings count 0.
- Above the marker rewritten to the public standard: private neighbours described in words
  (their names kept in private memory outside the repo), the pkgdown bullet in its
  post-deploy form, the "exempt until the flip" sentence gone. The one remaining scanner hit is
  flick's own name.

## Phase 3, 2026-11-23

- README to the convention's order (Learn more, Ecosystem, Data and methods added; the
  private-install note dropped); pkgdown deploy on (`1ad2579`). Verification in `findings.md`.

## Phase 4, 2026-11-23

- GitHub text swept; the bodies of #1, PR #2 and #21 rewritten; six earlier revisions listed
  for the owner in `findings.md`, with the history counts for the rewrite.

## Phase 5, 2026-11-23

- v0.1.0 bumped (`72cd68c`); tests 478 pass, 0 fail, 15 skip (ExifTool absent here, and one
  filesystem refusal); lint clean; `check()` 0/0/1, the note being R unable to reach its
  time server. Run against crate 0.21.0 in a scratch library: the user library holds crate
  0.20.0, below flick's floor, and was not changed.
- `/code-check branch`: three rounds; round 2 found leaks inside round 1's committed review
  file; round 3 enumerated every tracked file, the branch's messages and the review files: clean.
