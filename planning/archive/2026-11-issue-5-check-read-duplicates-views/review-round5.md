# Code-check round 5: rows-only flk_check_duplicates() and check_text()

Reviewed `git diff origin/main...HEAD` at 37706f4. The repository was not edited. Mutation probes ran in a detached worktree, which has since been removed.

## Checklist read

- code-check-python.md: in full. Nothing in it applies; the diff has no Python.
- code-check-r.md, read by heading. Sections read in full:
  - "Tests that silently do not run"
  - "testthat counts an uncaught error under `error`, not `failed`"
  - "A `skip_if_not()` skips only its own `test_that()` block"
  - "`$` on a list partial-matches, so a longer sibling key answers for a missing one"
  - "`nzchar(NA)` is TRUE — non-empty checks silently pass NA"
  - "`paste()` with a zero-length argument returns length ONE, not zero"
  - "`identical()` on two reader results tests the reader, not the file"
  - "`sort()` and `order()` collate by `LC_COLLATE`, so a canonical form is locale-dependent"
  - "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames, row names included"
  - "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"
  - "`expect_false(identical(x, y))` cannot fail when the two are different types"
  - "`unlist()` prefixes a `split()` group's name, so reassembling by name silently yields all-NA"

  About 150 headings were not read, none of them about a tool or shape this diff uses.
- code-check-shell.md, read by heading: no heading names a tool or shape in this diff. 0 read, all not read.
- code-check-spatial.md, read by heading: no heading names a tool or shape in this diff. 0 read, all not read.
- code-check.md:
  - The prose of all 14 H3s under `## Mechanisms` (tables and evidence skipped). I read in detail: "A guard that fails toward pass", "A fixture that cannot reach the failure mode", "A proxy is not the property", "Verification that reads its own output" and "Restore the bug and prove the guard fires".
  - Of "Rules that stand alone", the "Documentation Staleness" index line only.

## Mechanism

**When a check's identity changes, everything derived from the old identity has to be derived again.** Round 4 changed what a duplicate is identified by: the file on disk before, the path's text now. Two kinds of thing were built on the old identity:

- prose that says what one item is;
- code that turns a path into a place.

Each must now hold using only what the text shows. The places this reaches, each with a verdict:

| place | verdict |
|---|---|
| `flk_check_duplicates()` roxygen (description, `@param x`, `@return`, the `detail` counts) | **Consistent.** It says paths, not files, and no disk read. The `same_path` "spellings" count, the `same_bytes` and `same_name` "places" counts, and the "different checksums" count each count what their sentence says. Checked by probe, including a path written two ways inside a name group. |
| `where <- fs::path_norm(path)` (R/flk_check_duplicates.R:80) | **Defect (finding 1).** `path_norm()` also collapses `..`. Whether `a/L/..` is `a` depends on the disk (is `L` a link?), which the text cannot show. So it joins two different files, against the function's own rule that "what the text cannot show is not joined". |
| `flk_check_read()` roxygen cross-reference to duplicates (R/flk_check_read.R:23-25, and man/flk_check_read.Rd:29) | **Stale (finding 2).** It still describes the file-identity design. |
| README.md, NEWS.md, research/boundary.md, the CLAUDE.md bullet | **Consistent.** They say "paths", or describe the jobs only. |
| tests: link, path gone from disk, working directory, two-checksum snapshot, two spellings in a name group | **Consistent.** Each asserts rows-only behaviour and would fail if a disk read came back (the cwd test unlinks the copy and compares). The test file's header comment still says "files", which is harmless. |

**A second, smaller mechanism: the blank-is-missing rule is applied column by column.** `check_text()` covers:

- `checksum`, `media_type` and `problem` in `flk_check_read()`;
- `checksum` in `flk_check_duplicates()`;
- `checksum`, `site` and `view` in `flk_check_views()`.

It does not cover `path` anywhere, `project` in `flk_check_views()`, or `size`. These are not findings, for three reasons:

- `flk_index_read()` never writes a missing path.
- `flk_index_link()` always sets `project`.
- `read.csv()` reads an all-blank column as logical `NA`.

Out of contract, an `NA` path loses its entry in `check_rows()`, because `sort()` drops `NA`. In `flk_check_read()` that gives a row with `paths = character(0)`. In `flk_check_duplicates()` it gives "2 paths" with one path listed.

The column that is covered but whose test cannot see the fix is `problem` (finding 3).

## Findings

