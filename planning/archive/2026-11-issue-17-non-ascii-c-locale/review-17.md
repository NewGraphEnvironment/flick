# Plan review for #17 (with #14, #15)

Plan subagent, spawned 2026-11-20T01:55Z after the baseline; read the plan, the three issues,
research/encoding.md and the code at 26e90b3 plus the in-progress Phase 2 edits. Its findings,
each with the verdict this session reached (probe or code read) and where it was folded.

| # | Finding | Verdict | Folded into |
|---|---|---|---|
| B1 | Joining on a realpath folds a link onto its target: the target is marked a link (`flk_check_duplicates.R:92-93`), `same_path` appears for link+target, `linked` undercounts | Right (the `where`-based link marking reads it so) | Phase 5: a row with `symlink` keeps `path_tidy()`; crate#78 comment |
| B2 | Per-row fallback splits paths `path_tidy()` joins today (old rows without the column bound with new ones): a false `same_bytes` | Right | Phase 5: one place if either key matches (components over both keys); test |
| G1 | A path marked UTF-8 given in a C locale is refused (`file.exists()`) and `join()` aborts | Right; `path_native()` fixes it, untested | Phase 2 follow-up test |
| G2 | Linux invalid UTF-8: `fs::path_ext()` gives `""`, the default `ext` filter drops the file silently | Right; already replaced by `path_ext_bytes()` (useBytes) | Phase 2 follow-up: Linux test |
| G3 | Linux invalid UTF-8 in checks: `trimws()` aborts in `check_text()`, `strsplit()` in `path_tidy()` gives NA | Right | Phase 3 |
| G4 | A byte key must translate `latin1` first; fold case before marking `bytes` | Right | Phase 3: `text_native()` converts latin1; test |
| G5 | `flk_index_link()`: a UTF-8 pattern on an `unknown` path, table `match()`/`duplicated()`, `{.path {dup}}` | Right | Phase 3, in scope |
| G6 | ExifTool: SourceFile match is mark-sensitive (fixed by the key); `exif_call()` as an alternative to links; invalid UTF-8 in ExifTool's JSON unmeasured | (a) fixed; (b) declined: links are measured and keep exiftoolr's argument handling; (c) avoided: a path not valid UTF-8 is aliased too | Phase 2 follow-up |
| G7 | `normalizePath()` returns its input on failure; fill the resolved path only where the followed type is a real file; `winslash` | Right; and macOS realpath of a hard link can name a path that does not exist (findings) | Phase 5; crate#78 comment |
| G8 | `anyNA(type)` closes a whole folder for one entry that vanished | Right | Phase 2 follow-up: closed only when no entry can be typed |
| G9 | `withr::local_locale()` does not reach child processes (ExifTool) | Right | `local_c_locale()` also sets `LC_ALL` |
| A1 | Linux `tolower()` in C may not fold é | Unmeasured | Phase 3: CI decides; fallback ASCII-only fold, documented |
| A2 | Linux paths coded unmeasured | Right | Push the branch after Phase 3 so CI (Linux) measures |
| A3 | Windows untested | Right | PR body says so |
| O1 | Comment on crate#78 now | Done | crate#78 |
| O2 | Build the resolved-type helper in Phase 2 | Taken | Phase 4 is a swap |
| O3 | `bytes_key()` landed in Phase 2 | Superseded: replaced by `text_native()` in Phase 3 | — |
| O4 | `Remotes:` installs crate main, so CI never tests the floor | Right | Phase 5: check against released crate |
| S1 | Do not block #17's fix on crate's release | Taken | Phase 5 splits to its own PR if crate has not released |
| AC1 | Socket test: macOS 104-byte path limit, `ext`, listed socket gives no row, link chains, device wording | Taken | Phase 4 |
| AC2-3 | ExifTool C-locale tests run only locally; run the suite under `LC_ALL=C` | Taken (already run once) | Validation, PR body |
| AC4 | Phase 5 tests: link test unchanged, column-name tests, old+new rows | Taken | Phase 5 |
