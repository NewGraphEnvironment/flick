# Plan review — #5 (Plan agent, spawned 2026-11-17T17:26:47Z, returned in its reply)

Copied from the agent's reply. Disposition of each item is in findings.md, "Plan review".

Blockers
1. "Same second" test passes on fpr: fpr groups by photo_directory first, and the resized
   pair is in two directories. Fix: copy the resized file into site_a under a new name.
2. Identical-copy test passes on fpr if the copy is in the same folder; what fpr misses is
   copies in different directories (identical bytes always carry one EXIF time).
3. flk_check_views paths undefined when one checksum sits at several paths or sites.

Gaps
4. Precedence between read codes (empty.jpg is also not_a_photo).
5. Required columns per function not stated.
6. `key` per code not fixed (same_name under ignore_case; view_unnamed).
7. Mixed same_name groups; NA checksum and empty files sharing a name; identical non-photos.
8. A link with site and NA view has no code (add no_view).
9. A link whose checksum is not in x gives an empty-paths view_repeated.
10. Project with sites given and zero links.
11. sites/views validation: character, not NA, not duplicated; case-sensitivity.

Acceptance
12. Site-id test must be a site_empty row with "07a" and "007" (fpr's as.numeric was in qa_missing_all).
13. Mutation for "bytes at two paths at one view": count paths, not checksums.
14. Clean-fixture test: name the files; ExifTool presence changes some problem text.

Assumptions
15. img_0001.jpg into site_a overwrites IMG_0001.JPG on case-insensitive macOS.
16. Exclude empty files by size, not by the empty checksum.

Ordering / Scope
17. rbind test belongs in Phase 3; check base rbind keeps the list column.
18. README example: strip the system.file prefix; paths prints as <chr [n]>.
