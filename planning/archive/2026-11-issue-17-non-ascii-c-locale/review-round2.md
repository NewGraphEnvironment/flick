# Code-check round 2 — branch 17-non-ascii-paths-outside-a-utf-8-locale-f (HEAD 14e24dd)

## Checklist read

- code-check-python.md: read in full. Nothing in it applies; the diff has no Python.
- code-check-r.md, by heading. Read: "Cross-function consistency for label/string normalization", "`paste()` with a zero-length argument returns length ONE, not zero", "`strsplit()` drops a trailing empty field, so a trailing separator vanishes", "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent", "A library call that dispatches on a global option is not a pure function", "`match()` treats NA as a matchable VALUE, so two unknowns join to each other", "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one", "`on.exit()` at a script's top level never fires", "A `function(...)` mock hides arguments the real callee no longer accepts", "`normalizePath()` renames through a symlink and returns a missing path as it was", "Tests that silently do not run" (11 read, about 123 not read).
- code-check-shell.md, by heading: 0 read. The diff uses no shell.
- code-check-spatial.md, by heading: 0 read. The diff uses nothing spatial.
- code-check.md: read the prose of every H3 under `## Mechanisms` that applies here: "A guard that fails toward pass", "A fixture that cannot reach the failure mode", "A proxy is not the property", "Verification that reads its own output", "A guard's scope, escape hatches, and remedies", "A fix lands in one of two callers that share a harness" and "Restore the bug and prove the guard fires", with the `|` table rows skipped. The other mechanisms (shared working tree, wrapper exit, zero-length, probe broken, written data, serialization, one fact twice) were checked by heading only. Read 0 of the stand-alone, Security and Spreadsheet headings.

Each finding below was reproduced with `pkgload::load_all()` in a detached worktree of HEAD. The worktree has since been removed.

## Findings

- **[severity: bug]** R/flk_check_views.R:61 (and :67 for `sites`). The duplicate check runs on `views` before `text_native()` (line 73). In a C locale, R's `anyDuplicated()` treats one view held under two marks (UTF-8 and "unknown" bytes) as two values, so the guard does not refuse it. Line 73 then makes the two copies byte-identical, and `for (v in views)` (line 148) handles the view twice, so the result has duplicate rows. Reproduced with `views = c("up", "dé" marked UTF-8, the same bytes marked unknown)`, LC_CTYPE=C, and links holding only "up": `anyDuplicated(views)` is 0, and `flk_check_views()` returns two identical `view_missing` rows for that view. In a UTF-8 locale the same input is refused with `flick_error_views`, so the answer depends on the locale, the exact thing #17 sets out to remove. Round 1 listed this ordering as "no problem", but the probe shows otherwise. For `sites` the rows are deduplicated later by `unique(rbind(checked, ...))`, so only the refusal is lost there. Fix: run `text_native()` on `views` and `sites` before the `anyDuplicated()` checks.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization" ; code-check.md "A guard that fails toward pass"

- **[severity: bug]** R/flk_index_read.R:116. `contains` is matched with `useBytes = TRUE` and is never put through `text_native()`. A `contains` marked Latin-1 is compared by its Latin-1 bytes (é = `E9`) against names on disk in UTF-8 (`C3 A9`), so it no longer matches anything. On origin/main, in a UTF-8 locale, `grepl(contains, basename(files), fixed = TRUE)` converted both to UTF-8 and matched. Reproduced: a folder holding `sé.jpg` and `contains = iconv("é", "UTF-8", "latin1")` gives 0 rows, while the UTF-8 spelling gives 1. This makes it a regression. Every other text input on the branch (`ext` through `fold_case()`, `rule`, `views`, `sites`, table paths) goes through `text_native()`, which converts Latin-1 to UTF-8 so that "its letters keep their meaning". `contains` is the one input left out. Fix: `contains <- text_native(contains)` before the `grepl()`.
  - **Rule:** code-check-r.md "Cross-function consistency for label/string normalization" ; code-check.md "A fix lands in one of two callers that share a harness"

## Checked, no problem found

- Fix 1, the `join()` zero-length guard. The other zero-length paths in `walk()` work: `file_info(character())`, `path_type_resolved(full[link])` with no links, and an empty folder or one holding only hidden entries. `file.path(d, character())` is already `character(0)`. `list.files(no.. = TRUE, all.files = FALSE)` never returns `.` or `..`, so no entry can recurse into its own folder.
- Fix 2, `link_by_pattern()`. Tried a rule marked "unknown" and valid in UTF-8, in C and UTF-8 locales; an ASCII rule; and a path that is not valid UTF-8 in the bytes pass. `substring()` offsets match `useBytes` in each pass.
- `sort_bytes()` on a mix of UTF-8 and "unknown" non-ASCII keys, in C and UTF-8 locales: no refusal, byte order.
- `check_order()` radix with a later key that is non-ASCII and "unknown", including when that key's first element is non-ASCII: no refusal in either locale.
- `exiftool_alias()` and the `unlink()` cleanup: the targets are regular files (`gone` excludes directories and links to directories), so removing the links touches no target.
- `fold_case()` restores LC_CTYPE through `on.exit()`, which also runs on error.

## Outside this diff (pre-existing, not counted)

- R/flk_index_link.R:130 passes `conditionMessage(probe)` to `cli_abort()` as a message element, where cli reads `{...}` in it as glue. For a rule such as `"/(?<site>[\\x{4e00}-\\x{9fff}]+)/"` this fails with "Could not parse cli `{}` expression: `9fff`" instead of raising `flick_error_rule`. The line is unchanged from origin/main. Worth its own issue.
