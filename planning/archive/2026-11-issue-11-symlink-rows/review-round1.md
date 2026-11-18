# Code-check round 1: branch 11-flk-index-read-say-which-rows-are-symbol (#11)

Reviewed `git diff origin/main...HEAD` at ed039ba. Probes were run in a detached worktree of HEAD
(and one of origin/main for the FIFO comparison), both since removed. The suite passed in the copy:
`[ FAIL 0 | WARN 0 | SKIP 1 | PASS 403 ]`. `devtools::document()` in the copy left no diff.

## Checklist read

- code-check-python.md: read in full (index). Nothing in it applies to this diff.
- code-check-r.md (read by heading): read 7 sections in full: "`nzchar(NA)` is TRUE", "`ifelse()` with an
  all-NA test", "`normalizePath()` renames through a symlink", "`vapply(..., USE.NAMES = FALSE)` strips
  ALL dimnames", "`match()` treats NA as a matchable VALUE", "Under `R CMD check`, tests run from a temp
  dir", "Base `file.info()` has no inode column". The other headings, about 120, were read only as index lines.
- code-check-shell.md and code-check-spatial.md: read only as index lines. None of their headings names
  a tool, shape or pattern this diff uses.
- code-check.md: read the prose of every H3 under `## Mechanisms` through "Restore the bug and prove
  the guard fires" (7 of 14) in full, with table rows skipped. The other 7 were read as index lines
  only, along with the "Rules that stand alone" headings.

## Findings

**[severity: bug]** R/flk_check_duplicates.R:84-100: `keep` filters the rows before a path is
judged a link, so the rule "a path is a link if any of its rows says so" fails for a link row
that has no checksum or has size 0. The comment at :97-99 gives that rule for rows from two
readings, and calls a link counted as a copy "the unsafe way round". But `link <- where %in% where[link]`
runs on rows already filtered by `keep`. A dangling link's row (from `flk_index_read()`, checksum NA)
or a link to an empty file is dropped before it can mark its path. Reproduced:
`data.frame(path = c("p/IMG_1.JPG", "p/IMG_1.JPG", "q/IMG_1.JPG"), checksum = c(a, NA, a), symlink = c(NA, "../gone/IMG_1.JPG", NA))`
returns `same_bytes` {p/IMG_1.JPG, q/IMG_1.JPG}, "2 paths have the same bytes". In the second reading,
`p` holds no bytes. A caller who keeps `p` and deletes `q` as the duplicate loses the only copy.
That is the case the rule exists to prevent.
Fix, checked in the copy (probe returns no rows; `devtools::test(filter = "flk_check")` gave 154
passes and 0 failures): work out the link status over all rows, then subset by `keep`. That is,
`all_where <- path_tidy(path); link <- all_where %in% all_where[link]` before
`path <- path[keep]`, and remove the later `link <- where %in% where[link]`. A test with a dangling
link row in the second reading would pin it.
**Rule:** code-check.md, "A guard that fails toward pass" ("Where the guard sits": a precondition
evaluated after an early filter). Also code-check.md, "A fixture that cannot reach the failure mode":
both fixtures for this rule give every link row a checksum.

**[severity: fragile]** R/flk_check_duplicates.R:100 (`link <- where %in% where[link]`): `%in%` matches
NA to NA. If one row with no path is a link, every other row with no path becomes a link and drops
out of `same_bytes`. Reproduced: rows with paths `NA` (symlink "t"), `y/1.jpg`, `x/1.jpg` and `NA` (no
symlink), all with one checksum, give "2 paths have the same bytes; 1 symbolic link". On origin/main
the same rows gave 3 paths. This is rare, since a row with no path cannot be acted on, but
`flk_check_read()` keeps such rows on purpose. Guard the right-hand side:
`where[link & !is.na(where)]`.
**Rule:** code-check-r.md, "`match()` treats NA as a matchable VALUE, so two unknowns join to each other".

**[severity: fragile]** R/flk_index_read.R:214-218: the problem text says "the symbolic link leads to no
file" whenever the path is a link and `file.exists()` is FALSE. That includes a link to a file that
exists but sits in a folder that cannot be searched. Reproduced: a link to `closed/c.jpg`, with
`closed` set to mode 000, gives `problem` "the symbolic link leads to no file", while the target is
present. The roxygen sentence "A link that leads to no file is a row with no checksum, and its
`problem` says so" holds, but the converse the message implies does not. A reader told the link is
dangling may delete or re-point a link that is fine. A link loop gets the same text. Telling ENOENT
apart from EACCES (for example, `file.exists(dirname(target))`, or the errno from a stat that follows
the link) would separate them, or the message could say "cannot be followed".
**Rule:** code-check.md, "A proxy is not the property" (`!file.exists()` stands in for "the target is
absent").

**[severity: fragile]** NEWS.md:3-6 and the removed caution in R/flk_check_duplicates.R: NEWS says that
"a group of paths with the same bytes lists only real files". The branch's own test "a file reached
through a linked folder still reads as a copy, as documented" pins a `same_bytes` row whose two paths
are one file. A relative and an absolute spelling of one file do the same. The diff also removes the
roxygen line "Before deleting a path as a duplicate, check it is not a link to the one kept", which
was the only text warning a caller about the data-loss case those limits leave. In both cases, deleting
either path "as the duplicate" deletes the only copy. The new roxygen describes the cases ("each a
second path with the same bytes") but no longer says what that means for a deletion. Make NEWS say
"no longer counts a symbolic link to a file as a copy", without "only real files", and keep a caution
in the roxygen for the cases still listed: check that a path is not another way to reach the one kept.
**Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a claim's universal
quantifier, "only real files", run over its population).

**[severity: fragile, pre-existing, not a regression]** R/flk_index_read.R:133-147 (unchanged lines,
whose comment now sits beside the new link documentation): a symbolic link to a FIFO is listed as a file
(`link & !link_dir`), and `digest()` then blocks reading it. Reproduced: a directory holding
`pipe.jpg` (mkfifo) and `tofifo.jpg -> pipe.jpg` hangs `flk_index_read()` until it is killed (a
40-second alarm, exit 142). origin/main hangs the same way. The comment at :134-136 says "a FIFO, socket
or device is not a photo and is not read, since reading a FIFO blocks". That is true of a FIFO listed
directly and false through a link. The new roxygen "A symbolic link to a file is read through" makes it
easy to assume that only regular files are followed. A FIFO given directly by path blocks too. Before
reading, check the followed type (`fs::file_info(f, follow = TRUE)$type == "file"`), or file it as its
own issue.
**Rule:** code-check.md, "A guard's scope, escape hatches, and remedies" (a comment stating a property
is an unexecuted claim; executed over its population, the claim fails).

## Checked and holding

- An empty path and a 300-character path given directly still raise `flick_error_path`.
  `index_is_link()` does not throw, and `Sys.readlink(character(0))` is `character(0)`.
- Link targets are kept as the link holds them: relative (`dbl.jpg`), absolute, and with a `//` inside
  them, through a chain (the first hop only) and through a loop.
- A link given directly, or listed, is marked, and a dangling link given directly is a row.
- CSV round trips are handled: `write.csv(na = "")` and `read.csv()` give `""` (read as no link), an
  all-NA column comes back logical, a factor column works, and so do empty inputs of either
  `symlink` type.
- With `ignore_case`, a link keeps its `same_name` membership as documented.
- The `same_bytes` detail counts each link once, however many ways its path is written.

/Users/airvine/Projects/repo/flick-4/planning/active/review-round1.md
