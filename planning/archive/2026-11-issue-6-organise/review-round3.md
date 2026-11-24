# Code-check round 3 (#6)

## Checklist read

- code-check-python.md: in full (no rule applies: the diff has no Python).
- code-check-r.md, by heading: 17 of 132 read in full: "Cross-function consistency for label/string normalization"; "as.POSIXct on a Date pins UTC midnight; on a character it uses the machine zone"; "as.POSIXct on character infers ONE format for the whole vector"; "`nzchar(NA)` is TRUE — non-empty checks silently pass NA"; "`paste()` with a zero-length argument returns length ONE, not zero"; "`identical(-0, 0)` is TRUE in R, and the two still digest differently"; "A scalar helper called from `glue()` or `mutate()` recycles instead of erroring"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "`cli` reads `{.name}` as a STYLE, not a variable, and a fold can swallow an interpolation"; "`[[` on a named ATOMIC vector with an absent key is an error, not `NULL`"; "`tempfile()` lives in the session tempdir, so a path printed in an error names a file R is about to delete"; "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "`normalizePath()` renames through a symlink and returns a missing path as it was"; "Base `file.info()` has no inode column, so `file.info(x)$ino` is NULL and any comparison of it passes"; "`ifelse()` with an all-NA test returns a logical vector, whatever `yes` and `no` are"; "`sub()` takes one replacement, not one per element". 115 not read.
- code-check-shell.md, by heading: 0 read (the diff has no shell, sed, git or `gh` code).
- code-check-spatial.md, by heading: 0 read (no spatial code).
- code-check.md, by heading: the prose of all 14 H3s under `## Mechanisms` (table rows skipped), and "A pluralisation marker takes the quantity of whatever was substituted last". The other headings outside Mechanisms were not read.

## Mechanism

Every earlier finding is one fact derived twice, where the code took the in-memory derivation as
the true one and never checked it against the source that actually decides. Examples: a cli
quantity against the noun it governs; a number's text against the number; a planned status
against what then happened on disk; a strptime parse against the text it parsed; the folder used
to build a target against the folder actually walked. Wherever both derivations exist, the
authority is the disk or the original text. In `flk_organise_rename()` the in-memory side is the
`fold_case()` grouping, and the authority is the file system's own idea of when two names are
one file. The `written` inode list is the only check of the first against the second, and it
records just two outcomes (`copied`, `overwritten`) out of the three that leave a photo at a
target (`copied`, `overwritten`, `present`). The `placed` list, which decides `same_bytes`, is
keyed only on the in-memory side. In `flk_organise_visit()` the parse happens before the guard
that checks the parse against the text, so text strptime cannot read never reaches the guard.

## Places it reaches

