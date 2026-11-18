# Plan review for #11 (Plan agent, 2026-11-18)

## Review of the #11 plan (`planning/active/task_plan.md`) against the issue and the code

The work moved while I reviewed it. Phase 2 is committed (4cf529f), Phase 3 is uncommitted in the working tree, crate#76 is staged in `/Users/airvine/Projects/repo/crate-76`, and `planning/active/review-crate76-round1.md` exists. I reviewed the plan and what has landed so far.

### Answers to the probe questions

**1. `crt_schema_conform()` and the undeclared `symlink` column.** Confirmed: the column passes through untouched.
- `crt_schema_validate()` only checks that required columns are present (crate `R/crt_schema_validate.R:38-46`).
- `crt_schema_apply()` skips any column the data does not hold, changes declared columns in place and never reorders (`R/crt_schema_apply.R:58-77`). So column order cannot change.
- A declared `string` column is changed only `if (!is.character(x))`, by `as.character()` (`:68`). An all-NA logical `symlink` from a CSV becomes `NA_character_`.
- An `fs_path` value would keep its class, because it is already character. The implementation calls `as.character()` on the `fs::link_path()` fallback (flick `R/flk_index_read.R:186`), so that is covered.
- `crt_schema_fingerprint_check()` reads only `schema_version` (crate `R/crt_schema_variant.R:70-74`). It does not matter here.

**2. fs behaviour.**
- `fs::file_info()` defaults to `follow = FALSE`, so it reads the entry itself (lstat). `fs::is_link()` is `file_info(path)$type == "symlink"`, with `fail = TRUE`.
- A path that does not exist returns FALSE with no error (`fs::is_link("/nonexistent/zz")` gives FALSE).
- `fs::link_path()` is `path_tidy(readlink)`. It is not "as the link holds it": it collapses `//`, drops a trailing `/` and turns `\` into `/` (`path_tidy("a\\b.jpg")` gives `"a/b.jpg"`).
- On this Mac, `tempdir()` is `/var/folders/.../T//Rtmp...`. With `fs::link_path()`, the plan's test "symlink equal to the target as written" would have failed.
- A relative target comes back unresolved.
- Before the change, a dangling link in `index_fill()` gave `file.size()` NA, `digest()` an error ("The file does not exist", caught to NA), and the problem "cannot read the file".
- A dangling link given directly by path was refused by `file.exists()` (`R/flk_index_read.R:86` before the change).
- The implementer found both of the last two points (findings.md "Measured while building") and switched to `Sys.readlink()`. But Decision 1 at `task_plan.md:13` still says `fs::link_path()`, so it is now out of date.

**3. Duplicates check.** This works as intended for a link whose own name is the link.
- Same bytes: the in-progress `groups(..., files = TRUE)` splits `which(!link)` by `checksum`. Links are left out of both the counts and the `paths` list.
- Same path: still keyed by `where` over all rows, so a link written two ways gives one row keyed by its one checksum.
- Same name: still uses all rows.
- A link alone with its target gives no row. I found no case of a link-only group giving a wrong row. The problems are about what the column cannot see (see the Blocker below).

**4. Other readers of `photo_files` columns.** None reads by position.
- `flk_check_read()` reads `size`, `media_type` and `problem` by name (`R/flk_check_read.R:38`).
- `flk_index_link()` reads `path`, `checksum` and `media_type` by name.
- README and the examples select columns by name, and there are no snapshots. The two `names(x)` checks in the tests were updated.
- What the plan misses is wording, listed under Gap below.

### Findings

**Blocker: a path reached through a linked folder is still read as a copy, so dropping the caveat makes "keep one, delete the rest" unsafe.**
- `symlink` marks only a path whose last part is a link. Rows reached through a linked directory have `symlink` NA.
- `index_list()` walks a linked directory given as a top-level path. It reports only links found inside (`R/flk_index_read.R:142-146`). `fs::dir_info("/tmp")` and `fs::dir_info("/private/tmp")` both list 24 entries, so fs follows a linked directory given as the path.
- On macOS `/var` and `/tmp` are links (`fs::is_link` is TRUE), so every temp path is reached through one.
- `flk_index_read(c(dir, link_to_dir))` gives every file twice, both rows with `symlink` NA. Same bytes lists both, and deleting either one deletes the only copy.
- The plan's rationale at `task_plan.md:27-28` ("cannot delete the target") overclaims. The in-progress roxygen (`R/flk_check_duplicates.R`, diff lines 13-25) removes "Before deleting a path as a duplicate, check it is not a link to the one kept" and adds no caveat about linked folders.
- Fix: keep a caveat beside the `..` one (a path through a linked folder is not marked). Add a test that pins this behaviour.
- The crate side has the same problem: the `photo_files.yaml` description "a link and its target are one file, not two copies", and the decision note's Consequence "leaves rows with `symlink` out of the copies". `review-crate76-round1.md` already raises it there.

