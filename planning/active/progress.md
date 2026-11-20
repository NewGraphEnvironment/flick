# Progress — Non-ASCII paths outside a UTF-8 locale (#17, #14, #15)

## Session 2026-11-19

- Plan-mode exploration — phases approved by user; three forks decided at the gate (keep bytes; resolved path; crate column)
- Created branch `17-non-ascii-paths-outside-a-utf-8-locale-f` off origin/main
- Scaffolded PWF baseline from issue #17 with approved phases
- Next: start Phase 0 (crate issue), Phase 1 (measure)
- Phase 0: filed NewGraphEnvironment/crate#78 (photo_files: the resolved path of each file)
- Phase 1: C-locale probe; verdicts in research/encoding.md; in-process LC_CTYPE switch reproduces LC_ALL=C, so tests run in process
