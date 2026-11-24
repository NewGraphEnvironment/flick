## Outcome

#6 wrote the `organise` family. `flk_organise_visit()` links photos to the site of the visit
they were taken during and returns crate `photo_links` rows. A photo in no visit, in visits at
two sites, or with no instant is reported by path in a classed warning, never given to the
nearest visit. Visits must be instants with a zone. A photo with no offset is read in the
caller's `tz`, and a clock time the zone skips or passes twice is reported unless both readings
agree. `flk_organise_rename()` copies photos to folders and names built from columns (`stem` is
the file's own name), keeping each file's extension. It overwrites nothing unless asked, and
never a photo in `x`. Two photos never share a name, by bytes, by case or by the file system's
own rule. Each copy goes to a temporary name, is checked against the row's checksum and then
renamed into place. Every file is a row saying where it went or why not.

The plan review (`review-6.md`) changed the design before Phase 2: lstat of the target and of
each folder level, copying through a temporary file, an inode check for names the file system
takes as one, and `stem`. Three code-check rounds followed. Rounds 2 and 3 each found defects
inside the previous round's fixes, so the loop ended on an enumeration
(`review-enumeration.md`, 25 places, 0 broken). The mechanism was one fact derived twice: an
in-memory copy (a folded name, a parsed time, a formatted number) decided without checking it
against the disk or the text.

Round 1 found one defect older than this branch. A numeric site such as 100000 became "1e+05"
through `as.character()`, in `flk_index_link()`'s table rule and `flk_check_views()` as well.
The fix is `text_number()` in `R/check.R`, through `check_text()`. What the boundary now says
about organise is in [`research/boundary.md`](../../../research/boundary.md), "Organise copies,
never moves or deletes".

## Measurement

- Suite: 209 tests, 0 failing, 1 skipped (an existing test that needs a file name macOS
  refuses). `R CMD check`: 0 errors, 0 warnings, 0 notes. lintr: 0.
- Guards proved by putting each defect back: 4 in Phase 1, 12 in Phase 2, 6 after round 1, 2 of
  3 after round 2, 4 after round 3. Each turned at least one test red. The exception is the
  lead-folder guard of round 2: this Mac's disk ignores case, so its test can only go red on a
  case-sensitive disk (CI's Linux runners).
- The composed/decomposed name test ran here and was not skipped: APFS takes the two as one
  name. That measurement is what made the inode check necessary rather than a guess.

Closed by: PR (to be opened from branch `6-flk-organise-rename-photos-and-sort-them`)

## Owed

- NEWS and the version bump, by `/gh-pr-merge`
