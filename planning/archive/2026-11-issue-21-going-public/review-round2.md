# Code-check round 2, branch review for #21 (head 8aeb668)

## Checklist read

Opened no checklist file beyond the headings quoted in the brief; rule names below are from round 1's list (code-check.md, "A guard that fails toward pass"). Checked: restored task_plan.md against 0758145, every rewritten sentence in 8aeb668, whole-tree greps for private repo names, a home or local project path, and `#N` outside flick's #1-#21 and prefixed crate/fs.

## Findings

- **[severity: security]** planning/active/review-round1.md:46-49 — the round 1 findings file, committed in 8aeb668, quotes the private repo issue numbers the fix removed elsewhere (since reworded).
  - **Rule:** code-check.md "A guard that fails toward pass"
- **[severity: security]** planning/active/review-round1.md:37 (and :14-15) — names local paths `<worktree>` and `<conventions repo>/skills/_shared/coordinator_lease.sh` (a private repo name and its file path), and lists host names and a home path. These are the strings the sweep exists to remove; the file is tracked. Reword to "local paths and host names" without the literals.
  - **Rule:** code-check.md "A guard that fails toward pass"

## Checked and held

- task_plan.md "Decided at the gate" is identical to baseline 0758145 (diff shows only the next heading); "(Decided, above)" and "(Decided)" at lines 101 and 110 now resolve; markdown intact.
- All 8aeb668 archive rewrites keep their facts; grammar reads correctly. CLAUDE.md tagline list now names two separate places.
- No private repo name (apart from common-word hits such as `mm` in EXIF text), no a home or local project path outside review-round1.md and task_plan.md:56/87 (which describe the grep). Remaining `#N` are crate#, fs#, flick's own, and `#38` in the issue-3 archive, which is crate's (labelled crate#38 next to it).
