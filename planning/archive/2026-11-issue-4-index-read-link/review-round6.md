## Checklist read

- code-check.md: every H3 under `## Mechanisms` (prose), plus "Restore the bug and prove the guard fires".
- code-check-r.md: "`fs::dir_ls(glob = )` matches the FULL path…", "`tryCatch(warning = )` DISCARDS the value…",
  "`tryCatch()` nests its handlers…", "`match()` treats NA as a matchable VALUE…", "`normalizePath()` renames
  through a symlink…", "`fs::file_move()` onto an existing directory…", "Base `file.info()` has no inode column…",
  "`system2(stdout = TRUE)` warns on a non-zero exit…", "`nzchar(NA)` is TRUE…", "`ifelse()` with an all-NA test…",
  "`paste()` with a zero-length argument…", "`sort()` and `order()` collate by `LC_COLLATE`…",
  "`identical()` on two reader results…", "`readBin(size = 4)` returns NA for exactly 2^31…",
  "Under `R CMD check`, tests run from a temp dir…", "A `pkg::` call in a test passes `devtools::test()`…".
- code-check-shell.md: "A verification command can be shadowed by a shell function or alias", "`pwd` keeps typed case".
- code-check-spatial.md: none apply (no spatial tooling in the diff).
- code-check-python.md: read in full; nothing applies (no Python in the diff).

## Findings

- **[severity: bug]** R/flk_index_read.R:134 — `fs::is_link(full)` raises, uncaught, for the entries of a
  directory that can be listed but not searched (mode `r--`, e.g. after the common `chmod -R 644 photos`
  mistake, or an ACL that grants "list" without "traverse"), and the whole `flk_index_read()` call aborts.
  dd194dd moved the "can this directory be opened" question into the listing (`fs::dir_ls()` inside the
  `tryCatch`), but listing needs only read permission; `is_link()` then `lstat`s each entry, which needs
  search permission, and sits outside the `tryCatch`. Before dd194dd, `file.access(d, 1L)` refused the same
  directory and reported it in `flick_unlisted`.
  Probe (ExifTool 13.55, fs 2.1.0, macOS): `d/top` holding `IMG_0001.JPG` and a subdirectory `inner`,
  `Sys.chmod(top, "0644")`, plus `d/IMG_0002.JPG`:
  - HEAD (321d87c): `flk_index_read(d)` errors
    `[EACCES] Failed to stat '.../top/IMG_0001.JPG': permission denied`, call stack
    `walk(p) -> walk(s) -> link <- sub & fs::is_link(full) -> file_info(path)`; `IMG_0002.JPG` is never read.
  - dd194dd^: returns `IMG_0002.JPG` and warns `1 directory could not be opened` with `paths = .../top`.
  Same mechanism one axis over: the guard asks "can it be listed?" and the code after it assumes "can each
  entry be stat'ed?". Even with `is_link()` caught, `dir.exists(full)` (line 131) is `FALSE` for every entry
  of such a directory, so `inner` would be classed as a file and its contents silently not walked. Fix shape:
  classify the entries inside the same `tryCatch` with a call that stats them (e.g. `fs::dir_info(d)`, or
  `fs::is_link()`/`fs::is_dir()` on `full`), so a directory whose entries cannot be stat'ed is `closed`; the
  existing closed-directory test uses mode 000, which cannot reach this case, so add an `0644` one.
  - **Rule:** code-check.md, "A proxy is not the property" (listing succeeds is taken for "can be walked");
    also "A fixture that cannot reach the failure mode" (the 000 fixture).

## Enumeration check

Missing from "Enumeration, final", **Listing**:

- How each listed entry is classed: `dir.exists(full)` (follows links, `FALSE` when the entry cannot be
  stat'ed) and `fs::is_link(full)` (`lstat`, **raises** when the entry cannot be stat'ed). The enumeration
  says "a directory is closed when `fs::dir_ls()` errors", but `dir_ls()` succeeding does not mean its entries
  can be stat'ed; the verdict for a readable, non-searchable directory is "aborts the call", not "closed".
  This is the finding above.

The rest checks out against the code and probes:

- `SourceFile` echoes the argument byte for byte (a `T//` double slash came back as sent), and names with a
  trailing space, NFC and NFD `é`, a tab, a backslash, `%20` and `"` all matched their rows.
- With `-a -G1`, duplicate same-group tags (two `QuickTime:ImageSpatialExtent` in a HEIC) collapse to one
  JSON key; width/height come from `File:` (3000x2250 on a tiled HEIC, not the 512x512 tile).
- An audio-first MOV gives `Track2:ImageWidth`, reached by the "then any" fallback.
- `flk_index_link()` on a zero-row `flk_index_read()` result returns a typed zero-row tibble, by pattern and
  by table.
- Broken links, a self-referencing link and a dangling directory link inside a listed directory become rows
  with "cannot read the file" (or are dropped by `ext`), not errors.

Considered, not raised (unprobed, outside the default `ext`): a TIFF-based camera raw (NEF, DNG) sniffs as
`image/tiff`, and its `IFD0:ImageWidth` is the embedded thumbnail's (e.g. 160x120), which `File:`/`IFD0:`
order would pick. Reachable only with `ext = NULL` or a raw extension given, and the media type is already
wrong for those files, so it is a scope question rather than a defect in this branch.
