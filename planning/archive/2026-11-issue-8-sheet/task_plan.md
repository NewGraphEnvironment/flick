# Task: `flk_sheet_*`: one image made from many photos (#8)

flick's functions so far are the `index` (#4) and `check` (#5) families; #3 set the names and families. `fpr_photo_amalg_cv()` tiles six views of a site into one image. `research/boundary.md` records what it assumes: the six views, their order, the panel size and the output name are fixed; a missing view silently leaves a gap; a repeated view adds a panel; and the image is written into the folder it read from, so the next reading of that folder finds it.

## Context

The `sheet` family is the last of #3's five stems with no function (`_pkgdown.yml` already has
its section; `flk_families` already holds `sheet`). The job is fpr's `fpr_photo_amalg_cv()`
(read from the installed fpr): it picks six views by file-name regex, scales every photo with
`"560x420!"` (the `!` forces the shape, so a portrait is squashed), stacks two fixed columns
of three, and writes `crossing_all.JPG` into the folder it read from. A missing view silently
leaves a gap, a repeated one adds a panel. Issue #8 asks for views, order and layout as
arguments, a missing or repeated view reported and no image written unless a blank panel is
asked for, and one row per image with the checksums of the photos it was made from. No
comments on the issue.

## Decided at the gate

- **Return shape (owner, 2026-11-26):** one row per site in flick's own shape, like
  `organise` and `check`, not a crate table: `project`, `site`, `path`, `checksum`, `width`,
  `height`, `media_type` (the tile's, read back), `sources` (list column: the checksum shown in
  each panel, named by view, in panel order, `NA` for a blank), `status`, `detail`. **And file
  a crate issue** asking how a derivation from many photos is recorded: crate's `photo_files`
  holds one `derived_from`, and a missing one means "an original", so a tile indexed later reads
  as an original. Check crate's visibility before writing it (public text names only public
  things).
- Mechanism, decided here (promoted class):
  - One exported function, `flk_sheet_tile(x, links, views, to, ncol = 2, by_row = TRUE,
    panel = c(560, 420), blank = FALSE, name = "site", format = "jpeg", quality = NULL,
    background = "white", overwrite = FALSE)`. Inputs as `flk_check_views()`: index rows `x`
    and `photo_links` rows `links`; one tile per (project, site) in `links`. fpr's layout is
    `views = c("road","inlet","upstream","barrel","outlet","downstream"), ncol = 2, by_row = FALSE`.
  - Views checked by calling `flk_check_views()` on the site's links: `view_missing` and
    `view_repeated` rows decide the tile, so the check and the sheet cannot disagree. A repeated
    view always stops the tile (`blank` does not pick between photos); a missing one stops it
    unless `blank = TRUE`, then its panel is background and `detail` names it. A linked view
    not in `views` is not tiled and not a stop.
  - Each photo is turned upright (`derive_upright()`), scaled to fit inside `panel` keeping its
    shape, enlarged when smaller (a sheet wants equal panels), and centred on a `background`
    panel; panels fill `ncol` columns by row or by column; empty trailing cells are background.
  - Bytes, not paths: each photo read once, its SHA-256 checked against `x` (as
    `derive_one()`), handed to magick; the tile staged in a temp folder, encoded with
    `derive_encode()` (PNG `tIME` left out, so a second run is `present`), read back with
    `flk_index_read()` and placed with `organise_place()`/`organise_existing()`: nothing
    overwritten unless asked, never a photo in `x`.
  - File name: the `name` columns of the link rows (`project`, `site`) joined by `_`, refused
    with `name_unsafe()` (`bad_name`), extension from `derive_ext(format)`; two sites given one
    name are `name_clash`, neither written.
  - Statuses: `written`, `overwritten`, `present`, `exists`, `name_clash`, `bad_name`,
    `view_missing`, `view_repeated` (wins where both), `unreadable` (magick cannot read a
    photo, or its row has no path/checksum), `failed` (a photo changed since indexed, or the
    tile read back is not what was made). One site's problem never stops another site.
  - No captions, borders or gaps between panels: not asked for; a caller can add them later
    as arguments.
  - magick stays in Suggests, checked with `derive_need("magick", "Making a sheet")`.

