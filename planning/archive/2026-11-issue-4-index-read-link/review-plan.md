# Plan review — #4 (Plan agent, 2026-11-16, background; findings as returned)

Blocker
1. A fixture name with a space fails R CMD check's portable-name check: ship `.`/`(` only, make the spaced copy at test time. (Fixture script already uses `site_1(2).v2.JPG`.)
2. A text file literally named `.jpg` is hidden and skipped by `dir_ls`. (Fixture is `not_an_image.jpg`.)
3. `identical(conform(out), out)` cannot fail when the function already returns conform output: assert types directly. **Confirmed by probe.**

Gap
4. `fs_path` and `fs_bytes` classes survive conform: `as.character()` paths, `as.double(file.size())`. **Confirmed by probe** (also: conform adds no missing optional column, so flick builds every column).
5. NA POSIXct tzone: build columns from one typed 0-row prototype, `.POSIXct(numeric(), tz = "UTC")`.
6. JPEG reader: walk segments by length (a byte search finds the IFD1 thumbnail's SOF); APP0/APP2 before APP1; pick the APP1 with `Exif\0\0` not XMP; SOF C0-CF except C4/C8/CC; fill bytes; RSTn/TEM have no length; skip IFD1; bounds-check every offset (malformed means a `problem`, not an error); zero denominator gives NA; GPS ref absent; blank/zero dates and offsets give NA; trim NUL/space from Make/Model and do not repeat make in `camera`; state whether DateTimeOriginal falls back.
7. One unreadable file must not stop the rest: per-file tryCatch; withr in Suggests for the chmod test.
8. Accept a file as `path`, not only a directory; decide symlinks.
9. `flk_index_link()`: NA_character_/NA_integer_ form keys; `chk_string(project)`; the condition carries paths as a field; table join on path as a string; one checksum at two sites; regex over a relative and an absolute path.
10. exiftoolr `-n` GPS is unsigned: use Composite GPS or apply refs.

Acceptance
11. Test relative paths (`../x/a.jpg`, `./photos/`) come back byte-for-byte, not only a tempdir absolute path.
12. No offset: also `time_offset` NA; `-07:00` gives `time == local + 7h`.
13. Tests for `flick_unplaced`: class, paths, no link row.

Assumption
14. PNG IHDR width/height in base R (~10 lines) keeps PNG sizes without ExifTool.
15. HEIC `mif1` is shared with AVIF: check compatible brands.
16. width/height are the stored frame, before orientation: document.

Ordering
17. DESCRIPTION Imports/Remotes at the start of Phase 2.

Scope
18. dependencies.md says flick takes dplyr; the plan imports none: say it is deferred.
