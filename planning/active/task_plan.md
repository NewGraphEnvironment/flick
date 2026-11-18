# Task: flk_index_read(): say which rows are symbolic links to files (#11)

## Problem

`flk_index_read()` lists a symbolic link to a file as a file (`R/flk_index_read.R`, `index_list()`), and its row cannot be told from the row of the file it points to: same checksum, size and metadata. The checks read rows only, never the disk (#5, decided so their answer does not depend on where or when they run), so `flk_check_duplicates()` reports a link and its target as two paths with the same bytes. Its documentation says so and tells the caller to check before deleting.

During #5's review the check read the disk at check time to tell them apart, and each of three review rounds found a case where that read disagreed with the rows: a path checked from another working directory, a moved file, a path that now leads elsewhere. The disk is read once, by the index, so this is the place to record it.


## Decided at the gate (owner, 2026-11-18)

1. **Column `symlink`, character: the target the link names, as the link holds it**
   (`Sys.readlink()`, not resolved, so a relative target stays relative to the link's
   folder; `fs::link_path()` tidies the text, so it is only the fallback where
   `Sys.readlink()` gives nothing, as on Windows); `NA` when the path is not known to be a
   link (not one, or the producer did not look). crate review round 2 tried "a missing
   column means not looked"; round 3 showed binding rows from two producers loses that, so
   the meaning stays per row. Not `link`: that word already means
   `photo_links` / `flk_index_link()`.
2. **The column goes to crate's `photo_files`**, not only flick's extras (owner asked whether
   crate is more robust: yes). It is a fact about `path`, which is half of crate's key
   `(checksum, path)`, and crate's own description says "one file's bytes can sit at two paths,
   and both rows are kept": a link is exactly the case where two such rows are one file, so any
   reader of the table (a store's listing, a resolver deduplicating by checksum) needs it, not
   only flick. `orientation` and `problem` stay flick's because only flick's `derive` and its
   checks use them. The value is a stable fact, not something expected to change.
   **No blocking:** `crt_schema_conform()` passes an undeclared column through untouched, so
   flick writes `symlink` now; once crate releases it, conform types it, and flick's
   `crate (>= …)` floor moves to that release.
3. **In `flk_check_duplicates()` a link is not a copy:** it holds no bytes of its own, so it
   is left out of `same_bytes` (a link and its target alone give no row; `paths` lists only
   real files). Reviews showed a link may still lead to one of a real pair, so deleting that
   file leaves the link dangling: the `same_bytes` detail counts the links with those bytes
   ("…; 1 symbolic link has them too"). Refinement from
   exploration: links stay in `same_path` (a link written two ways is still one path written two
   ways, and is reported with one checksum) and in `same_name` (a name matcher still finds them).
   The doc caveat about links goes; the caveats about `..` and relative vs absolute stay.

## Phase 1: crate: `symlink` in `photo_files` (public repo: no private names)

- [x] File the crate issue (draft below): crate#76; search found only crate#68 open on `photo_files`
- [x] Branch in `~/Projects/repo/crate`: add optional `symlink` (string) to
      `inst/extdata/schemas/nge/photo_files.yaml` after `derived_from`, with notes and `'null'`
      (below), and a sentence in the table description
- [x] Test in `tests/testthat/test-crt_photo.R`: a frame with `symlink` conforms, typed
      character, `NA` kept; a frame without it still conforms
- [x] Decision note (`decisions/nge/20261118_photo_files_symlink.md`, crate's dated form) and NEWS line
- [x] `/code-check`, tests, lint; push and open the crate PR (its merge and release are the owner's): crate PR #77, four rounds ended by enumeration (`review-crate76-enumeration.md`); NEWS is written at its merge

Draft crate issue, *`photo_files`: say when `path` is a symbolic link*:
> **If we do it:** a reader of `photo_files` can tell one file at two paths (a link and its
> target) from two copies. **If we never do:** two rows with one checksum read as two copies,
> and a caller removing duplicates can remove the file and keep the link.
> ## Problem
> The key is `(checksum, path)`, and one file's bytes at two paths are two rows. A symbolic
> link to a file is such a second path, and its row is identical to its target's: same
> checksum, size and metadata. Nothing in the table separates it from a real copy, and only
> the producer, which reads the disk, can tell.
> ## Proposed Solution
> An optional `symlink` column (string): the target a link at `path` names, as the link holds
> it, not resolved; missing where `path` is not a link. A photo indexer being built on these
> tables records it when it lists the files.

Column notes: *Where the symbolic link at `path` leads, as the link holds it, not resolved, so
a relative target is relative to the link's folder. A link holds no bytes of its own: its
`checksum` and `size` are its target's, so a row with `symlink` and one without, sharing a
checksum, may be one file, never two copies.* Null: *`path` is not a symbolic link, or the
producer did not look.*

## Phase 2: index records `symlink` (R/flk_index_read.R, R/crate.R)

- [x] Tests first (`test-flk_index_read.R`, `skip_on_os("windows")` where a link is made):
      a link to a file in a listed folder has `symlink` equal to the target as written and the
      target's checksum; a link given directly by path too; a relative target stays relative;
      every other row `NA`; a dangling link is a row with `symlink`, no checksum and a
      `problem` saying the link leads to no file; zero rows keep `symlink` typed character;
      the two column-name expectations (lines 15, 38) gain `symlink` after `derived_from`
- [x] `flk_proto_files()`: `symlink = rep(NA_character_, n)` after `derived_from`
- [x] `index_fill()`: one `fs::file_info(x$path)$type` (lstat) for every row, then
      `fs::link_path()` for the links; this covers files given by path, which the walk in
      `index_list()` never sees. (Built with `Sys.readlink()`: `fs::link_path()` collapses a
      repeated `/`, so it is the fallback only where `Sys.readlink()` gives nothing, as on
      Windows. A dangling link given by path is now a row, not a "can't find" error.) Dangling link: problem "the symbolic link leads to no file"
      in place of "cannot read the file"
- [x] roxygen: `@return` gains `symlink`; the opening says a link to a file is read through
      to its target and recorded; `devtools::document()`

## Phase 3: duplicates check: a link is not a copy (R/flk_check_duplicates.R)

- [x] Tests first: rewrite the link test (`test-flk_check_duplicates.R:137`): link + target
      gives no `same_bytes` row; link + target + a real copy gives `same_bytes` with the two
      files and "2 paths have the same bytes"; a link sharing a name with a different file
      stays in `same_name`; rows with no `symlink` column judged as before; a blank `symlink`
      (CSV round trip) read as missing via `check_text()`
- [x] Code: `link <- !is.na(check_text(x$symlink))` where the column exists; the `same_bytes`
      groups count and list non-link rows only; `same_path`, `same_name` unchanged
- [x] roxygen: `@param x` names `symlink`; drop the "check it is not a link" caveat; keep the
      `..` and relative/absolute caveats; `devtools::document()`

## Phase 4: docs and research

- [x] `research/boundary.md`: `symlink` in the `photo_files` column table (crate's, pending its
      release), and the last paragraph of "Checks read rows, never the disk" says the index now
      records links (#11)
- [x] NEWS.md line under the development version

## Folded from the reviews (plan review, crate code-check rounds 1-2)

- Only a link at the end of a path is marked; a file reached through a linked folder still
  reads as a copy. Documented in flick and crate, and pinned by a test.
- A path is a link if any of its rows says so (`where %in% where[link]`), the fail-safe way
  round for rows from two readings.
- Link detection uses `fs::file_info(fail = FALSE)`: `fs::is_link()` raised on a path in a
  folder that cannot be searched (measured), stopping the whole read.
- `flk_check_read()` reports a dangling link as `unreadable` with the reason (test added).
- flick branch review round 1: link status is taken over all rows before rows with no
  checksum are dropped (a dangling link's row marks its path), a missing path marks no
  other; a link is followed (stat) before it is read, so a link to a FIFO no longer blocks
  (that hang was already on main) and a link into an unsearchable folder is "cannot be
  followed", not "broken"; NEWS no longer claims groups list only real files, and the
  roxygen keeps a caution before deleting.
- flick branch review round 2 (inside round 1's fix): `fs::file_info(follow = TRUE)` loops
  without end on a link to a link (fs 2.1.0, an open upstream fs issue; reproduced, rc 124
  under `timeout`). Replaced by `normalizePath()` (realpath) and an lstat of its result,
  applied to every row, so a FIFO given by path is not read either (a hang already on main).
  Chain, loop and FIFO-by-path tests added; the old call shown to hang the chain test.
- flick branch review round 3: mechanism named (one stat taken to answer both "what is this
  entry" and "what does it lead to", for one-hop links to regular files in searchable
  folders), and every disk-touching call enumerated against chains, loops, dangling and
  unreachable targets, FIFOs, devices, sockets, non-ASCII paths and Windows: the branch's own
  link handling safe in every cell. Two pre-existing defects outside the diff filed: #13
  (non-ASCII path not marked UTF-8 aborts the radix sort) and #14 (`dir.exists()` takes a
  socket or block device for a directory); the roxygen claim narrowed to what holds.
- crate: `relative_to` on `symlink`; the note's `decisions:` entry; a misattributed quote;
  "never two copies" narrowed to "never itself a copy".

## Open decisions

- Whether to also record a resolved path (or device and inode) at index time, which would
  join links, linked folders, `..` and relative/absolute spellings of one file, where
  `symlink` covers only a link at the end of a path. Raised by the plan review; asked of the
  owner in the PR report. `symlink` stands either way.

## Owed at the end (reported, done after merge)

- [ ] When crate releases `symlink`: bump flick's `crate (>= …)` floor to that version (done
      in this PR if crate's release lands first)

## Not in scope (noticed)

- `flk_index_link()` places a link in another site's folder at that site too (same checksum).
  Unchanged here; a follow-up issue if wanted.

## Validation

- [x] Tests pass
- [x] `/code-check` clean (each commit, or once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

Verification: `devtools::test()` (flick and crate), `lintr::lint_package()`,
`devtools::document()`, `pkgdown::check_pkgdown()`, `devtools::check()`. Restore the bug:
with the `same_bytes` exclusion reverted, the link + target test goes red. End to end: index a
temp folder holding a photo, a link to it and a real copy; the rows show `symlink` on the link
only, and `flk_check_duplicates()` lists the photo and the copy, not the link.

