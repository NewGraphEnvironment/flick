# Code check, branch review round 3 (#11)

Reviewed `git diff origin/main...HEAD` at aa1a911. All probes ran in detached worktrees of HEAD
and of `origin/main` under the scratchpad, against a fixture folder holding every case below,
each R run under `timeout 60` (none hit it). Both worktrees and the fixture are removed. Nothing
in flick-4 was edited except this file. The suite in the HEAD worktree read
`failed 0 error 0 skipped 1 passed 414`.

## Checklist read

- `code-check.md`, `## Mechanisms`: the prose of all fourteen H3s, table rows skipped.
- `code-check-r.md`, by heading: "`normalizePath()` renames through a symlink and returns a
  missing path as it was"; "Base `file.info()` has no inode column…"; "`fs::file_move()` onto an
  existing directory nests the source inside it" (its symlink paragraph); "`tempfile()` lives in
  the session tempdir…"; "`sort()` and `order()` collate by `LC_COLLATE`…" (index line).
- `code-check-shell.md`, `code-check-spatial.md`: no heading names a tool or pattern in this
  diff. `code-check-python.md`: read in full; nothing applies.

## The mechanism

Rounds 1 and 2 share one assumption: **a path leads to one regular file, one hop away, in a
folder that can be searched, and one `stat` answers both "what is this entry" and "what does
it lead to"**. Each fix found one more axis: lstat or stat (R1: when link status is read);
reachability (R1: "leads to no file" for an unreachable target); target type (R1: FIFO); how
many hops (R2: `follow = TRUE` loops); how the path arrived (R2: a FIFO given by path). The
axes are therefore: route in (listed, given by path, under a folder given as a link) × what
the path is (file, link chain, loop, dangling, unreachable target, FIFO, socket, device,
directory) × encoding of the path text × platform. The table below walks every disk-touching
call against them.

The same assumption survives in one place, outside the diff's lines but inside the claim the
diff adds: `dir.exists()` is used as "is a directory", and it is not (finding 1).

## Findings

**[Low]** `R/flk_index_read.R:124` and `:147` (pre-existing lines; the new roxygen at `:18-23`
now states the contradicted claim). R's `dir.exists()` and `file.info()$isdir` test the
`S_IFDIR` bit with a mask, and `S_IFSOCK` (0140000) and `S_IFBLK` (0060000) both carry it.
Measured: `dir.exists()` is TRUE for a Unix socket, a link to one, and `/dev/disk0`;
`file.info()$isdir` is TRUE for all three. So:
- a link to a socket or a block device in a listed folder is warned as "a link to another
  directory, not followed" (measured: `lsock.jpg` in the `flick_unlisted` paths), not a row;
- a socket given by path is warned as "1 directory could not be opened", with no row.

