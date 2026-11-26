# Plan review for #8 (Plan agent, spawned 2026-11-26T14:07:53Z, background beside Phase 1)

Blockers raised: 2
Owner forks: 0

| # | Finding | Kind | Verdict |
|---|---|---|---|
| 1 | Linking `site_b/not_an_image.jpg` never reaches magick: its media type is NA and `flk_index_link()` drops it | Blocker | Right about the fixture. The test as written hand-wrote non-image bytes; switched to `site_b/truncated.jpg`, which is linked (`image/jpeg`) and refused by magick |
| 2 | `IMG_0002.JPG` is 4:3, the panel's own shape, so the landscape half of the shape test cannot tell fitting from squashing | Blocker | Right. Landscape is now `site_c/photo.png` (3:2) in a square 40 x 40 panel, so both photos leave background bands a squash would not |
| 3 | `image_trim()` on a JPEG tile is fragile | Assumption | Already found by probe (37 px, not 40): the test reads exact pixels of a PNG tile against a magenta background |
| 4 | `organise_place()` returns `copied`, not `written`; keep `copied` | Assumption | Mapping already in `sheet_one()`. Kept `written`: a tile is not a copy of anything, and `copied` would say it was |
| 5 | `flk_check_views()` returns problem rows, no checksums; it aborts on link checksums not in `x`; repeats count different bytes only; which path is read is unstated | Assumption | Checksums come from `links` with `unique()`, as written. The abort is an argument error (links not made from `x`), the same as the check's, and is documented. The path read is now the first of the paths holding those bytes, by bytes |
| 6 | NA site or project; `name = "project"` with no project column | Gap | NA sites are not tiled (the check reports them as `no_site`); an NA name part is `no_name`. `name = "project"` with no `project` column is now an argument error |
| 7 | With `blank = TRUE` a site whose every view is missing gets an all-background image | Gap | Fixed: a site no named view shows is `view_missing` whatever `blank` says; tested |
| 8 | Names differing only in case | Gap | Already grouped with `fold_case()` and the `file_seen`/`organise_id` check; test added |
| 9 | Precedence of statuses unstated | Ordering | Order is views, then name (`no_name`, `bad_name`), then clash among sites still to be written, then reading photos. A site stopped by its views takes no name, so it clashes with none. Documented in the roxygen; overlap tested |
| 10 | `site_a/IMG_0001.JPG` matches two fixtures | Assumption | Already `/photos/site_a/IMG_0001.JPG` in the tests |
| 11 | Factor the read-and-check out of `derive_one()`; check PNG byte stability | Assumption | Declined the refactor: eight lines whose details differ (per view), and `derive` is not this issue's. PNG stability is tested (second run `present` with `format = "png"`) |
| 12 | One row per site, not only per image written; `blank` for missing views only | Acceptance | Both stated in the PR body |
| 13 | The `bad_name` test needs hand-made links | Acceptance | It sets `links$site` directly |

## Files the plan names

R/flk_sheet_tile.R
tests/testthat/test-flk_sheet_tile.R
R/flk_check_views.R
R/derive.R
R/flk_organise_rename.R
research/boundary.md
research/dependencies.md
NEWS.md
README.md
CLAUDE.md
