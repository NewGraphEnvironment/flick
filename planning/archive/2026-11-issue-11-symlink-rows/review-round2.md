# Code check, branch review round 2 (#11)

Reviewed `git diff origin/main...HEAD` at 68d56cb, with round 1's fixes in `git show HEAD`.
Probes ran in a detached worktree of HEAD (and one of HEAD~1), since removed; flick-4 was not
edited except for this file.

## Checklist read

- `code-check.md`, `## Mechanisms`: the prose of all fourteen H3s, read in full for "A fixture
  that cannot reach the failure mode", "A proxy is not the property", "A fix lands in one of
  two callers that share a harness", and "Zero-length, empty, and unset are three different
  things" (with its table).
- `code-check-r.md`, read by heading: "`paste()` with a zero-length argument returns length ONE,
  not zero", "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames, row names included",
  "`match()` treats NA as a matchable VALUE, so two unknowns join to each other",
  "`normalizePath()` renames through a symlink and returns a missing path as it was", "Base
  `file.info()` has no inode column, so `file.info(x)$ino` is NULL and any comparison of it
  passes", "`ifelse()` with an all-NA test returns a logical vector, whatever `yes` and `no`
  are".
- `code-check-shell.md` and `code-check-spatial.md`: no heading names a tool or pattern this
  diff uses (no shell, no spatial code).
- `code-check-python.md`: read in full (index-sized); nothing applies.

Test suite at HEAD: `[ FAIL 0 | WARN 0 | SKIP 1 | PASS 409 ]`.

## Findings

### 1. BLOCKER: `flk_index_read()` hangs forever on a link to a link, and on a link loop

`R/flk_index_read.R`, the `followed` assignment in `index_fill()` (round 1's fix for findings 3
and 5):

```r
followed[link] <- as.character(
  suppressWarnings(fs::file_info(x$path[link], follow = TRUE, fail = FALSE)$type)
)
```

`fs::file_info(follow = TRUE)` does not call `stat()`. In fs 2.1.0 (installed) it lstats, then
follows links in an R loop that never advances `path`:

```r
while (follow && any(is_symlink)) {
  lpath <- link_path(path[is_symlink])
  lpath <- ifelse(is_absolute_path(lpath), lpath, path(path_dir(path[is_symlink]), lpath))
  res[is_symlink, ] <- file_info(lpath, fail = fail, follow = FALSE)
  is_symlink <- !is.na(res$type) & res$type == "symlink"
}
```

When the first hop is itself a link, every iteration re-reads the same first hop, still a
`symlink`, so the loop never ends. This is the upstream open issue `r-lib/fs#440` ("fs::file_info
hangs for symlinks of symlinks", filed 2024-01).

Measured (each case its own temp folder, `timeout 30 Rscript`):

| case | HEAD 68d56cb | HEAD~1 (before round 1's fix) |
|---|---|---|
| `c.jpg -> l2 -> real.jpg` (link to a link to a file) | hangs (rc 124) | reads: `c.jpg` symlink `l2`, size 1357 |
| `a.jpg -> b.jpg -> a.jpg` (link loop) | hangs (rc 124) | not measured |
| `c.jpg -> l1 -> pipe` (chain to a FIFO) | hangs (rc 124) | (would block in `digest()`) |
| `dl.jpg -> sub/` (link to a directory, in a listing) | fine: reported as `flick_unlisted` | — |

Isolated to the one call: `fs::file_info(<link to link>, follow = TRUE, fail = FALSE)` hangs
by itself; `fs::dir_info()`, `fs::file_info()` without `follow`, `Sys.readlink()` and
`fs::link_path()` all return.

So a regression inside the fix: a chain of links is common (a "latest" link to a versioned
link, a package manager's links), and a whole folder's read now never returns, with no
interrupt possible from the caller's side, where HEAD~1 read it. The documented claim in NEWS,
"a link that cannot be followed to a file is a row that says why, where a link to a FIFO used
to block the read", is contradicted for any chain, and the roxygen's "A link that cannot be
followed to a file (its target gone, unreachable, or not a regular file) is a row with no
checksum" is contradicted for a loop.

Checked with a stand-in for the call (in the worktree only): resolving the link with
`normalizePath(p, mustWork = FALSE)` (realpath, which follows chains and fails on a loop), then
`NA` where `file.exists()` of the result is FALSE, else `fs::file_info(resolved)$type`. With it
the chain to a file reads (checksum and size of `real.jpg`), the chain to a FIFO gives "the
symbolic link leads to a FIFO, not a file", and the loop gives "cannot be followed" for both
links; the rest of the folder reads. That is one remedy, not the only one (a bounded
`Sys.readlink()` walk is another). The tests should add a link-to-a-link fixture and a loop,
since every link fixture on the branch is one hop.

Per CLAUDE.md "Surface upstream defects and gaps; do not work around them": `r-lib/fs#440` is
already open upstream, so the remedy here is to stop relying on `follow = TRUE` and say why in
the comment, citing the upstream issue (backticked, no link, per the pings rule).

Rule: `code-check.md`, "A fixture that cannot reach the failure mode" (every link fixture is
one hop, the axis the defect depends on); "A proxy is not the property" (`follow = TRUE` named
the property "what stat says" and implements a different mechanism).

### 2. Pre-existing, outside the diff: a FIFO given by path still blocks the read

`flk_index_read(<path to a FIFO>)` (not a link) hangs in `digest()`: `index_list()` skips a
FIFO only when walking a folder, and a file given by path is read "whatever its extension".
Measured at HEAD with the patched follow (rc 124). This was so on `main` too (the non-link path
through `index_fill()` is unchanged), so it is not a regression; it is the sibling of round 1's
finding 5, which this branch fixed for links only, and the new NEWS line reads as though
blocking on a FIFO is gone. Worth either the same `type == "file"` gate for every row (lstat
type is already read by `index_is_link()`), or a follow-up issue.

Rule: `code-check.md`, "A fix lands in one of two callers that share a harness".

## Checked and clean

- `followed` indexing: `fs::file_info(character(0), follow = TRUE, fail = FALSE)$type` is a
  zero-length factor, so `link` all FALSE assigns nothing; a one-row input with a link assigns
  one value. Fine.
- `flk_check_duplicates()`: link status over all rows before `keep`, NA paths guarded
  (`all_where[link & !is.na(all_where)]`; an NA on the left of `%in%` against a set with no NA is
  FALSE). Zero `same_bytes` groups: `sprintf`/`ifelse`/`paste0` over zero-length vectors give
  `character(0)`, and `check_rows()` returns the typed prototype; no phantom row. `linked == 0L`
  is never NA, so `ifelse` keeps character.
- `flk_check_read()`: a link row with no checksum is `unreadable` with flick_index_read's text as
  `detail`, as the new test pins.
- `flk_index_link()`: a link row has its target's checksum and is linked like any readable photo;
  a link that cannot be followed has no checksum and is reported in `flick_unlinkable`. Unchanged
  behaviour, consistent with its documentation.
- ExifTool rows: only rows that passed the `followed == "file"` gate reach `backend`; ExifTool
  reads the link path through to its target.
- Order of problems: a link that cannot be followed records only its own problem and `next`s;
  the time and offset problems for it are NA.
- A link to a directory given by path is walked as a directory (`dir.exists()` follows), so its
  files carry no `symlink`, as documented and pinned.
