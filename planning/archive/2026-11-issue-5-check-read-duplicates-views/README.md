## Outcome

The `check` family exists. `flk_check_read()` reports each row `flk_index_read()` did not
read in full (unreadable, empty, not a photo, metadata). `flk_check_duplicates()` reports
paths with the same SHA-256, one path written two ways, and paths sharing a name with
different bytes. `flk_check_views()` reports, for each site, a site with no photos, a missing
or repeated view, a view the caller did not name, and links with no site or no view, against
views the caller names (no default). All three return one row per problem in one shape of
flick's own, files in a list column `paths`, so they bind with `rbind()`; nothing is
deleted. The review reshaped the duplicate check twice: round 1 had it ask the disk which
file each path reaches, rounds 2 to 4 each found that disk read disagreeing with the rows
(another working directory, a moved file, a path now leading elsewhere), and the owner chose
rows only, so the check gives one answer wherever it runs and a link to a file is
documented, with recording links filed as #11. The settled rule is in
`research/boundary.md`, "Checks read rows, never the disk".

## Measurement

- fpr's duplicate finder on the test cases (`fpr_photo_remove_dupes(dry_run = TRUE)`): it
  errors when no file has an ISO tag; with ISO written, the original and its resized copy in
  one folder are returned as duplicates (2 rows, different bytes), and two identical files
  in two folders are not found (0 rows). The tests are built on those two cases; the issue's
  "identical files with different times" cannot be built, since identical bytes carry one
  EXIF time.
- Mutation checks: every guard, restored to its defect, turns its test red (findings.md has
  the tables); one guard survived the first table and got a test.
- `/code-check branch` ran five rounds plus the plan review (six reviewer agents, one over
  the bound): 2, 2, 2, 3 and 3 findings. Rounds 2 to 5 each found a defect inside an earlier
  fix; round 4's two context findings were removed with the disk read by the owner's
  decision, and the loop ended on an enumeration (findings.md, "Enumeration 3").
- 375 expectations pass, 0 skipped with ExifTool present; lints 0 on the branch as on main;
  `devtools::check()` 0 errors, 0 warnings (a final run noted only that it could not reach
  its time service).

## Evidence

- `review-plan.md`, `review-round*.md` in this directory

Closed by: the PR for branch `5-flk-check-report-missing-views-duplicate`