- **[severity: bug]** R/flk_check_duplicates.R:80: `fs::path_norm()` removes `..` from the text alone. When the component before `..` is a symbolic link to a directory, the text names a different file from the one it seems to.
  - Effect: a genuine copy elsewhere on disk is joined to the original as `same_path`, "one path is written 2 ways", which the docs define as "not a copy". No `same_bytes` row is made. A real duplicate is reported as a non-duplicate and mislabelled.
  - This is the one direction the rows-only design was meant to avoid. A link to a file errs toward an extra `same_bytes` row, which is safe and documented. This errs toward hiding a copy.
  - The roxygen says "What the text cannot show is not joined". The code comment says "`.` and `..` removed".
  - Remedy: join only what the text does show. Drop `.` segments and repeated `/`, and keep `..` as written. A path with `..` then stays a second path, and a copy is `same_bytes`, as a link is. Alternatively, document that `..` is collapsed lexically.
  - Probe (macOS or Linux):

    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    t <- tempfile(); src <- system.file("testdata","photos","site_a","IMG_0002.JPG", package="flick")
    dir.create(file.path(t,"root","site"), recursive=TRUE); dir.create(file.path(t,"other","site"), recursive=TRUE)
    dir.create(file.path(t,"other","deep"))
    file.copy(src, file.path(t,"root","site")); file.copy(src, file.path(t,"other","site"))   # a real copy
    file.symlink(file.path(t,"other","deep"), file.path(t,"root","L"))
    x <- suppressWarnings(flk_index_read(c(file.path(t,"root","site"), file.path(t,"root","L","..","site"))))
    normalizePath(x$path)                       # two different files: other/site/... and root/site/...
    flk_check_duplicates(x)[c("problem","detail")]
    #> same_path  one path is written 2 ways (a folder listed twice, say)   <- no same_bytes row
    ```
  - **Rule:** code-check.md "A proxy is not the property"

- **[severity: bug]** R/flk_check_read.R:23-25 (and the generated man/flk_check_read.Rd:29): the sentence reads "One file listed under two paths (a link, or a folder listed twice) is two rows here; [flk_check_duplicates()] reports the paths as one file." This is left over from the disk-read design and is now false on both counts:
  - A link is reported by `flk_check_duplicates()` as `same_bytes`, "2 paths have the same bytes": a second path that looks like a copy, not one file.
  - The files `flk_check_read()` reports as `empty` or `unreadable` are left out of `flk_check_duplicates()` altogether. An empty file in a folder listed twice is two `empty` rows here and nothing at all there.

  A reader following the cross-reference expects the duplicates check to merge those rows, and it does not. Probe:

    ```r
    d <- file.path(tempfile(), "photos"); dir.create(d, recursive = TRUE)
    file.copy(system.file("testdata","photos","site_a","IMG_0002.JPG", package="flick"), d)
    file.create(file.path(d, "empty.jpg")); file.symlink(file.path(d,"IMG_0002.JPG"), file.path(d,"link.jpg"))
    x <- flk_index_read(c(d, file.path(d, ".")))
    flk_check_read(x)$problem                       #> "empty" "empty"
    y <- flk_check_duplicates(x); y$detail          #> "2 paths have the same bytes" (IMG_0002 + link, 4 spellings)
                                                    #>  + two same_path rows; nothing for empty.jpg
    ```
  - **Rule:** code-check.md "Documentation Staleness"

- **[severity: fragile]** tests/testthat/test-flk_check_read.R:78: the test "a blank, as a CSV round trip writes a missing value, is missing" cannot fail if `check_text()` is removed from `said` (R/flk_check_read.R:42).
  - Why: every fixture row with `problem = ""` also has a blank checksum or a blank media type, and those give a stronger code. The test also never asserts `detail`.
  - The case the fix exists for is not in the fixture: a fully read photo whose `problem` came back `""` from a CSV.
  - Mutation, run in a worktree: replacing `check_text(col("problem", ...))` with `as.character(...)` left test-flk_check_read.R at 0 failed and 0 errors. Yet `flk_check_read(data.frame(path = "d.jpg", checksum = strrep("a", 64), size = 10, media_type = "image/jpeg", problem = ""))` then returns a false `metadata` row with `detail = ""`. On the shipped code it correctly returns no row.
  - Remedy: add that row to the fixture and assert it gives no row.
  - **Rule:** code-check.md "Restore the bug and prove the guard fires" ; code-check.md "A fixture that cannot reach the failure mode"
