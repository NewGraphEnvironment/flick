# Findings — `flk_organise_*`: rename photos and sort them into folders (#6)

## Issue context

**If we do it:** photos are renamed and sorted into folders by one function that takes the rule as arguments, keeps each file's extension, overwrites nothing unless asked, and returns a row for every file it could not place. **If we never do:** each report keeps a script that assumes five extra photo slots and one folder layout, names a png `.JPG`, and prints a failed copy to the console where nothing can act on it.

## Problem

flick's functions so far are the `index` (#4) and `check` (#5) families; #3 set the names and families. Organising is done today by these fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_rename()` copies the photos a form names into a folder per site, with the view added to the name. Photo columns must start `photo_`; five extra slots are written out by hand; every copy is named `.JPG` whatever it is; copies overwrite; a failed copy prints an alert and nothing is returned; two references with one file name collide.
- `fpr_photo_folders()` makes a folder per site, whether or not a photo goes in it.
- `fpr_photo_sort_plan()`, with `fpr_photo_time_prep()`, `fpr_photo_sort_metadat()` and `fpr_photo_interval_idx()`, assigns photos to sites by when they were taken. It reads one project's workbooks itself, gives the last visit an end of 23:00, breaks on a photo that falls in two visits, drops videos without saying so, and needs a global object.
- `fpr_photo_ext_to_change()`, `fpr_photo_change_ext()` and `fpr_photo_rename_ext()` rename every extension to `.JPG` without converting the file.

## Proposed Solution

The `organise` family, `flk_organise_<detail>()`. Each function takes rows from the `index` family and a rule given as arguments, writes files where the caller says, and returns one row per file: where it went, or why it did not go.

- **Rename and place:** copy each photo to a folder and a name built from columns the caller names (site, view, and any others). Any number of photo columns. The extension is the file's own. Nothing is overwritten unless asked. Folders are made only for sites that get a photo.
- **Sort by time:** assign photos to visits from a table of visits (site, start, end) the caller supplies. A photo in no visit is reported unassigned, a photo in two is reported ambiguous, and the time zone of both sides is stated.

Tests, each on fixture files, that the old code fails:

- a png keeps its extension;
- a second run overwrites nothing and says so;
- a copy that fails is a row in the result;
- seven photo columns work as five do;
- a photo taken between two visits is unassigned, not given to the nearer one.

## Waits on

- The `index` family (#4), whose rows these functions read.

Decided (owner, 2026-11-16): flick reports the duplicates a check finds and does not delete them, so this family has no function that removes a photo.

Relates to #3

## Exploration

- `flk_index_link()` (`R/flk_index_link.R`) turns rows into crate `photo_links` and reports the
  files it leaves out through classed warnings that carry the paths (`flick_unplaced`). The
  visit-sorting function follows the same pattern.
- `flk_check_views()` takes `x` and `links` and joins on `checksum`, refusing a checksum in
  `links` that `x` lacks (`flick_error_links`). `flk_organise_rename(links =)` does the same.
- The encoding rule (CLAUDE.md, `R/encoding.R`): `text_native()` before comparing, `path_fs()`
  for fs, `path_show()` in messages, `sort_bytes()`/`order_bytes()` for order,
  `path_ext_bytes()` for the extension, `check_text()` reads a blank as NA, `check_need()` for
  required columns. All are reused, and no new helper is needed for these.
- Fixtures (`inst/testdata/photos/`): enough readable files for 7+ placements (`IMG_0001`,
  `IMG_0002`, the resized `IMG_0001`, `no_exif`, `no_offset`, `site_1(2).v2.JPG`,
  `png_named.jpg`, `photo.png`). `no_offset.jpg` has `time_local` but no offset. No new fixture
  is needed: a video, or a photo between two visits, is a row the test builds, because the visit
  function reads rows and never the disk.
- No new dependency: `file.copy()`, `dir.create()` and `digest` (already imported).


## Errors Encountered

| Error | Resolution |
|-------|------------|
| BSD `sed` on `1{/^$/d}`: "extra characters at the end of d command" while writing the baseline | `awk 'NR==1 && /^$/ {next} {print}'`; the decisions were inserted and the unpushed baseline amended |

## Probes made on the plan review (2026-11-24)

- `as.POSIXct("2021-06-07 08:00")` has `tzone ""`: the machine's zone (review 5, confirmed).
- `file.copy(f, dir)` copies into `dir` and returns TRUE (review 1, confirmed).
- `as.POSIXct("2024-07-14T10:32:05", tz = "UTC")` with no `format` gives midnight: the time is
  dropped (review 4, confirmed; the code always passes `format`).
- No two fixtures share bytes (`shasum`), so a `same_bytes` test makes its own copy (review 12).
- Base R has no Unicode normaliser, and flick takes none, so names that are one file on disk by
  normalisation are caught at write time by inode (review 2).
