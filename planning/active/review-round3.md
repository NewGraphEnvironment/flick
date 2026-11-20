# Code-check round 3 (#17), branch against origin/main (merge-base f9b50dc), HEAD 6b07513

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped. 24 other headings not read.
- code-check-r.md: 10 headings read: "`cli` reads `{.name}` as a STYLE, not a variable, and a fold can swallow an interpolation"; "`tryCatch(warning = )` DISCARDS the value the expression produced"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "Cross-function consistency for label/string normalization"; "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`normalizePath()` renames through a symlink and returns a missing path as it was"; "`deparse()` re-encodes non-ASCII, so it answers about itself rather than the file"; "`paste()` with a zero-length argument returns length ONE, not zero"; "A database driver's value is not a base R type — and it fails twice". 112 not read.
- code-check-shell.md: none read (no shell in the diff); 72 not read.
- code-check-spatial.md: none read (nothing spatial in the diff); 94 not read.

Probes ran in a detached worktree of HEAD (since removed), with R 4.5.2, cli 3.6.6 and fs 2.1.0 on macOS. Each probe ran twice: in a UTF-8 session (`en_US.UTF-8`) and under `LC_ALL=C Rscript`. Every string was a literal created in that session; none was created before a `Sys.setlocale()` call. A `"\xe9"` / `"\xff"` literal comes back marked "unknown" in both sessions.

## The mechanism

R1 and R2 come from one assumption. Each site that does something sensitive to marks or locale assumes its text was already made safe for that operation. But the safe form is applied by hand at each site, and two lists have to agree by hand:

1. the places that normalise (`text_native()` for comparing, `useBytes = TRUE` for a regex, `path_show()` for showing text in a cli message);
2. the places where outside text meets an operation that depends on its mark or the locale (`unique`/`match`/`%in%`/`anyDuplicated`, a regex, `tolower`, a cli template or a cli-rendered value).

Nothing ties a member of list 2 to a member of list 1. So every fix so far has been one more pairing:

- R1: `join()` pairing;
- R1: rule marking;
- R2: `views`/`sites` normalised before the duplicate check;
- R2: `contains`;
- R2: `{why}` as a value.

The two findings below are members of list 2 that still have no partner. Both sit in branches built for text that is not valid UTF-8, which the fixtures do not reach.

## Findings

- **[bug]** R/exiftool_read.R:41 — `exiftool_arg()` tests whether a path is absolute with `grepl("^(/|...)", p)` without `useBytes = TRUE`.
  - **What happens:** in a UTF-8 locale, a path that is not valid UTF-8 makes `grepl()` warn twice ("unable to translate ... to a wide string", "input string 1 is invalid") and return FALSE. That holds even for `/tmp/d\xe9.png`. The absolute path is then joined to the working directory: `exiftool_arg("/tmp/d\xe9.png")` gives `"<cwd>//tmp/d\xe9.png"` (probed).
  - **Why the existing guards miss it:** `gone` tests the original `paths`, so it does not catch this. `exiftool_alias()` then makes its link (this is exactly the non-UTF-8 case it was added for) to the wrong, missing target. Probed: `Sys.readlink()` of the alias gives `<cwd>//tmp/d\xe9.png`.
  - **Effect:** exiftoolr's `exif_read()` checks `file.exists()` on every argument and `stop()`s the whole call for one missing file (`missing_files <- path[!file.exists(path) | dir.exists(path)]`). So one PNG, TIFF, HEIC or video under an absolute folder whose path is not valid UTF-8 means:
    - every other non-JPEG row in that `flk_index_read()` call gets "ExifTool failed: ..." with no metadata;
    - the two `grepl()` warnings leak out of `flk_index_read()`, which nothing suppresses.

    This happens on Linux in a UTF-8 locale whenever ExifTool is installed. A relative path gets the right answer only by accident (FALSE is the right answer there), and its warnings still leak.
  - **Same mechanism one line away:** the commit made the line-break `grepl()` at :106 `useBytes = TRUE` but not this one.
  - **Why tests miss it:** the only test with a name that is not valid UTF-8 (test-flk_index_read.R:895) uses a `.jpg`, which flick reads itself, so `exiftool_alias()`'s branch for such paths is never reached by a real file.
  - **Fix:** `useBytes = TRUE` on :41. A Linux test with a PNG (or a mocked `exiftool_run`) under an absolute non-UTF-8 folder would reach it.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness" ; code-check.md "A fixture that cannot reach the failure mode"

