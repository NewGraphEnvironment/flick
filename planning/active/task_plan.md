# Task: `flk_organise_*`: rename photos and sort them into folders (#6)


flick's functions so far are the `index` (#4) and `check` (#5) families; #3 set the names and families. Organising is done today by these fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_rename()` copies the photos a form names into a folder per site, with the view added to the name. Photo columns must start `photo_`; five extra slots are written out by hand; every copy is named `.JPG` whatever it is; copies overwrite; a failed copy prints an alert and nothing is returned; two references with one file name collide.
- `fpr_photo_folders()` makes a folder per site, whether or not a photo goes in it.
- `fpr_photo_sort_plan()`, with `fpr_photo_time_prep()`, `fpr_photo_sort_metadat()` and `fpr_photo_interval_idx()`, assigns photos to sites by when they were taken. It reads one project's workbooks itself, gives the last visit an end of 23:00, breaks on a photo that falls in two visits, drops videos without saying so, and needs a global object.
- `fpr_photo_ext_to_change()`, `fpr_photo_change_ext()` and `fpr_photo_rename_ext()` rename every extension to `.JPG` without converting the file.

## Decided at the gate

Mechanism, decided in the plan and approved by the owner at the gate, 2026-11-24.

1. **Two functions.** `flk_organise_visit()` assigns photos to visits, and
   `flk_organise_rename()` copies them into place. Sorting by time decides *where* a photo goes,
   and renaming *puts it there*, so a caller can check the assignment (`flk_check_views()`)
   before anything is written.
2. **`flk_organise_visit()` returns crate `photo_links` rows**, as `flk_index_link()` does (site
   from the visit, view `NA`). Photos it leaves out are reported through classed warnings
   carrying `paths`: `flick_untimed` (no instant can be given), `flick_unassigned` (in no visit),
   `flick_ambiguous` (in visits naming more than one site). A photo in two overlapping visits of
   **one** site is linked to that site, because the site is not in doubt. Its output then feeds
   `flk_check_views()` and `flk_organise_rename(links =)` unchanged.
3. **Time zones are stated on both sides.** `visits$start` and `visits$end` must be POSIXct (an
   instant). Character input is refused with a classed error, so the machine's zone is never
   assumed. A photo's instant is `time` (it has an offset). For a photo with only `time_local`,
   the caller passes `tz =` (the zone the camera clock was set to). With no `tz`, those photos are
   `flick_untimed`, never guessed. Intervals are closed, `[start, end]`. A visit with a missing
   start or end, or an end before its start, is refused with an error listing the visits: no
   23:00 default.
4. **`flk_organise_rename()` copies; it never moves or deletes.** The issue says copy, and
   `boundary.md` makes flick a reporter, never a destroyer. Each copy is verified by checksum
   against its source. Copy dates are kept.
5. **Names come from columns, joined by `sep`, with no template language.** The signature is
   `flk_organise_rename(x, to, folder = "site", name = c("site", "view"), links = NULL, sep = "_",
   ext_case = c("asis", "lower", "upper"), overwrite = FALSE)`. `folder` lists the columns that
   make the folder levels under `to` (`NULL` means flat). The defaults are fpr's layout, now as
   arguments. Rows are the rows of `x`, or, when `links` is given, the links joined to `x` on
   `checksum` (a link to bytes found at two paths copies from one of them, the first by bytes).
6. **The extension is the one in the file's own name** (`path_ext_bytes()`), so `photo.png` stays
   `.png`, and `png_named.jpg` stays `.jpg` (the name the caller gave). Fixing content that
   doesn't match its extension is not organise's job. `ext_case` changes only the case, as
   `boundary.md`'s extension row says ("a caller who wants one case asks for it").
