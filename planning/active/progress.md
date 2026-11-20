# Progress — Non-ASCII paths outside a UTF-8 locale (#17, #14, #15)

## Session 2026-11-19

- Plan-mode exploration — phases approved by user; three forks decided at the gate (keep bytes; resolved path; crate column)
- Created branch `17-non-ascii-paths-outside-a-utf-8-locale-f` off origin/main
- Scaffolded PWF baseline from issue #17 with approved phases
- Next: start Phase 0 (crate issue), Phase 1 (measure)
- Phase 0: filed NewGraphEnvironment/crate#78 (photo_files: the resolved path of each file)
- Phase 1: C-locale probe; verdicts in research/encoding.md; in-process LC_CTYPE switch reproduces LC_ALL=C, so tests run in process
- Phase 2: the index keeps a non-ASCII path's bytes in a C locale (R/encoding.R helpers; list.files() names, fs lookups on UTF-8-marked copies; ExifTool through an ASCII link); 8 C-locale tests; suite passes in UTF-8 and under LC_ALL=C
- Phase 2 follow-ups from the plan review (G1, G2, G6c, G8, G9, O2); the gone-entry test proven to fail on the old rule
- Phase 3: checks and flk_index_link hold text as bytes (text_native), group without collation, fold case the same in every locale; suite passes in UTF-8 (500) and under LC_ALL=C (479, 8 skips)
- Phase 4 (#14): directories by resolved type; socket via links and block device are rows; device wording 'block device'
- CI on Linux (run 44659016506): case fold in C does not fold e-acute; fold_case now switches to a UTF-8 locale for the call; lint diff vs main clean after reinstall
- code-check round 1: 2 findings (empty folder with trailing slash recursed without end; unknown-marked non-ASCII rule failed in C); both fixed, tests proven to fail on the pre-fix code
- code-check round 2: 2 findings (views/sites duplicate check before normalising; Latin-1 contains); fixed, tests proven to fail on the pre-fix code. Outside the diff: cli glue in flk_index_link's rule error, filed separately
- code-check round 3: 2 findings (exiftool_arg absolute test without useBytes; PCRE message unescaped, inside R2's fix); enumeration (review-enumeration.md) found exif_camera's locale-dependent fold; all fixed with tests proven to fail on the pre-fix code
- code-check round 4: fixes in 4ae3480 clean; enumeration missed paste() joins: camera name and problem text, both fixed with text_native() before the join; enumeration completed (review-enumeration.md); loop ends on it
- Validation: tests 529 (UTF-8) / 508 (LC_ALL=C); devtools::check() 0/0/0 in UTF-8 and in C; check_pkgdown clean; lint diff vs main adds none. Phase 5 moved to #15 (crate#78 not released)
