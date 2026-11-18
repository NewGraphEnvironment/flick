# Task: `flk_check_*`: report missing views, duplicates and unreadable files (#5)

**If we do it:** one call says what is wrong with a set of photos (a site with no photos, a missing or repeated view, two files with the same bytes, a file that cannot be read), as rows a caller can act on. **If we never do:** each report keeps its own checks, with six views written into the code, and duplicates go on being judged by the second they were taken in.

## Context

flick has one family so far, `index` (#4, merged as PR #10): `flk_index_read()` gives one
`photo_files` row per file (path, SHA-256, size, time, camera, media type, `problem`), and
`flk_index_link()` gives `photo_links` rows (checksum, project, site, view) from a caller's
rule. #5 writes the `check` family: functions that take those rows and return rows saying
what is wrong, deleting, moving and printing nothing. It replaces the jobs of fpr's
`fpr_photo_qa()`, `fpr_photo_qa_df()`, `fpr_photo_qa_missing_all()` (views per site) and the
finding half of `fpr_photo_remove_dupes()` (duplicates). Read the code of all four
(fpr installed): six views written into a regex and a `case_when`; sites listed from folders
named by site id; a repeat found by a pivoted column turning into a list; site ids made
numeric (`as.numeric(site)`, so a site named with letters becomes NA); duplicates grouped by
directory, camera model, ISO and second, so a burst loses frames and identical files with
different times are missed. `research/boundary.md` rows `qa`, `qa_df`, `qa_missing_all`,
`remove_dupes` hold the same, and "Duplicates are reported, not deleted" (owner, 2026-11-16).

Branch `5-flk-check-report-missing-views-duplicate` off origin/main 7755210. Issue has no
comments. CI on main green. crate 0.19.0 installed (flick needs >= 0.17.0; nothing in 0.18 or
0.19 touches the photo tables).

## Decided at the gate

- **Row shape: one row per problem** (owner, 2026-11-17). Its files in a list column `paths`
  (zero-length for a missing view), as flick's warnings carry a `paths` field.
- **flick's own shape, not a crate table** (owner, 2026-11-17): check rows are a report, not
  stored data. Documented in each `@return` and held by one internal prototype.
- (agent, mechanism) Three functions with that one shape, so `rbind()` of their results is
  "one call says what is wrong"; no umbrella function.
- (agent, naming; owner may redirect at approval) `flk_check_read()`,
  `flk_check_duplicates()`, `flk_check_views()`. `read` rather than `unreadable` because a
  file with no EXIF reads fine and is still reported.
- **Duplicates read the rows only, never the disk** (owner, 2026-11-17, after code-check round 4): paths are counted, one path written two ways is `same_path`, a link to a file is documented, and recording links is #11.
- (agent) Fixtures unchanged. The burst and identical-copy cases are made in a test's temp
  copy (`photos_copy()`, `file.copy()`, `exiftool_edit()`), so the twelve index fixtures and
  every count in `test-flk_index_read.R` stay as they are.

## The shared shape (`R/check.R`, internal)

`flk_proto_checks(n)`: a tibble with

| column | type | what |
|---|---|---|
| `check` | chr | the function's detail: `read`, `duplicates`, `views` |
| `problem` | chr | a code (below) |
| `project`, `site`, `view` | chr | where the problem is; NA where it does not apply |
| `key` | chr | what the files share: a checksum, or a name; NA otherwise |
| `paths` | list of chr | the files concerned, sorted radix; `character(0)` for none |
| `detail` | chr | one sentence a person reads |

Rows ordered by `check`, `problem`, `project`, `site`, `view`, `key` (radix). Zero problems
is a zero-row tibble with the same columns and types.

Problem codes:
- `read`: `unreadable` (no checksum), `empty` (size 0), `not_a_photo` (no media type),
  `metadata` (a `problem` on a readable photo, e.g. "no EXIF block", truncated). `detail` is
  the index's `problem` text.
- `duplicates`: `same_bytes` (one SHA-256 at two or more paths), `same_name` (one file name at
  two or more paths with two or more different checksums).
- `views`: `site_empty` (a site the caller names with no linked photo), `view_missing`,
  `view_repeated` (two or more different checksums at one site and view), `view_unnamed` (a
  linked view not in `views`, e.g. a typo), `no_site` (links with a view and no site).

## Phase 1: shared shape and `flk_check_read()`

- [x] Tests first, `tests/testthat/test-flk_check_read.R`, on `flk_index_read()` of the fixtures:
  - every row with a `problem`, no checksum or no media type is a row: `empty.jpg` (`empty`),
    `not_an_image.jpg` (`not_a_photo`), `no_exif.jpg`, `png_named.jpg`, `truncated.jpg`
    (`metadata`), each with its path and the index's text;
  - an unreadable file (mode 000 in a temp copy; skip on Windows and as root) is `unreadable`;
  - clean fixtures give zero rows with the full set of columns and types (identical to
    `flk_proto_checks(0)`);
  - `x` without `path` is a classed error `flick_error_x`.
- [x] `R/check.R`: `flk_proto_checks()` and a row-building helper used by all three functions.
- [x] `R/flk_check_read.R`, roxygen with a runnable example on the fixtures.
- [x] `devtools::document()`, tests green.

## Phase 2: `flk_check_duplicates(x, ignore_case = TRUE)`

- [x] Tests first, `tests/testthat/test-flk_check_duplicates.R`:
  - two identical files with different names (a `file.copy()` in a temp copy) are one
    `same_bytes` row, `key` their checksum, both paths;
  - three copies are one row with three paths (fpr deleted one per group, leaving two);
  - two different photos taken in the same second by the same camera are not `same_bytes`:
    the original `IMG_0001.JPG` and its resized copy (same `time_local` and `camera`, no
    ExifTool needed); and, with ExifTool, two different-pixel JPEGs stamped with one
    DateTimeOriginal, Make, Model and ISO;
  - the original and resized `IMG_0001.JPG` are one `same_name` row with both paths;
    `ignore_case = FALSE` separates `IMG_0001.JPG` from `img_0001.jpg`, the default joins them;
  - one name at two paths with the same bytes is `same_bytes` only, not `same_name`;
  - empty files (which all share one SHA-256) and rows with no checksum are not duplicates
    (`flk_check_read()` reports them);
  - zero-row input gives zero rows.
- [x] `R/flk_check_duplicates.R` with example (the fixtures' `IMG_0001.JPG` pair, and a copy
  made in `tempdir()` for `same_bytes`).
- [x] Document, tests green.

## Phase 3: `flk_check_views(x, links, views, sites = NULL)`

`x` the files rows (for paths), `links` from `flk_index_link()`, joined on checksum. `views`
required, no default. `sites` the sites expected; the sites checked are those plus every
linked site. `sites` with links from more than one project is a classed error.

- [x] Tests first, `tests/testthat/test-flk_check_views.R`, links made with a table rule:
  - a site id that is not a number (`site_a`, `"07a"`, `"007"`) is reported under its own name;
  - a site named in `sites` with no photos is a `site_empty` row;
  - a missing view is a `view_missing` row with no paths;
  - a repeated view is a `view_repeated` row with the paths of every file that repeats it;
    one photo's bytes at two paths at one view is not a repeat;
  - a linked view not in `views` is `view_unnamed`; links with no site are `no_site`, links
    with a site and no view are `no_view` (plan review 8);
  - paths for a view are every path in `x` holding the linked bytes, a copy at another site
    included (plan review 3); a link whose checksum is not in `x` is a classed error (9);
  - `views` and `sites` are character, no NA, no repeats, matched case-sensitively (11);
    `project` comes from the links (10);
  - the site-id test asserts `site_empty` rows for `"07a"` and `"007"` (12);
  - the three functions' results `rbind()` together (17);
  - `views` missing, empty or NA is an error; no default list anywhere in the code;
  - a site with every view gives no row; zero links and no `sites` gives zero rows.
- [x] `R/flk_check_views.R` with example (a table rule over the fixtures).
- [x] Document, tests green.

## Phase 4: package text

- [x] `NEWS.md` line for the `check` family (#5).
- [x] README: a short `check` example with its real output after the index one (run it, paste
  output), and a sentence on what the family reports.
- [x] `research/boundary.md`: the four fpr rows name the function that now covers each job;
  `**Verified:**` line updated.
- [x] CLAUDE.md Repository Context: "the `index` family exists" becomes `index` and `check`
  (above-marker edit, one sentence).
- [x] `pkgdown::check_pkgdown()` (the Check section already selects `flk_check_`),
  `lintr::lint_package()` per file against main, `devtools::check()` 0/0/0.

## Validation

- [x] Tests pass
- [x] `/code-check` clean (once over the branch with `/code-check branch`): 5 rounds, ended on an enumeration (findings.md)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved:
- Each issue test fails against the old behaviour it names; for each guard (no default views,
  site id kept as text, NA/empty checksum excluded, same-bytes vs same-name split,
  zero-length `paths`), restore the defect and record the test going red (mutation table in
  findings.md).
- The three functions' results `rbind()` with each other and with zero-row results
  (one test).
- README output is pasted from a real run, not typed.