7. **Nothing is guessed. Each file gets one row** (`from`, `checksum`, `to`, `status`, `detail`),
   and the statuses are:
   - `copied`, or `overwritten` when `overwrite = TRUE` replaced a different file;
   - `present`: the target already holds the same bytes (a second run);
   - `exists`: the target holds other bytes and `overwrite = FALSE`;
   - `name_clash`: different photos would get one name. None of them is copied (fpr overwrote);
   - `same_bytes`: a second row with the bytes already copied to that name;
   - `no_name`: a naming column is missing (NA or blank);
   - `bad_name`: a value holds `/`, `\`, NUL, or is `.` or `..`. It is refused, not cleaned up, so
     no value can reach outside `to`;
   - `unreadable`: the row has no checksum or no media type;
   - `failed`: the copy raised an error or its checksum differed. `detail` says which.

   A folder is made only when a file is copied into it.

The issue's "seven photo columns work as five do" is fpr's wide form with `photo_` slots. flick
takes links in long form, one row per photo, so there is no slot count. The test is seven
photos at one site with seven views, all placed, run alongside a site with five.


## Phase 1: `flk_organise_visit()`, assign photos to visits by time
- [ ] Tests first, in `tests/testthat/test-flk_organise_visit.R`: a photo between two visits is
      unassigned, not given to the nearer one (`flick_unassigned` carries its path); a photo in
      visits at two sites is `flick_ambiguous` and unlinked; one in two overlapping visits of one
      site is linked once; a photo exactly at `start` and one exactly at `end` are both in; a
      no-offset photo is `flick_untimed` without `tz` and assigned with `tz`; a video row is
      assigned like a photo (fpr dropped videos); a row with no time is `flick_untimed`;
      character `start` is refused; an NA `end` and an end before its start are refused, naming
      the visits; a non-ASCII site id survives in a C locale (`local_c_locale()`); an empty
      result keeps `photo_links` columns.
- [ ] `R/flk_organise_visit.R`: `flk_organise_visit(x, visits, project, tz = NULL)`. It reads
      rows only (`path`, `checksum`, `time`, `time_local`, and `media_type` when present) and is
      conformed by `flk_conform(, "photo_links")`. It has roxygen with a runnable `@examples` on
      the fixtures that shows a photo assigned, one unassigned and one ambiguous.

## Phase 2: `flk_organise_rename()`, copy photos to names built from columns
- [ ] Tests first, in `tests/testthat/test-flk_organise_rename.R`, each on a `photos_copy()`
      fixture copy:
  - a png keeps `.png`, `png_named.jpg` keeps `.jpg`, and `ext_case = "lower"` lowers `.JPG`;
  - a second run copies nothing, every row is `present`, and the files' mtimes have not changed;
  - with `overwrite = FALSE` a different file at the target is `exists` and left intact, and
    with `overwrite = TRUE` it is `overwritten`;
  - a copy that fails is a `failed` row (target folder made read-only; skip on Windows and as
    root), and the other rows still copy;
  - seven photos with seven views at one site all copy, alongside a site with five;
  - two different photos mapped to one name are both `name_clash` and neither is copied;
  - one photo's bytes at two paths copy once, and the second row is `same_bytes`;
  - an NA or blank site is `no_name`, and a site with `/` or `..` is `bad_name`, with nothing
    written outside `to`;
  - an unreadable row is `unreadable`;
  - no folder is made for a site whose only photo did not copy;
  - `links =` joins on checksum, and a checksum not in `x` is refused;
  - `folder = NULL` places files flat;
  - a non-ASCII site name copies in a C locale.
- [ ] `R/flk_organise_rename.R`, plus a zero-row prototype for the result in a family helper
      (`R/organise.R`), as `R/check.R` holds the check shape. It has roxygen with a runnable
      `@examples` that copies into `tempfile()`, shows the result rows, then runs a second time
      and shows `present`.

## Phase 3: docs, README, research
- [ ] `devtools::document()`. `pkgdown::check_pkgdown()` (the `Organise` section already selects
      `flk_organise_`). `test-names.R` passes.
- [ ] README: one sentence on the `organise` family beside the index/check paragraph (lines 88–89),
      and a short example of real output only if it stays short (`readme.md`: describe nothing
      unbuilt).
- [ ] `research/boundary.md`: in the fpr table's `rename`, `folders` and sort-by-time rows, name
      the new functions in "goes to", and add a short "Organise copies, never moves" line beside
      "Duplicates are reported, not deleted". CLAUDE.md's opening bullet ("The `index` and
      `check` families exist") is revised to name `organise` and the next issues.

## Owed at the end (reported, done after merge)

- [ ] NEWS and the version bump, by `/gh-pr-merge`

## Validation
- [ ] Tests pass (`devtools::test()`, grep FAIL/ERROR)
- [ ] `lintr::lint_package()`: no new lints, compared per file against `origin/main`
- [ ] `devtools::check()` clean
- [ ] `/code-check branch` clean (three-round floor)
- [ ] The public-text grep from CLAUDE.md over the tree before the PR
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

Verification: every issue-named case is a test that fails against the fpr behaviour it
describes (a png renamed `.JPG`, an overwrite, a silent failure, a five-slot cap, the
nearer-visit guess), and each new guard is proved by restoring the defect once and watching its
test go red (`code-check.md`, "Restore the bug").

