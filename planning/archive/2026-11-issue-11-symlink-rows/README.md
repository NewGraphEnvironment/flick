## Outcome

`flk_index_read()` now records, in a `symlink` column, where a symbolic link at the end of a path leads, as the link holds it (`Sys.readlink()`, not resolved), and `flk_check_duplicates()` no longer counts a link as a copy: links leave `same_bytes`, stay in `same_path` and `same_name`, a path is a link if any of its rows says so, and the `same_bytes` detail counts the links with those bytes, since deleting a path a link leads to leaves it dangling. Each path is resolved with `normalizePath()` before it is read, so a dangling, looping or unreachable link and a FIFO (given by path or through a link) are rows that say why rather than errors or a blocked read. The column is proposed for crate's `photo_files` (crate#76, crate PR #77); until crate releases it, it passes `crt_schema_conform()` as an extra column. What was learned: every review round found its defect where a claim or a check assumed one picture of the filesystem (one-hop links to regular files in searchable folders, one producer listing one tree). The crate text converged only once it stopped prescribing what a reader should do and said only what the column means and cannot prove. Only a link at the end of a path is marked; a file reached through a linked folder still reads as a copy, documented and pinned by a test. #15 proposes a resolved-path column for those cases (owner's call: later).

## Measurement

- `fs::file_info(follow = TRUE)` loops without end on a link to a link (fs 2.1.0, `r-lib/fs#440`, open): reproduced as rc 124 under `timeout`; `normalizePath()` plus an lstat of its result answers chains, loops, dangling and unreachable links and FIFOs (each measured).
- `fs::link_path()` tidies the target (a repeated `/` collapsed), so it is not "as the link holds it"; `Sys.readlink()` is, with `fs::link_path()` the fallback where it gives nothing (Windows).
- `fs::is_link()` raises EACCES on a path in a folder that cannot be searched, which stopped a whole read; replaced by `fs::file_info(fail = FALSE)`.
- `dir.exists()` is TRUE for sockets and block devices (measured in round 3); filed as #14. A non-ASCII path marked `unknown` aborts the radix sort, on main too; filed as #13.
- Review cost: one plan review, four crate rounds (ended by a 20-claim enumeration, `review-crate76-enumeration.md`), three flick rounds (ended by an enumeration of every disk-touching call, `review-round3.md`). Each new guard was shown red with its code reverted. Suite 417 pass, lint 0, `devtools::check()` 0 errors, 0 warnings.

## Owed

Nothing: crate PR #77 merged and crate 0.21.0 released `symlink` before this PR merged, so flick's `crate (>= 0.21.0)` floor was raised in the PR.

Closed by: PR (opened next, from branch `11-flk-index-read-say-which-rows-are-symbol`)
