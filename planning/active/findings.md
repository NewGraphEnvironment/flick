# Findings — flk_index_read(): say which rows are symbolic links to files (#11)

## Issue context

**If we do it:** a row from `flk_index_read()` says when its path is a symbolic link to a file, so `flk_check_duplicates()` and any caller can tell a link from a second copy. **If we never do:** a link and its target read as two paths with the same bytes, and a caller deleting "duplicates" can delete the real file and keep the link.

## Problem

`flk_index_read()` lists a symbolic link to a file as a file (`R/flk_index_read.R`, `index_list()`), and its row cannot be told from the row of the file it points to: same checksum, size and metadata. The checks read rows only, never the disk (#5, decided so their answer does not depend on where or when they run), so `flk_check_duplicates()` reports a link and its target as two paths with the same bytes. Its documentation says so and tells the caller to check before deleting.

During #5's review the check read the disk at check time to tell them apart, and each of three review rounds found a case where that read disagreed with the rows: a path checked from another working directory, a moved file, a path that now leads elsewhere. The disk is read once, by the index, so this is the place to record it.

## Proposed Solution

Record what the index sees when it lists the file. Options, for the plan gate:

- a column carrying the link's target (or a flag), which is a change to the rows: an extra column like `orientation` and `problem`, or a request to crate for `photo_files`;
- skip links to files when listing, as links to directories already are, and report them in a classed warning like `flick_unlisted`;
- note the link in `problem`, which `flk_check_read()` would then report as a metadata problem (probably wrong).

Then `flk_check_duplicates()` uses it, and its documentation drops the caveat.

Relates to #5, #4


## Exploration (2026-11-18)

- crate 0.19.0 installed; `photo_files.yaml` on crate main declares path..derived_from; `crt_schema_conform()` passes undeclared columns through, so flick can write `symlink` before crate registers it.
- `index_list()` lists a link that does not lead to a directory as a file (lstat type `symlink`); files given by path are never walked, so link detection belongs in `index_fill()`.
- "link" already names `photo_links` / `flk_index_link()`; the column is `symlink`.
- Only open crate issue on photo_files: crate#68 (rename `nge`).

## Measured while building (2026-11-18)

- `fs::link_path()` tidies the target (`.../T//Rtmp.../a` came back with one `/`), so it is not
  "as the link holds it"; `Sys.readlink()` returns the raw text and is used, `fs::link_path()`
  only where `Sys.readlink()` gives `""` (Windows).
- `flk_index_read()` refused a dangling link given by path ("Can't find"), since `file.exists()`
  follows the link; the missing-path check now also accepts `fs::is_link()`.
