# Code-check round 2: branch `5-flk-check-report-missing-views-duplicate` (HEAD 3c18470)

## Checklist read

- `code-check-python.md`: in full.
- `code-check-r.md`, by heading. I read these 19 sections: "Tests that silently do not run", "testthat counts an uncaught error under `error`, not `failed`", "A `skip_if_not()` skips only its own `test_that()` block", "`$` on a list partial-matches…", "`nzchar(NA)` is TRUE…", "`paste()` with a zero-length argument…", "Under `R CMD check`, tests run from a temp dir…", "`sort()` and `order()` collate by `LC_COLLATE`…", "`identical(-0, 0)`…", "`vapply(..., USE.NAMES = FALSE)`…", "`match()` treats NA…", "`expect_false(identical(x, y))`…", "`unlist()` prefixes a `split()` group's name…", "`cli` reads `{.name}`…", "`data.frame()` recycles a scalar…", "`tempfile()` lives in the session tempdir…", "A `pkg::` call in a test…", "`bind_rows()` of all-`NULL`…", "`fs::file_move()`…", "`normalizePath()`…", "Base `file.info()` has no inode column…" and "`ifelse()` with an all-NA test…". I did not read the other headings, about 150, because they name tools this diff does not use (DBI, terra, glue, arrow, duckdb, xml2 and so on).
- `code-check-shell.md`, by heading: none read. The diff is R only and no heading names a tool it uses.
- `code-check-spatial.md`, by heading: none read, for the same reason.
- `code-check.md`: I read the prose of all 14 H3s under `## Mechanisms` and skipped the table rows. I read none of the "Rules that stand alone" headings.

## Round 1 fixes, verified

I tested both fixes by mutation in a detached worktree, which I have since removed:

- **Fix 1 (views test):** I removed `unique()` from `s <- unique(sum_[here & view %in% v])` in `flk_check_views()`. The test "one photo's bytes at two paths at one view is not a repeat" then fails (1 failure). The guard holds.
- **Fix 2 (file identity):** I disabled the `file[known] <- sprintf(...)` line in `flk_check_duplicates()`. "a link to a file is one file reached by two paths" then fails with an error, and "a folder listed twice is the same files" fails twice. The guard holds.
- `fs::file_info()` returns `device_id` and `inode` as double, so `sprintf("%.0f")` does not error.

## Findings

- **[severity: fragile]** R/flk_check_duplicates.R:79-83 (the `file <- paste0("path:", path)` fallback). A path that no longer exists is counted as a file of its own. A `same_bytes` row can therefore report "2 files have the same bytes" when only one of them exists. The function already knows this: `fs::file_info(fail = FALSE)` returned `NA` for that path. The round-1 fix exists so that the report never leads a caller to delete the only copy of a photo. This fallback brings that risk back whenever `x` holds a stale row. That is a normal state for an `x` that is crate's stored `photo_files` table, which builds up rows across index runs while files move: the old path's row stays, and the moved file gets a new row. A caller following "keep one, delete the rest" may keep the path that is gone and delete the real file. The roxygen and the test "a path that no longer exists counts as its own file" both describe this behaviour, so it was a deliberate choice. But it folds "could not be read now" into "a distinct file", which is the absent-folded-into-a-definite-value shape the rules below describe. One fix would be to fall back to path identity only when no path in a checksum group resolves (that keeps the rows-only case, `gone/a.jpg`, working) and otherwise leave missing paths out of `n_files`. Another would be to report missing paths separately or name them in `detail`. The owner should choose.
  - **Probe** (it printed `same_bytes`, `2 files have the same bytes`, and both paths, one of which does not exist):
    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    d <- withr::local_tempdir(); file.copy(system.file("testdata","photos",package="flick"), d, recursive = TRUE)
    p <- file.path(d, "photos"); x2 <- flk_index_read(file.path(p, "site_a"))
    src <- x2$path[basename(x2$path) == "IMG_0002.JPG"]
    new <- file.path(p, "site_b", "IMG_0002_moved.JPG"); file.rename(src, new)
    y <- flk_check_duplicates(rbind(x2, flk_index_read(new)))
    y$detail; y$paths[[1]]; file.exists(y$paths[[1]])   # "2 files ..."; FALSE TRUE
    ```
  - **Rule:** code-check.md "Zero-length, empty, and unset are three different things" ; code-check.md "A guard that fails toward pass"

- **[severity: fragile]** R/flk_check_duplicates.R:110-113 (the `same_name` detail). The round-1 fix changed the `same_bytes` detail to count files (`bytes$n_files`). The `same_name` detail still prints `names_$n_paths` as "%d files are named %s". If a folder is listed twice, or one path is a link to another, the sentence counts a file twice. Listing `site_a` twice together with `resized/` gives "3 files are named img_0001.jpg, with 2 different checksums", but there are 2 files. That is the paths-versus-files confusion the round-1 fix was meant to remove, and it shows up in the one row that still counts paths. Use `names_$n_files` in the sentence, or say "paths".
  - **Probe** (it printed two `same_file` rows and a `same_name` row whose detail begins "3 files", with `lengths(y$paths)` of 2 2 3):
    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    d <- withr::local_tempdir(); file.copy(system.file("testdata","photos",package="flick"), d, recursive = TRUE)
    p <- file.path(d, "photos")
    x <- flk_index_read(c(file.path(p, "site_a"), file.path(p, "site_a", "."), file.path(p, "resized")))
    y <- flk_check_duplicates(x); y$detail[y$problem == "same_name"]   # "3 files are named img_0001.jpg, ..."
    ```
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

No other issues. I checked `flk_check_read()`, `flk_check_views()`, `check_rows()`, `check_order()` and the empty-input paths (zero rows, `split()` of nothing, `sprintf()` of zero-length vectors), and none of them showed a defect.
