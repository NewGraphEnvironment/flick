# Enumeration after code-check round 3 (#17)

Round 3 found a defect inside round 2's fix (the PCRE message passed as a value but not escaped),
so by `/code-check`'s stopping rule only an enumeration ends the loop. The mechanism, as round 3
named it: text is made safe by hand at each site that uses it (`text_native()` before a
comparison, `useBytes = TRUE` on a regex, `path_show()` before a cli message), and nothing ties a
use to its guard. The candidate set is every encoding- or locale-sensitive call in `R/` and every
cli message. Measured 2026-11-20 at the commit after 6b07513 with round 3's fixes, by
`grep -nE '\b(grepl|grep|sub|gsub|regexpr|gregexpr|regmatches|strsplit|startsWith|endsWith|tolower|toupper|trimws|nchar|substr|substring|chartr|casefold|sprintf|basename|dirname|file\.path|normalizePath|match|unique|duplicated|anyDuplicated|%in%|split|order|sort|factor|table)\(' R/*.R`
(82 lines, comments and roxygen excluded below) and `grep -n 'cli::cli_(abort|warn|inform)' R/*.R`
(16 calls). Round 3's own tables (review-round3.md) cover every exported function's text inputs.

## String calls, by the text they see

| Where | Text it sees | Verdict |
|---|---|---|
| check.R:35, :74 | paths, check columns | `text_native()` first; blank test `useBytes` |
| check.R:43 | check rows, radix order | first key ASCII (`check`), later keys never refused (research/encoding.md) |
| encoding.R:72-122 | the helpers themselves | ASCII-only `tolower()` on ASCII; UTF-8 fold under a UTF-8 locale; `useBytes` on names; `match()` on `text_native()` text |
| flk_index_read.R:117 | `contains`, names | both `text_native()`, `useBytes` (R2) |
| flk_index_read.R:144, :199, :217, :256 | listed paths (bytes), fs type words (ASCII) | base R on `unknown` bytes, measured in a C locale |
| flk_index_link.R:104, :184, :191 | site/view/path from `text_native()` | ok |
| flk_index_link.R:124, :157, :161 | rule and paths | rule marked per pass (R1); bytes pass for text not valid UTF-8 |
| exiftool_read.R:41 | arg paths | `useBytes` (R3) |
| exiftool_read.R:60-63, :106 | arg paths | `useBytes` |
| exiftool_read.R:73 | Windows only | no C-locale question there |
| exiftool_read.R:81-83, :151-162 | ExifTool's JSON values and tag names (valid UTF-8 from jsonlite; base64 decoded to UTF-8 or converted from Latin-1) | no comparison across marks; tag names ASCII |
| exiftool_read.R:135 | SourceFile vs args | both `text_native()` |
| flk_check_duplicates.R:99-168 | paths, names, checksums | `text_native()` at entry; `fold_case()`; `group_rows()`; `strsplit(useBytes)` |
| flk_check_views.R:64-155 | views, sites (normalised before the duplicate checks, R2), site/view/project/checksum columns via `check_text()`/`text_native()` | ok; `sprintf()` builds detail text from values, not templates |
| exif_time.R:9-56 | EXIF times and offsets (validated ASCII patterns) | ok |
| exif_time.R:63-67 | camera make and model | **found here**: `tolower()` compared make and model, so whether a repeated make was dropped depended on the locale. Fixed with `fold_case()`; test |
| jpeg_exif.R:144-148 | EXIF ASCII text, Latin-1 converted to UTF-8 | `trimws()` on valid UTF-8 text, no cross-mark comparison |
| sort_bytes.R:11 | any | radix on a `bytes`-marked key |

## cli messages: does text flick did not write reach a template or a shown value?

| Where | Template values | Verdict |
|---|---|---|
| check.R:52, :59 | `class(x)`, flick's column names | flick's or R's text |
| flk_index_link.R:64, :139, :172, :178 | flick's column names, `class(rule)` | ok |
| flk_index_link.R:80, :89 | counts; paths in a field | ok |
| flk_index_link.R:132 | PCRE message as `{why}`, `path_show()` (R2, R3) | ok |
| flk_index_link.R:186 | duplicate rule paths, `path_show()` | ok |
| flk_check_views.R:65, :72, :89, :102 | static text, counts | ok |
| flk_index_read.R:105 | missing paths, `path_show()`; paths in a field | ok |
| flk_index_read.R:186 | counts; paths in a field | ok |

Result: one further instance (exif_time.R:67), fixed; every other row is guarded or sees only
text flick or R wrote. The set is terminal for this mechanism in `R/` as of this commit.

## Round 4's audit, and the joins it added

Round 4 re-derived the candidate set and found the grep above left out `paste()`/`paste0()`,
which convert text when they join two values under different marks (outside a UTF-8 locale an
"unknown" half's bytes are written as `<c3><a9>`). Its two findings, both on main before this
branch and both fixed with `text_native()` before the join: the camera name (exif_time.R, make
and model) and the joined `problem` text (flk_index_read.R). It also found the `%in%\(` pattern
matches nothing; it re-derived all 36 `%in%` uses as safe.

Every `paste`/`paste0`/`sprintf` call in `R/` (`grep -nE '\bpaste0?\(|sprintf\(' R/*.R`, 33
outside comments), by what it joins:

| Joins | Calls | Verdict |
|---|---|---|
| flick's ASCII text and one value | check.R:54/61, exif_time.R:33/48, exiftool_read.R:61/63/116/130/153/154, flk_check_duplicates.R:136-152, flk_check_views.R:91-155, flk_index_read.R:188/254 | one non-ASCII value cannot meet another mark |
| two outside values | exif_time.R:71 (make, model) and flk_index_read.R:337 (problems) | `text_native()` first (round 4) |
| two outside values | flk_index_read.R:144 (folder and name) | both `unknown`: the folder through `text_native()`, the name from `list.files()` |
| two outside values | flk_index_read.R:326 (two offsets) | both validated as `+hh:mm`, so ASCII |
| one string split and rejoined | flk_check_duplicates.R:166/168 | one mark throughout, re-marked by `text_native()` |

The loop ends on this enumeration: the candidate set (encoding- or locale-sensitive calls, joins,
and cli messages in `R/`) is listed above with a verdict per row, audited by round 4, and its
misses fixed.
