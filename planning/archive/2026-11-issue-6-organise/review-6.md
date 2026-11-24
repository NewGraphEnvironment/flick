# Plan review for #6, round 1 (Plan agent, 2026-11-24)

Spawned 20:32Z, in the background beside Phase 1. Findings with their verdicts after probing.

Blockers raised: 3
Owner forks: 0

## Blockers

1. **A directory or symbolic link at the target.** `file.copy(f, dir)` copies into `dir` and
   returns TRUE (probed). Overwriting through a link writes outside `to`. **Fold:** the target's
   own type (lstat, `path_fs()`) decides. Anything but absent or a regular file is `exists`, and
   is never overwritten. Each file is copied to a temporary name in the target folder, its
   checksum is checked, and then it is renamed onto the target, so a failed copy leaves no file.
   Tests for a directory and a link at the target.
2. **Case and Unicode-normalisation clashes** on case-insensitive file systems. **Fold:** the
   clash key for `name_clash` and `same_bytes` is the target folded with `fold_case()`. Base R
   has no Unicode normaliser and flick takes none, so the disk decides the rest. Before each
   write, a target that exists and is a file this run wrote (by inode, `fs::file_info()$inode`)
   is a `name_clash`, whatever rule the file system uses to call two names one file. Test with
   two sites differing only in case.
3. **The default `name` does not suit visit links** (`view` is NA), and fpr *added* the view to
   the file's own name. **Fold:** a computed `stem` (the source's name without its extension)
   can be named as a column. The default becomes `name = c("stem", "view")` under
   `folder = "site"`, which is fpr's layout. A missing part stays `no_name` (strict: dropping it
   would hide a missing view). The visit example passes `name = c("site", "stem")`. A `stem`
   column already in `x` or `links` is refused.

## Gaps

4. **Time parsing.** It already used an explicit format and checked `OlsonNames()`. The gap is
   handled. **Fold:** a clock time that occurs twice is linked when both readings give the same
   one site, and reported otherwise.
5. **A POSIXct with an empty zone is the machine's zone** (`as.POSIXct("...")` has `tzone ""`,
   probed). **Fold:** refuse an empty or missing `tzone` on `visits$start`/`end` and on
   `x$time`, refuse `Date`, convert `POSIXlt`.
6. Unreadable rows warn `flick_unlinkable`: already done.
7. **`ext_case = "upper"`** needs an ASCII-only upper-case by bytes. **Fold** into Phase 2.
8. **Leftover folders.** **Fold:** folders are made just before a copy, and an empty folder this
   run made is removed when its copy fails. Removing its own temporary files and empty folders
   is the only removal rename does.
9. **Column clash in the join.** **Fold:** refuse a column that is in both `x` and `links`,
   other than `checksum`.

## Acceptance

10. **The mtime test cannot see a re-copy** when copy dates are kept. **Fold:** set the targets'
    mtime to a fixed value after the first run, and check it survives the second.
11. **`failed` from a changed source.** **Fold:** a test where the source changes after indexing
    is `failed` (checksum differs), and no file is left at the target.
12. **No two fixtures share bytes** (probed with shasum). The `same_bytes` test makes a copy.
13. **"Seven columns as five" has no slots by design.** The PR says so, rather than claiming a
    test that goes from red to green.

## Assumptions

14. **Status order:** `unreadable` → `no_name` → `bad_name` → `name_clash` → `same_bytes` → the
    disk (`present` / `exists` / `copied` / `overwritten` / `failed`). Folded.
15. **`bad_name`** also refuses leading or trailing spaces, control characters and
    `:*?"<>|`, so a name is portable. Folded.
16. **Videos:** `flk_index_read()` gives no time for most videos, so they come out untimed.
    **Fold:** said in the roxygen. The row test stays, for rows from other readers.

## Phase 3 additions folded

CLAUDE.md "How to apply": add "organise copies, never moves or deletes". `research/boundary.md`:
`flk_organise_visit()` reads rows only, and `flk_organise_rename()` reads the disk and checks
each copy against the row's checksum. The tagline is unchanged.

## Files the plan names

R/flk_organise_visit.R
R/flk_organise_rename.R
R/organise.R
R/encoding.R
tests/testthat/test-flk_organise_visit.R
tests/testthat/test-flk_organise_rename.R
research/boundary.md
README.md
CLAUDE.md