The new paragraph says "A link that cannot be followed to a file (its target gone,
unreachable, or not a regular file) is a row with no checksum, and its `problem` says why",
and the `index_list()` comment says "a FIFO, socket or device is not a photo and is not read".
Both hold for a FIFO and a character device (measured: rows, "leads to a FIFO" /
"character_device"), not for a socket or block device. Nothing hangs; the cost is a false
statement in a warning and a link with no row. Remedy: decide "is a directory" from the type
`index_fill()` already computes (realpath, then lstat of the result), not from `dir.exists()`.
Do not swap in `fs::is_dir()`: it reads `file_info(follow = TRUE)`, the call R2 found looping on
a link to a link. Or narrow the roxygen to FIFOs and character devices.
**Rule:** `code-check.md`, "A proxy is not the property" (`dir.exists()` stands in for "is a
directory").

**[Medium, pre-existing, outside the diff]** `R/flk_index_read.R:174` (and `R/check.R:34`,
`:42`, so every `flk_check_*()`). `sort(method = "radix")` raises "Character encoding must be
UTF-8, Latin-1 or bytes" on a non-ASCII string whose encoding is `unknown`, in a UTF-8 locale
too. `list.files()`, `dir()`, `commandArgs()` and `read.csv()` all return such strings.
Measured on HEAD and on `origin/main` (en_US.UTF-8): `flk_index_read(list.files(d, full.names
= TRUE))` with `é.jpg` in `d` aborts with that unclassed error, and so does
`flk_check_duplicates(data.frame(path = <unknown-encoded "a/é.jpg">, checksum = ...))`. That
is the CSV round trip `check_text()` is written for. flick's own listing is unaffected: fs
returns UTF-8-marked paths (measured). Remedy: `enc2utf8()` the paths at each entry
(`flk_index_read()`'s `path`, and `as.character(x$path)` in the checks). This is not this
branch's regression. Fix it here or file it.
**Rule:** `code-check.md`, "A fixture that cannot reach the failure mode" (every path fixture
is ASCII or produced by fs, so the encoding axis is unreachable).

No finding against the branch's own link handling: every cell the diff owns is safe or
documented (table).

## Enumeration

Measured on macOS (R 4.5.2, fs 2.1.0, digest 0.6.39, exiftoolr 0.2.10) unless marked *read*.
"→ row: X" is the row `flk_index_read()` returns. Cases: **chain** `chain.jpg → l1.jpg →
real.jpg`; **loop** `loopa ↔ loopb` and `self → self`; **dangling** one hop and two
(`chain_dangling → l_gone → gone2`); **unsearchable target** link into a `000` and into an
`r--` folder; **--x** link into a search-only folder; **FIFO** direct and through one or two
links; **sock/blk** Unix socket and `/dev/disk0`, direct and through a link; **chr**
`/dev/zero`, direct and through a link; **dir-link given** `ldir.jpg → sub/` given by path;
**non-ASCII** `é.jpg`, `lé.jpg → é.jpg`; **`~`** paths under a substituted HOME.

| call (line) | chain | loop | dangling | unsearchable target | FIFO | sock / blk | chr dev | dir-link given | non-ASCII | `~` | Windows (*read*) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `file.exists()` guard (:97) | TRUE: safe | FALSE, but `index_is_link` keeps it: safe | same: safe | same: safe; link itself in a `000` folder → abort "Can't find" (documented, tested) | TRUE, no open: safe | TRUE: safe | TRUE: safe | TRUE: safe | safe (UTF-8 marked) | expanded: safe | stat: safe |
| `index_is_link()` = `fs::file_info()` lstat (:181, :193) | symlink: safe | symlink: safe | symlink: safe | symlink (NA for a path inside a `000` folder): safe | FIFO: safe | socket / block_device: safe | character_device: safe | symlink, but the path goes to the walk: safe | safe | fs expands: safe | libuv lstat gives S_IFLNK for symlinks and junctions: safe |
| `dir.exists(path)` (:124) | → file: safe | FALSE → file: safe | FALSE → file: safe | FALSE → file: safe | FALSE: safe | **TRUE → walked, warned "directory could not be opened", no row: wrong row (finding 1)** | FALSE: safe | TRUE → walked, files with no `symlink` (documented): safe | safe | safe | safe |
| `fs::dir_info()` (:139) | lstat, not followed: safe | safe | safe | `000`/`r--` folder → "could not be opened" warning: safe | typed FIFO, not opened; dropped with no row (by design, comment): safe | dropped: safe | dropped: safe | lists the target: safe | returns UTF-8: safe | expanded, paths rebuilt from `d`: safe | safe |
| `dir.exists(full)` on listed links (:147) | link chain to a dir → reported: safe | FALSE → read as a file → row: "cannot be followed": safe | → row "cannot be followed": safe | → row "cannot be followed": safe | → row "leads to a FIFO": safe | **link → warned as "link to another directory": wrong row (finding 1)** | → row "leads to a character_device": safe | n/a | safe | safe | safe |
| `Sys.readlink()` (:194) | first hop `l1.jpg` (documented "as the link holds it"): safe | `loopb.jpg` / `self.jpg`: safe | `gone.jpg`: safe | `closed/t.jpg`: safe | `pipe`: safe | `sock`: safe | `/dev/zero`: safe | n/a | returns `unknown`-encoded text, valid in a UTF-8 locale: safe | expanded: safe | returns `""` → falls to `fs::link_path()`: safe |
| `fs::link_path()` fallback (:197) | (not reached on Unix) | — | — | — | — | — | — | — | UTF-8: safe | safe | libuv readlink, symlink and junction targets; error → NA: safe |
| `normalizePath(mustWork = FALSE)` (:207) | resolves to `real.jpg`: safe | returned unchanged (`loopa.jpg`): safe | unchanged, one and two hops: safe | unchanged for `000` and `r--`; resolves through a `--x` folder (macOS realpath needs search only): safe | resolves to `/pipe` without opening it: safe | resolves, no open: safe | resolves: safe | n/a | safe | expanded: safe | resolves links since R 4.0.0 (R NEWS, Windows); DESCRIPTION needs R >= 4.1; returns `\`, which fs reads: safe |
| `fs::file_info(real)` lstat (:208) | file → read, target's bytes: safe | symlink → "cannot be followed": safe | symlink → same: safe | symlink → same; `--x` → file → read: safe | FIFO → "it is a FIFO" / "leads to a FIFO": safe | socket / block_device (reached only through a path that escaped `dir.exists`; none does): safe | character_device → "not a file", where `digest()` would read `/dev/zero` for ever: safe | n/a | safe | safe | safe |
| `file.size()`, `digest()`, `readBin()` ×2 (:228-249) | reached only for a regular file: safe | not reached | not reached | not reached; `--x` read: safe | not reached | not reached | not reached | n/a | safe | checksums read under `~`: safe | safe. Residual: a file swapped for a FIFO between :208 and :230 would block (a race, not a case) |
| ExifTool (`exiftool_meta()`, :264) | PNG through a two-hop chain read, `problem` NA: safe | not reached | not reached | not reached | not reached | not reached | not reached | n/a | `-charset filename=utf8`: safe | `path.expand()` in `exiftool_arg()`: safe | utf8 charset set for Windows: safe |
| `sort(method = "radix")` (:174) | safe | safe | safe | safe | safe | safe | safe | safe | **`unknown`-encoded non-ASCII path given → unclassed error (finding 2, pre-existing)** | safe | safe |

Two entries not in the grid: a listed entry that vanishes between `readdir` and its lstat makes
`fs::dir_info()` fail as a whole, so the folder is reported "could not be opened" (race,
pre-existing). And with `recurse = FALSE` a link to a directory is neither a row nor reported,
the same as a real subdirectory.

## Claims the branch adds, checked against the code

- roxygen `flk_index_read()` "read through… `symlink` says where it leads": measured (chain,
  relative, absolute, given by path). "A link that cannot be followed to a file… is a row with no
  checksum": holds for gone, loop, unreachable, FIFO and character device. **Not for a socket or
  block device** (finding 1). "Only the file itself is asked": measured (`ldir.jpg/x.jpg` has no
  `symlink`).
- `symlink` in `@return`, "as the link holds it, not resolved": `Sys.readlink()` text (measured;
  `fs::link_path()` would collapse `sub//x.jpg` to `sub/x.jpg`, as the comment says).
- Code comments: `fs::is_link()` raises in an unsearchable folder (measured, EACCES);
  `normalizePath()` returns the path unchanged for a gone target, an unreachable one and a loop
  (measured).
- NEWS: "A FIFO, given by path or reached through a link, is a row that says so": measured
  both. "no longer counts a link as a copy… says how many links share a group's bytes":
  measured by the tests' rows and the code.
- `flk_check_duplicates()` roxygen: "a link and its target alone give no row" (no
  `same_bytes`, and `same_name` needs two checksums); "it can be written two ways… share a
  name"; "Rows… with no `symlink` column are all read as files": each matches the code and is
  pinned by a test.
- `research/boundary.md`: crate#76 exists, is open, and is titled "photo_files: say when path is
  a symbolic link". crate is public. The new column passes `crt_schema_conform()` as an extra
  (the names test is green). "writes each link's target into `symlink` when it lists the files"
  is narrower than the code, which marks a file given by path too. That is narrower, not
  contradicted.