- **[bug]** R/flk_index_link.R:131-135 — the R2 fix passes PCRE's message to cli as `{why}`. That keeps `{...}` from being evaluated, but the text not written by flick still reaches cli's renderer without `path_show()`.
  - **What happens:** in a UTF-8 locale, take a rule that is not valid UTF-8, marked "unknown" (e.g. `readLines()` of a Latin-1 file; `text_native()` converts only text marked `latin1`) and with a syntax error after the bad byte, e.g. `"(?<site>[z-a]\xe9)"`. PCRE's message quotes `a]\xe9)`.
  - **What the caller gets:** cli warns twice ("unable to translate ... to a wide string") and then raises its own unclassed `simpleError` "input string 1 is invalid UTF-8", in place of `flick_error_rule`. Probed, UTF-8 session: class `simpleError,error,condition`, 2 warnings.
  - **What is fine:** the same rule under `LC_ALL=C`, an "unknown" valid-UTF-8 rule in either locale, and a rule holding `{x}` all give `flick_error_rule` with no warning.
  - **Why it matters:** this is the bytes-only rule branch the code supports on purpose ("A rule that is not valid UTF-8 matches by bytes only"). `path_show()` exists for exactly this, and every other cli message showing outside text goes through it.
  - **Fix:** `why <- path_show(conditionMessage(probe))`.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

### Outside the diff, existing before this branch (not counted)

- R/flk_index_link.R:75-76 tests `is.na(x$checksum)` / `is.na(x$media_type)` raw, while every check reads the same columns through `check_text()`, because a CSV round trip brings NA back as `""`. Given such rows, `flk_index_link()` links every unreadable file under checksum `""`: the "join every empty file to every site" its own roxygen warns against. `flk_check_views()` then refuses the result as a stray checksum. Not an encoding issue; noted only because it is the same two-lists shape (normalised in the checks, not here).

## Enumeration: text inputs of each exported function

"Normalised" means made byte-comparable (`text_native()` / `check_text()` / `fold_case()`) or handled by bytes (`useBytes`, `fixed`) before its first comparison, match, regex, duplicate check or sort.