## Phase 1: `flk_sheet_tile()` and its tests (one commit, function + tests)

The Plan review (`review-plan.md`) changed this phase: the unreadable photo is `site_b/truncated.jpg` (not_an_image.jpg is never linked); the landscape is `site_c/photo.png` in a square panel (IMG_0002 is the panel's own 4:3); the shape is read from exact PNG pixels, not `image_trim()`; a site no named view shows is `view_missing` even with `blank`; `no_name` added; `name = "project"` without the column is an argument error; precedence (views, name, clash, photos) documented and tested; case-only name clash tested. Status stays `written`, not `copied`.

- [x] `tests/testthat/test-flk_sheet_tile.R` from fixtures via `views_setup()` (helper-photos.R), no new fixture:
  - four views in a two-by-two layout: tile is 2 x panel wide/high; `sources` in panel order
  - a site missing one view is a `view_missing` row naming it, and no file is written; with `blank = TRUE` it is written and `detail` names the blank view
  - a repeated view is `view_repeated`, no file, with or without `blank`
  - portrait and landscape keep their shapes: `site_a/IMG_0001.JPG` (stored 32x24, orientation 6, upright portrait) beside a landscape (`site_a/IMG_0002.JPG` 24x18); with a distinct `background`, each panel trimmed (`image_trim()` with fuzz) is the fitted size within 1 px; fpr's `"!"` scaling fails this
  - `by_row = FALSE` fills down columns; `ncol` changes the shape
  - a second run is `present`; `overwrite`; never writes over a photo in `x`; `to` required and an existing folder
  - one unreadable photo (`site_b/not_an_image.jpg` linked) fails only its site; a photo changed after indexing is `failed`
  - two projects with one site name and `name = "site"` are `name_clash`; `name = c("project", "site")` separates them; a `/` in a site id is `bad_name`
  - argument checks (views with no default, duplicates, `panel`, `ncol`, `format`)
  - skip without magick, as the derive tests do
- [x] `R/flk_sheet_tile.R` with roxygen and a runnable `@examplesIf requireNamespace("magick")` example on the fixtures (four photos, two by two, then a missing view reported)
- [x] `devtools::document()`; `test-names.R` passes; `pkgdown::check_pkgdown()` clean

## Phase 2: Record what changed
- [x] `research/boundary.md`: the `amalg_cv` row names `flk_sheet_tile()` (#8), what fpr got wrong (forced `"!"` shape, input folder as output) and the tests that show it; note the lineage gap and the crate issue
- [x] `research/dependencies.md`: the image verdict confirmed by `sheet` (#8) too (placing several photos in one image)
- [x] File the crate issue on many-source derivation (after checking crate's visibility); link it from the boundary note: NewGraphEnvironment/crate#80 (crate is public)
- [x] `NEWS.md` development heading bullet; README families paragraph and "Learn more" gain the `sheet` sentence; `CLAUDE.md` opening bullet ("`sheet` does not yet") updated

## Validation
- [x] Tests pass (`devtools::test()`: 907 pass, 0 fail; 36 skips are the existing ExifTool-gated tests)
- [x] `lintr::lint_package()` per-file diff against `origin/main` adds nothing (0 on both)
- [x] `devtools::check()` 0 errors, 0 warnings, 1 note ("unable to verify current time", the machine's, not the package's); `pkgdown::check_pkgdown()` clean
- [x] Public-text grep from CLAUDE.md over the tree finds no private name (the branch's added lines; the tree's only hits are the generic words `time` and `MM`)
- [x] `/code-check branch`: 3 rounds, ended by enumeration (`review-verdict.md`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive`, then `/gh-pr-push` with `Bump: minor`
