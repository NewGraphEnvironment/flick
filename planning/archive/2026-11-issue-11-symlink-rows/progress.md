# Progress — flk_index_read(): say which rows are symbolic links to files (#11)

## Session 2026-11-18

- Plan-mode exploration — phases approved by user
- Created branch `11-flk-index-read-say-which-rows-are-symbol` off origin/main
- Scaffolded PWF baseline from issue #11 with approved phases
- Next: start Phase 1
- Filed crate#76; crate branch `76-photo-files-symlink` (worktree `crate-76`): schema column, test (red without the schema), decision note; code-check round 1 running
- Phase 2: `symlink` recorded by `index_fill()`, docs; index tests 201 pass
- Phase 3: `flk_check_duplicates()` leaves links out of `same_bytes` only; tests red first (4 failures), then green; suite 399 pass
- crate code-check round 1: three text findings (linked folders are not marked; `decisions:` list; a misattributed quote), all fixed; flick's docs gained the same linked-folder limit
- Plan review (Plan agent) landed after Phase 2; findings in `review-plan.md`, folded as listed in task_plan.md "Folded from the reviews"; each new guard shown red with its code reverted
- crate code-check round 2: two findings in round 1's own fix (the "never two copies" claim; the Consequences line), fixed; round 3 next
- Phase 4: research/boundary.md, NEWS; suite 406 pass, lint 0, check_pkgdown clean
- crate rounds 3 (mechanism + 35-sentence enumeration: claims written from one producer's picture) and the rewrite to row-by-row claims; round 4 verifying
- flick branch round 1: five findings, all fixed with tests; each new duplicates guard shown red with its code reverted; suite 412 pass
- crate round 4 (five overclaims, again in reader-procedure sentences); text cut to what the column means and cannot prove; 20-claim enumeration ended the loop; crate PR #77 opened
- flick branch round 2: a hang inside round 1's fix (fs follow on a link chain), reproduced and fixed with normalizePath; FIFO by path fixed too; suite 417 pass, lint 0
- flick branch round 3: enumeration of every disk-touching call; branch clean; #13 and #14 filed for pre-existing defects; roxygen narrowed to FIFOs. Review loop ended by enumeration (flick 3 rounds, crate 4, plus the plan review: 8 reviewer agents)
