# Code-check round 3: flk_sheet_tile() (#8)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (all 14), tables skipped. Rules that stand alone and Security, Spreadsheets: not read (index lines only; nothing in the diff uses them).
- code-check-r.md, by heading, 10 read: "`tryCatch(warning = )` DISCARDS the value the expression produced"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "`ifelse()` with an all-NA test returns a logical vector, whatever `yes` and `no` are"; "`$` on a list partial-matches, so a longer sibling key answers for a missing one"; "`c()` dispatches on its first argument, so `c(NULL, <Date>)` is a plain number"; "`paste()` with a zero-length argument returns length ONE, not zero"; "A `skip_if_not()` skips only its own `test_that()` block"; "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "`identical()` on two reader results tests the reader, not the file"; "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames, row names included". The rest not read (about 135), their index lines naming no tool or shape in this diff.
- code-check-shell.md: no heading read (the diff has no shell).
- code-check-spatial.md: no heading read (the only magick-adjacent heading, "A nodata value written to PNG comes back from magick as alpha", is about terra/GDAL output; the sheet flattens alpha).

## The mechanism behind (2) and (4)

Both were tests written to show an ordering claim ("X is checked before Y") whose fixture
returned the same status whether the claim was true or false. Each assumed that the site in
the fixture would reach the competing branch if the order were wrong: in (2), that a
view-stopped site had a namesake it would clash with; in (4), that the unreadable photo
would be read. Neither fixture held the property the competing branch needs. The tests were
checked against the outcome the code produces, never against the code with the claim
negated. code-check.md "A fixture that cannot reach the failure mode" ; "Restore the bug and
prove the guard fires".

Round 2's fix does reach. Mutation M2 (read the photos of view-stopped sites) turns 5 tests
red, among them "a missing view is reported before any photo is read". M3 (let
view-stopped sites take part in the clash check) turns "a site stopped by its views takes no
name" red.

The same mechanism is still present in two other tests (F1, F2 below). A third place
(F3) is a status description that the code contradicts on a path no test reaches.

## Findings

- **[severity: fragile]** tests/testthat/test-flk_sheet_tile.R:45-62: "by_row = FALSE fills
  columns, and ncol sets the grid" cannot fail on `by_row`. With 3 views in 2 columns the
  bottom-right cell is empty in both layouts: row by row it is `[1 2; 3 _]`, column by
  column `[1 3; 2 _]`. Its assertions are "bottom right is magenta" and "top right is not
  magenta", and both hold in either layout. Mutation M1 (`byrow = geom$by_row` changed to
  `byrow = TRUE` at R/flk_sheet_tile.R:321) leaves the whole file green. This is not a
  no-op mutation: on the test's own input the two images differ (measured: top-right and
  bottom-left cells not identical between `by_row = TRUE` and `FALSE`). The roxygen claim
  "column by column with `by_row = FALSE`" and the test's comment "By column, the empty cell
  is the bottom right one" therefore have no test that reaches them. The code is right today.
  A layout where the empty cells differ would reach it, for example 4 views in `ncol = 3`
  (top right holds panel 3 by row, and is empty by column).
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode" ; code-check.md "Restore the bug and prove the guard fires"

- **[severity: fragile]** tests/testthat/test-flk_sheet_tile.R:175-187: "a photo in x is
  never replaced" reaches the guard only on a file system that folds case. The site
  `IMG_0002` writes `IMG_0002.jpg` beside `IMG_0002.JPG`. On a case-sensitive disk (Linux,
  where R-CMD-check runs) that is a new file, the status is `written`, and
  `organise_existing(..., sources)` is never called. Mutation M10 (pass `character()` in
  place of `sources` at R/flk_sheet_tile.R:355) is caught on this Mac and would pass on
  Linux. The test's own `%in% c("written", "exists")` accepts both outcomes, so nothing
  reports that it reached nothing. A photo whose name already ends in the extension the
  format writes reaches the guard on every disk: site `no_exif`, `to` set to its folder,
  `format = "jpg"`, gives a target that is `site_b/no_exif.jpg` itself.
  - **Rule:** code-check.md "A fixture that cannot reach the failure mode"