| function | input | first sensitive use | normalised before it? | verdict |
|---|---|---|---|---|
| flk_index_read | `path` | `file.exists()`, `index_is_link()` (:103) | yes, `text_native()` :100; fs gets `path_fs()` | ok |
| flk_index_read | listed names (list.files) | `join()`, `unique()`, `sort_bytes()` | come back "unknown", joined to a native dir | ok |
| flk_index_read | `ext` | `%in%` against file extensions (:197) | yes, `fold_case()` (calls `text_native()`), both sides; extensions by `path_ext_bytes()` (useBytes) | ok |
| flk_index_read | `contains` | `grepl()` (:117) | yes, `text_native()` + `fixed`, `useBytes` | ok |
| flk_index_read → exiftool_meta | `paths` → `arg` | `grepl()` for absolute (exiftool_read.R:41) | **no**: no useBytes | **finding 1** |
| flk_index_read → exiftool_meta | `arg` line-break test (:106), alias ext `sub()` (:60) | — | useBytes | ok |
| flk_index_read → exiftool_meta | `SourceFile` vs `args` | `match()` (:135) | yes, `text_native()` both sides | ok |
| flk_index_read → exiftool_meta | ExifTool values | `trimws()`, `grepl()` in exif_time.R | UTF-8 from jsonlite, or base64 decoded then Latin-1 → UTF-8; always valid | ok |
| flk_index_read → jpeg_meta | EXIF ASCII fields | `trimws()` (jpeg_exif.R:148), exif_time regexes | valid UTF-8 or Latin-1 → UTF-8 before `trimws()` | ok |
| flk_index_link | `x$path` | rule match / table `match()` | yes, `text_native()` :71 | ok |
| flk_index_link | `x$checksum`, `x$media_type` | `is.na()` only; `duplicated()` on checksum | not normalised (hex ASCII in practice) | ok for encoding; blank `""` noted above |
| flk_index_link | `project` | not compared; stored | not normalised (checks normalise it on read) | ok |
| flk_index_link | `rule` (string) | `regexpr()` probe (:124) | yes, `text_native()` :116, marked per pass | ok; its error text: **finding 2** |
| flk_index_link | captured `site`/`view` | `duplicated()`, `order_bytes()` | yes, `text_native()` :163 | ok |
| flk_index_link | `rule$path` | `duplicated()` (:184), `match()` (:191) | yes, `text_native()` :183 | ok |
| flk_index_link | `rule$site`/`rule$view` | `nzchar()`, later `duplicated()` | yes, `text_native()` :194 | ok |
| flk_check_read | `x$path` | `check_rows()` → `unique()`/`sort_bytes()`; `check_order()` | `text_native()` inside `check_rows()` before both | ok |
| flk_check_read | `checksum`, `media_type`, `problem` | `is.na()`; `problem` copied into `detail` | `check_text()` | ok |
| flk_check_duplicates | `x$path` | `path_tidy()`, `basename()`, `unique()`, `%in%` | yes, `text_native()` :84; `path_tidy()` re-normalises its strsplit/paste output | ok |
| flk_check_duplicates | `checksum`, `symlink` | `group_rows()`/`match`/`==` | `check_text()` | ok |
| flk_check_duplicates | file names (`ignore_case`) | `group_rows()` | `fold_case()` or `basename()` of native | ok |
| flk_check_views | `views`, `sites` | `anyDuplicated()` (:64, :71) | yes, `text_native()` just before (R2 fix) | ok |
| flk_check_views | `x$path` | `held %in%` subset | `text_native()` :76 | ok |
| flk_check_views | `x$checksum`, `links$checksum/site/view` | `%in%`, `unique()` | `check_text()` | ok |
| flk_check_views | `links$project` | `unique()`, `%in%` | `text_native()` (blank `""` kept as a value, unlike `check_text()`) | ok for encoding |
| check_rows (all checks) | `project`/`site`/`view`/`key` | `check_order()` radix | normalised by every caller; `check_rows()` itself does not | ok (first radix key `check` is ASCII) |

## Enumeration: cli calls

| site | template | text not written by flick in the template? | in a rendered value? | verdict |
|---|---|---|---|---|
| check.R:52 `check_need` | `{.arg {arg}}` `{.cls {class(x)}}` | no | `class(x)` of the caller's object | ok |
| check.R:59 `check_need` | `{.field {col}}` | no | no (flick column names) | ok |
| flk_check_views.R:65, :72 | literal | no | no | ok |
| flk_check_views.R:89 | counts | no | no | ok |
| flk_check_views.R:102 | count | no | no | ok |
| flk_index_read.R:105 | `{.path {path_show(missing)}}` | no | paths, through `path_show()`; also in the `paths` field | ok |
| flk_index_read.R:186 (`flick_unlisted`) | `what$says` pasted in: flick's own text | no | no; paths only in the field | ok |
| flk_index_link.R:64 | `{.field {col}}` | no | no | ok |
| flk_index_link.R:80, :89 | counts | no | no; paths in the field | ok |
| flk_index_link.R:132 | `{why}` | no (R2 fix) | **yes: PCRE message quoting the rule, not through `path_show()`** | **finding 2** |
| flk_index_link.R:139 | literal | no | no | ok |
| flk_index_link.R:172 | `{.cls {class(rule)}}` | no | class of the caller's object | ok |
| flk_index_link.R:186 | `{.path {path_show(dup)}}` | no | through `path_show()` | ok |

Also checked and clean:

- every `{...}` value is a value, never pasted into the template;
- `exiftool_meta`'s `conditionMessage(res)` goes into the `problem` column, not to cli;
- the `stray` checksums are counted, never shown.

## Verdict

Two bugs, both one extra pairing of the same mechanism, in branches that only text not valid UTF-8 reaches.