**Assumption: the crate column note is false.**
- The note says "a row with `symlink` and a row without it that share a checksum may be one file at two paths, and are never two copies" (staged `photo_files.yaml` notes; plan `task_plan.md:60-61`).
- Counter-case: link L points to T, T is not indexed, and C is a real copy. L and C share a checksum, are not one file, and stand for two copies (T and C).
- Suggested wording: "a row with `symlink` is never itself a copy".

**Assumption: the owner has not decided a fork in the stored data, NA meaning both "not a link" and "did not look".**
- The `'null'` text and the decision's Consequence make NA mean either. A deduplicating reader therefore cannot trust NA, which undercuts decision 2's case that any reader needs this column.
- The alternative: an absent column means "did not look", and NA in a present column means "looked, not a link".
- The plan settles this through wording, not as a decision for the owner.

**Assumption: a second fork the owner has not decided.**
- The alternatives in the decision note do not include a file identity (device and inode, or the resolved real path recorded at index time).
- That answers the question actually being asked, "are these two rows one file?", for links, linked folders, `..`, relative versus absolute paths and hard links. One-hop link text answers it only for a link at the end of the path.
- Like `symlink`, it would be read once by the index. The owner should see this alternative before a public schema commits to `symlink`.

**Ordering: flick could ship a name crate has not accepted.**
- "No blocking" (`task_plan.md:23-25`) lets flick merge `symlink` before the crate PR is even approved. crate#76 is still in review round 1, and its findings could rename or reshape the column. Flick would then have written rows under a name crate rejected.
- Suggest flick waits at least for the owner to approve the crate PR's column name and meaning, not for the release.
- Note the crate-76 base is v0.20.0 (local crate `main` is 0.19.0), so the floor bump will be to a later version than 0.20.0.

**Gap: the schema's `decisions:` list does not name the new note.** The staged `photo_files.yaml` (crate `:138-139` on main) still lists only `20261116_photo_tables.md`. Nothing tests this direction. It is also in the crate review.

**Gap: no `relative_to` key on `symlink`.** crate already has `relative_to` (on `path`, `photo_files.yaml:34`). `symlink` is relative to a different base (the link's folder) and should say so with `relative_to:` as well as in the notes.

**Gap: stale doc lines.**
- `R/flk_check_duplicates.R:52` says "A group of paths with one name and one checksum is reported as `same_bytes` only". A link and its target sharing a name now give no row.
- `R/flk_check_read.R:23-24` ("a link ... is two rows") is still true. A dangling link now reports as `unreadable` with detail "the symbolic link leads to no file", but neither the plan nor the tests cover `flk_check_read()` for that row.
- `research/boundary.md:153` "flick adds two columns": it is three until crate releases.

**Gap: robustness of the index step.**
- `fs::is_link()` uses `fail = TRUE`. An lstat failure other than not-found (EACCES on the parent folder, a race) stops the whole `flk_index_read()` call at `R/flk_index_read.R:183`, against "no file stops the rest".
- In the missing-path check (`:95`), the same failure would replace the `flick_error_path` refusal with an fs error.
- I did not verify that fs raises on EACCES, because that needs a file to be created. The fs docs say `fail` controls "fail or warn if a file cannot be accessed".
- `Sys.readlink()` returns NA on error, and `nzchar(NA)` is TRUE, so a link can end up with `symlink` NA (`:184-186`). The duplicates check would then count it as a copy.

**Gap: mixed rows can disagree about the same path.**
- Rows from two indexes can give one path both a `symlink` and an NA (the path was replaced by a link between reads). The check takes each row's flag on its own.
- Treating a path as a link if any of its rows says so (`where %in% where[link]`) costs one line and fails safe.

**Scope (noticed, outside this plan):**
- A link to a FIFO or device is listed as a file. `index_list()` takes `link & !link_dir` (`R/flk_index_read.R:145-146`), and `digest()` then blocks, despite the comment at `:125-126`. Now that `index_fill()` asks about links, `fs::file_info(follow = TRUE)$type` could refuse non-regular targets cheaply. This bug predates #11.
- Hard links are reported as same bytes, which is harmless for deletion. Worth one sentence if the caveat is rewritten.
- `flk_index_link()` and links placed at another site are already noted.

**Acceptance.**
- Add a test that a directory given alongside a link to it still gives same-bytes rows, with that behaviour documented. Without it the issue's "If we never do" risk is still open for that case and nothing notices.
- The "restore the bug" check and the end-to-end check in Validation are sound.
- Update Decision 1 to say `Sys.readlink()` (with `fs::link_path()` as the fallback on Windows) so the plan matches the code.

### Critical Files for Implementation
- /Users/airvine/Projects/repo/flick-4/R/flk_check_duplicates.R
- /Users/airvine/Projects/repo/flick-4/R/flk_index_read.R
- /Users/airvine/Projects/repo/crate-76/inst/extdata/schemas/nge/photo_files.yaml
- /Users/airvine/Projects/repo/crate-76/decisions/nge/20261118_photo_files_symlink.md
- /Users/airvine/Projects/repo/flick-4/research/boundary.md