- R/flk_organise_rename.R:181-185 and :318-319 (target folder vs the folder walked): holds. Both use `lead[k]`'s levels and the same `to`.
- R/flk_organise_rename.R:356 (temp file in `dirname(target)` vs the walked `dir`): holds. A name part, `sep` and the extension (from `basename()`) cannot hold `/`, so `dirname(target)` is the walked folder.
- R/flk_organise_rename.R:154 and :180 (`stem` vs `ext`): holds. `stem` is cut only where `path_ext_bytes()` found an extension, and both read bytes.
- R/flk_organise_rename.R:189-199 (grouping by `fold_case()` vs the file system's identity): partly. Case is caught in memory. Normalisation, and case folds where R's `tolower()` and the file system's tables differ (final sigma, for one), are left to the disk check below.
- R/flk_organise_rename.R:211-216 (`placed`, keyed on `fold_case(target)`, decides `same_bytes`): **broken**. Same bytes reaching one file under two spellings are not seen as one name (finding 1).
- R/flk_organise_rename.R:219-235 (`written`, the disk-identity backstop): **broken**. A `present` target is not recorded, so a later row reaching the same file by another spelling is not a clash (finding 1).
- R/flk_organise_rename.R:203 and :346 (`sources` vs the target's identity, both from `organise_id()`, device + inode after `normalizePath()`): holds. Both sides use one function. A collision of large inodes rounded to a double would refuse a write, not allow one.
- R/flk_organise_rename.R:297 vs :301 (`written` uses inode only, `sources` uses device + inode): holds in practice. A collision is possible only across devices under `to`, and it fails toward refusing.
- R/flk_organise_rename.R:236-238 vs :232-235 (the two lists cover different status sets): **broken**. They should agree on "a photo is at this target", and they do not (finding 1).
- R/flk_organise_rename.R:271-287 (`organise_join`: `held` and `sums` both through `check_text()`): holds.
- R/flk_organise_rename.R:276-281 (`organise_join` stray message, quantity): holds. Rendered at n = 1 ("1 checksum ... is ... its") and n = 2 ("2 checksums ... are ... their"); the `{.arg}` literals do not reset the quantity.
- R/check.R:72-90 (`text_number()` behind every `check_text()` call, and R/flk_index_link.R:193): holds. Visits, links and rename columns all reach the text through one function, so a numeric site is spelled the same on every path. A classed double goes to its own method.
- R/flk_organise_visit.R:91 vs R/flk_index_link.R:193 (site text from visits vs from a rule): holds. Both go through `text_number()`.
- R/flk_organise_visit.R:99 (`qty()` before `Row{?s}`): holds. R/flk_organise_visit.R:147-155 (`visit_warn` messages): hold. One numeric substitution leads each, and each bullet has no marker.
- R/flk_organise_visit.R:181 vs :191-192 (the strptime parse vs the regex and read-back that check it against the text): **broken**. The parse runs over the whole column before any per-element guard (finding 2).
- R/flk_organise_visit.R:196-198 (candidate instants read back against the clock text): holds. Both sides are ASCII, held so by the regex, and compared as text.
- R/flk_organise_visit.R:129-133 (both readings of a time passed twice give one site set): holds for the two readings a zone can give. Only `each[[1]]` and `each[[2]]` are compared, which is enough because the regex and the read-back allow at most two.
- R/flk_organise_visit.R:135-144 (`why`, `timed` and `sites` kept in step after `twice` is removed): holds. `keep` subsets `sites` and `timed` together.
- R/flk_organise_visit.R:161 (dedup of checksum and site): holds. Both columns are `text_native()` text.

## Findings

- **[severity: bug]** R/flk_organise_rename.R:232-238. A row that finds its photo already at the target (`present`) is added to `placed` but not to `written`. `written` is the only check that asks the disk whether two different spellings name one file. A later row whose name `fold_case()` keeps apart, but the file system takes as the same file (composed vs decomposed accents on macOS; case folds where R's `tolower()` and the file system's tables differ), finds a regular file there, misses in `written`, and goes to `organise_existing()`. Reproduced on this Mac (APFS) in a worktree of HEAD. Two different photos, with sites `"réserve"` and `"réserve"`, `folder = NULL`, `name = "site"`, `overwrite = TRUE`:
  - The first run returns `c("copied", "name_clash")`, which is correct.
  - The second, identical run returns `c("present", "overwritten")`. Row 2's photo replaces the copy row 1 has just reported `present`, so the result is false when it is returned (the file now holds row 2's checksum). The documented promise, "Two photos never share a name … a name the file system takes to be one already written … is refused", fails on any run after the first.
  - Without `overwrite`, the second run reports row 2 as `exists` ("another file is at the target") where the first said `name_clash`, so the same input gives a different verdict on each run.
  - The `same_bytes` side fails the same way through `placed`, keyed on `fold_case(target)` only. One photo's bytes at two paths, given those two site spellings, gives `c("copied", "name_clash")` on the first run, which says "different photos" of one photo's bytes. The second run gives `c("present", "present")`.
  - Fix: record the target's inode for every status that leaves a photo there (`copied`, `overwritten`, `present`), together with its checksum. When a later row lands on one of those inodes, return `same_bytes` if the checksums are equal and `name_clash` if not, so the disk decides both outcomes. A test: copy, then rerun with `overwrite = TRUE`, then assert `y$status[2] == "name_clash"` and that the file holds row 1's checksum.
  - **Rule:** code-check.md "One fact derived twice" ; code-check.md "A guard that fails toward pass" ; code-check-r.md "Cross-function consistency for label/string normalization"

- **[severity: fragile]** R/flk_organise_visit.R:181. `wall <- as.numeric(as.POSIXct(local, format = fmt, tz = "UTC"))` parses the whole `time_local` column before the per-element regex and read-back guard on lines 191-192. In a UTF-8 locale, strptime aborts on any string that is not valid UTF-8, with "input string is too long". So one such `time_local` in an `x` that is not from `flk_index_read()` aborts the whole call with an unclassed base error, instead of reporting that photo under `flick_untimed`, which is what the function promises ("Each is reported by path"). Reproduced on R 4.5.2 in a worktree of HEAD: two rows with no `time`, `time_local` `c("2024-06-01T10:00:00", "2024-06-01T10:00:00\xff")`, `tz = "America/Vancouver"` → `simpleError: input string is too long`. In a C locale the same input parses, so the result depends on the locale. `flk_index_read()`'s own `time_local` is always ASCII, so the crash needs rows from elsewhere; the documented contract accepts "any [data frame] with `path`, `checksum` and `time`, and optionally `time_local`". Fix: run the anchored regex with `useBytes = TRUE` first, and parse only the strings that match. This also puts the regex under the repo rule that outside text is held as bytes before it is matched.
  - **Rule:** code-check-r.md "as.POSIXct on character infers ONE format for the whole vector" ; code-check.md "A guard that fails toward pass"