- **[severity: fragile]** R/flk_sheet_tile.R:80 and :352-353: the `name_clash` status is
  documented as "different sites would be given this name, so none is". That is false
  where the file system alone takes two names as one and `fold_case()` does not, for
  example Unicode normalisation on APFS. Measured on this Mac with sites `"café"`
  (NFC) and `"café"` (NFD): the first is `written` and `café.jpg` holds its image;
  the second is `name_clash`. Which site wins depends on the row order. A case-only clash,
  by contrast, writes neither. A reader who trusts "so none is" is wrong about what is on
  disk. No test reaches this path: mutation M19 (`if (FALSE)` in place of the `placed_id`
  test) leaves the file green. `flk_organise_rename()` documents and does the same (#6),
  so the wording is shared. Two possible fixes: make the doc and detail say that here the
  later site's image is refused while the earlier one stands, or bring this case into the
  pre-check, which it is not today.
  - **Rule:** none

## Enumeration

Mutations were applied one at a time to a detached worktree of 20a0ceb, with `load_all()` and
then `test_file()` on tests/testthat/test-flk_sheet_tile.R. A row counts as caught when it
gives `failed > 0 | error`. Every pattern matched exactly once. The runs were on macOS
(APFS, which folds case).

| # | claim (roxygen of R/flk_sheet_tile.R) | reaching test | mutation, result |
|---|---|---|---|
| 1 | one image (row) per site in `links` | "four views tile…", "each site is its own row…" | — |
| 2 | one panel per view, in the order given | "four views tile…" (`sources` names, order); "portrait and landscape…" (left vs right panel) | M6 caught by portrait test |
| 3 | one site that cannot be tiled stops nothing | "each site is its own row…" | M17 (no checksum re-check) caught |
| 4 | no default list of views | none (R's missing-argument error) | not misleading |
| 5 | panels fill `ncol` columns | "by_row = FALSE…" (`ncol = 4` gives 40 x 10) | — |
| 6 | row by row, or column by column with `by_row = FALSE` | **none**: F1 | M1 NOT caught |
| 7 | a cell past the last view is background | "by_row = FALSE…" (bottom right magenta) | M12 (blank colour) caught |
| 8 | missing view: no image unless `blank = TRUE` | "a missing view is reported…" | M2 caught |
| 9 | `blank = TRUE`: panel left as background, said in `detail` | "a missing view is reported…" (written, 20 x 30, detail) | M22 (note dropped) caught; panel colour only through the shared `blank()` (M12) |
| 10 | a site no named view shows: no image either way | "a site no named view shows…" | M15 caught |
| 11 | a repeated view always stops the site | "a repeated view stops the image, blank or not" | M14 caught |
| 12 | a linked view not in `views` is not tiled | "a view not asked for is left out…" (names of `sources`) | — |
| 13 | turned upright by EXIF orientation | "portrait and landscape…" | M6 caught |
| 14 | scaled to fit, larger or smaller | "portrait and landscape…" (larger) | M16 (no enlarge) caught; "smaller" only through overall size |
| 15 | centred on a `background` panel | "portrait and landscape…" | — |
| 16 | the image holds no metadata from the photos | "the image holds none…" | M7 (no strip) caught |
| 17 | `sources` names the photos by checksum | "four views tile…" | — |
| 18 | views checked before any photo is read | "a missing view is reported before any photo is read" (+4 more) | M2 caught |
| 19 | then its name (views before `no_name`/`bad_name`) | **none** | M4, M4b NOT caught; code right, so table only |
| 20 | then the clash; a view-stopped site takes no name | "a site stopped by its views takes no name" | M3 caught |
| 21 | name before clash | by construction: an unnamed or badly named site has `target` NA, which `group_rows()` drops | — |
| 22 | nothing overwritten unless asked (`exists`) | "a second run is present…" | — |
| 23 | an image never replaces a photo in `x` | "a photo in x is never replaced", **case-folding disks only**: F2 | M10 caught on macOS, would pass on Linux |
| 24 | same image already there: `present`, second run writes nothing | "a second run is present…" | — |
| 25 | read back and checked before it is placed | none (no input reaches the read-back failures) | not misleading |
| 26 | a photo changed since indexing is not shown (`failed`) | "each site is its own row…" | M17 caught |
| 27 | needs magick | "without magick the call is refused…" | — |
| 28 | `@param x`: media type not an image is not shown | "a photo magick cannot read…" (`text/plain`) | — |
| 29 | `@param x`: media type **missing** is not shown (`unreadable`) | **none** | M11 NOT caught (mutated, it returns `failed`); code right, so table only |
| 30 | `@param links`: one image per site within each project | "names come from…" (two projects) | — |
| 31 | `@param links`: a link with no site is not tiled | **none**: "links with no site give no rows" uses `links[0, ]`, zero links, not a link with no site | M9 NOT caught (mutated, it adds a `no_name` row); code right, so table only |
| 32 | `@param links`: several paths, first by its bytes | none | M20 NOT caught; not misleading (same bytes) |
| 33 | `@param to`, `ncol`, `panel`, `name`, `format`, `background` refused when wrong | "arguments are checked" | — |
| 34 | `@param format`: tiff and webp, `quality` | none | not misleading (the derive family's helpers) |
| 35 | `@return` ordered by project and site | **none** (every fixture's input is already in order) | M8 NOT caught; code right, so table only |
| 36 | `project` NA where `links` has no such column | none | M21 NOT caught; not misleading |
| 37 | `path` NA where it has no name | "names come from…" (`a/b`) | — |
| 38 | `checksum`, `width`, `height`, `media_type` read back; NA where none | "four views tile…", "a missing view…" | — |
| 39 | `sources` NA for no photo or more than one | "a missing view…", "a repeated view…" | — |
| 40 | status `written` | many | — |
| 41 | status `overwritten` | "a second run is present…" | — |
| 42 | status `present` | "a second run is present…" | — |
| 43 | status `exists`: something else at the target | "a second run is present…" | — |
| 44 | status `exists`: the target is a photo in `x` | F2 (case-folding disks only) | M10 |
| 45 | status `view_repeated` | "a repeated view stops…" | M14 caught |
| 46 | status `view_missing` | "a missing view…", "a site no named view…" | M2, M15 caught |
| 47 | status `no_name` (NA, blank) | "names come from…" | — |
| 48 | status `bad_name` | "names come from…" (`/` only; the other characters come from the shared `name_unsafe()`) | — |
| 49 | status `name_clash`, pre-check (projects, case, view-stopped) | "names come from…", "a site stopped by its views…" | M3 caught |
| 50 | status `name_clash`, in-run file-system path; "so none is" | **none**, and the claim is false there: F3 | M19 NOT caught |
| 51 | status `unreadable`: magick refuses; not an image | "a photo magick cannot read…" | — |
| 52 | status `unreadable`: no path / missing media type | none | M11 NOT caught (see 29) |
| 53 | status `failed`: photo changed | "each site is its own row…" | M17 caught |
| 54 | status `failed`: image not made or not what was asked | none (read-back failures need a broken encoder) | not misleading |
| 55 | `detail` NA for an image written with nothing to say | none | M18 (written with `""`) NOT caught; not misleading |

Not caught: M1, M4, M4b, M8, M9, M11, M18, M19, M20, M21. M1 and M19 are findings (F1,
F3). M10 is caught only on a case-folding disk (F2). The others concern code that is right
today, where a wrong value would mislead no reader, or would show up some other way.

Index, diff and changed files read from file.

## Enumeration closed by the session (2026-11-26)

Round 3's not-caught rows, each fixed with a test and then mutated singly in the checkout
(restored and compared with `cmp` after): every one now fails the file.

| mutation | failures |
|---|---|
| by_row | 2 |
| inrun_clash | 2 |
| sources_guard | 3 |
| views_before_noname | 1 |
| views_before_badname | 1 |
| row_order | 3 |
| no_site | 2 |
| media_na | 1 |
| detail_na | 1 |
| no_project_col | 1 |

With round 3's ten caught mutations, 20 of the 21 claims about behaviour in the roxygen of
`R/flk_sheet_tile.R` are guarded. The one not guarded, accepted: which of several paths holding
one photo's bytes is read (the first by bytes). Every path gives the same bytes, and they are
checked against the checksum before use, so the choice changes no output.
