# Code review, round 3 (#13)

Branch `13-a-non-ascii-path-not-marked-utf-8-aborts` at 08d1fc0, against origin/main 1d13139.
R 4.5.2, macOS. Every probe below ran in detached worktrees of HEAD and origin/main (both since
removed), under `LC_ALL=C` and `LC_ALL=en_US.UTF-8`; the checkout was not touched.

## Checklist read

- code-check-python.md: in full (nothing in it applies; the diff has no Python).
- code-check-r.md: by heading. Read 12: "`sort()` and `order()` collate by `LC_COLLATE`...",
  "`file(open = "wb", encoding = )` does not re-encode on write" (the C-locale bullets),
  "Cross-function consistency for label/string normalization", "`normalizePath()` renames
  through a symlink...", "`identical()` on two reader results tests the reader, not the file",
  "`deparse()` re-encodes non-ASCII...", "Tests that silently do not run", "A `skip_if_not()`
  skips only its own `test_that()` block", "Under `R CMD check`, tests run from a temp dir...",
  "`strsplit()` drops a trailing empty field...", "`match()` treats NA as a matchable VALUE...",
  "CSV whitespace: `trim_ws` and `strip.white`...". The other ~150 not read.
- code-check-shell.md: by heading; 0 read (no shell in the diff), all not read.
- code-check-spatial.md: by heading; 0 read (no spatial code), all not read.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (tables skipped); no other heading.

## Findings

- **[severity: bug]** R/flk_index_read.R:180-183, 193, 207-208, 218-227 — outside a UTF-8 locale,
  every fs call on a non-ASCII path marked "unknown" quietly returns type `NA`. fs converts the
  path to UTF-8 the same way `enc2utf8()` does, so it stats the text `<c3><a9>` and finds no file.
  `fail = FALSE` turns that into `NA`, and the code reads `NA` as "not a link" and "not a FIFO or
  directory". Measured under `LC_ALL=C` on HEAD:
  - **A FIFO named `é.jpg` hangs `flk_index_read()`.** The FIFO guard is skipped and
    `digest(file = TRUE)` blocks. It was killed at `timeout 30` (rc 124). In UTF-8 the same file
    gives the row "it is a FIFO, not a file".
  - **A symbolic link named `é.jpg` is read as a file**, with `symlink` `NA`.
    `flk_check_duplicates()` then reports "same_bytes: 2 paths have the same bytes" for the link
    and its target. The roxygen and the code comment call counting a link as a copy the unsafe way
    round: a caller who deletes `real.jpg` as the duplicate leaves the only remaining path a
    dangling link, so the photo is lost. In UTF-8 the same input gives no row.

  On main these inputs aborted at the radix sort whenever the non-ASCII path came first. The
  branch lets every order through. It is not wholly new: on main, `list.files(d,
  full.names = TRUE)` under C sorts the ASCII names first, and that input also hangs (main, rc 124).
  What the branch adds is the claim. NEWS says the path "as `list.files()` ... returns it" is read,
  the roxygen says "read like any other", and the test "outside a UTF-8 locale, a non-ASCII path
  comes back as given and is read" asserts the C-locale case. That test uses a plain regular file,
  so it cannot reach the link, FIFO or directory branches.

  A remedy measured under C: give fs a copy re-marked as UTF-8 where the bytes are valid
  (`y <- path; Encoding(y)[validUTF8(y)] <- "UTF-8"`). Then `fs::file_info(y)$type` returns
  `FIFO`, `symlink` and `directory` correctly where the unmarked path gave `NA NA NA`. Keep the
  caller's string for everything that is returned.
  - **Rule:** code-check.md "A guard that fails toward pass" ; code-check.md "A fixture that cannot reach the failure mode" ; code-check-r.md "`file(open = "wb", encoding = )` does not re-encode on write"

- **[severity: fragile]** R/flk_index_read.R:139-142 — outside a UTF-8 locale, a folder given
  with a non-ASCII name (`site_é`, marked "unknown") makes `fs::dir_info(d)` fail with ENOENT for
  the same reason. The folder goes to `closed`, so the caller gets 0 rows and a `flick_unlisted`
  warning saying the directory "could not be opened", which is false. On main this aborted.
  NEWS says a folder holding a non-ASCII name is now read, and its test skips outside UTF-8. This
  is not the carve-out in the brief: there `dir_info()` lists the entries of an ASCII folder and
  gives them type `NA`; here the call fails on the folder given. The same re-marked copy fixes it:
  `fs::dir_info()` on the UTF-8-marked folder returned its listing under C.
  - **Rule:** code-check.md "A guard that fails toward pass"

## Mechanism

**The shared assumption:** a string's encoding mark does not matter, because the session's
native encoding is UTF-8. That holds only in a UTF-8 locale. Under C (ASCII) the bytes of `é`
cannot be represented natively, so any function that translates between a string's mark and
UTF-8 or native turns the string into something else or fails:

- "unknown" to UTF-8 (`enc2utf8()`, fs's path conversion, `translateCharUTF8` inside
  `match()`, `identical()`, `grepl()` and cli) gives the text `<c3><a9>`, a translation error, or
  "unequal".
- UTF-8 to native (`basename()`, `file.exists()`) gives `<U+00E9>` text or an error.

Round 1's `enc2utf8()` was one instance. `sort_bytes()` avoids the translation altogether, and
probes confirm it: under both locales it returns every string with its bytes and mark unchanged,
including mixed UTF-8, "unknown", Latin-1 and "bytes" vectors, a leading `NA`, and zero length.

Every place in R/ where flick turns, re-marks, compares or prints a caller's path or other string
in a way that depends on the locale or the mark:

**flk_index_read.R**
- L97 `file.exists(path)`: "unknown" works under any locale. A UTF-8-marked non-ASCII path under
  C returns FALSE with a warning, so an existing file aborts "Can't find". Loud and pre-existing.
  Note.
- L97 / L180-183 `index_is_link()` (fs): under C, non-ASCII "unknown" gives `NA`, read as not a
  link. Covered by Finding 1.
- L100 `cli_abort("{.path {missing}}")`: under C, cli's formatting fails ("input string 1 is
  invalid UTF-8"), so the caller gets a plain error in place of `flick_error_path`. Seen for a
  missing path and for a broken non-ASCII link. Loud and pre-existing. Note.
- L106 `grepl(contains, basename(files), fixed = TRUE)`: under C, a UTF-8-marked non-ASCII
  `contains` matches nothing in "unknown" names. It warns, and every file is dropped from the
  result. Pre-existing. Note.
- L139 `fs::dir_info(d)` on a non-ASCII folder under C: Finding 2.
- L144 `join(d, basename(info$path))`: in UTF-8, fs returns UTF-8 marks and `basename()` returns
  "unknown" with the same bytes, so the path is kept. Under C, fs returns entries as `<c3><a9>`
  text with type `NA`, so they are dropped as `NA` before `sort_bytes()`. This is the stated
  carve-out. Note.
- L160, L174 `sort_bytes()`: returns the strings as given. OK.
- L172 `fs::path_ext()`: used only to filter; returns the right extension under C. OK.
- L194 `Sys.readlink()`, L207 `normalizePath()`, L228-241 `file.size()`, `digest()`,
  `readBin()`: native bytes, correct under any locale.
- L208 `fs::file_info(real)`: Finding 1, the FIFO and directory guards.

**exiftool_read.R**
- L30 `exif_read()`: under C, exiftoolr hands ExifTool `<c3><a9>.heic`. ExifTool's "File not
  found" leaks to stderr, and the row says "ExifTool returned nothing for this file" where in
  UTF-8 it reads `Apple iPhone 15`.
- L102 `match(args, SourceFile)` would fail the same way under C ("unknown" against jsonlite's
  UTF-8).
- Both are reported in the row, so they are not silent. Newly reachable in every order, and the
  HEIC test skips outside UTF-8. Note, with the same remedy as Finding 1.

**check.R**
- L35 `sort_bytes()`: paths as given. OK.
- L42 `check_order()`'s `first` key: byte order under any locale, and it never aborts (accepted).
  OK.
- L72 `check_text()` (`trimws`, `nzchar`): byte-safe for any mark in either locale. OK.

**flk_check_duplicates.R**
- L255, L286 paths: returned as given. OK.
- L265-266 and L275 `path_tidy()`, then `unique()`, `%in%`, `split()`: correct within one mark.
  Under C, one path held under two marks (rows bound from a UTF-8 reader and from `read.csv()`)
  compares unequal, so it counts as two paths ("2 paths have the same bytes" for one file).
  Pre-existing. Note.
- L270 `basename(path)`: under C, a UTF-8-marked non-ASCII path aborts ("unable to translate
  ... to native encoding"). Rows from `readr`, arrow, jsonlite or an `.rds` saved in a UTF-8
  session carry that mark. Loud and pre-existing. Note.
- L271 `tolower(name)`: case folding depends on the locale. `É.jpg` and `é.jpg` are one name in
  UTF-8 and two under C, against the roxygen's "the same answer wherever and whenever it runs".
  The `same_name` key is lower case by design, not the caller's string. Pre-existing. Note.

**flk_check_read.R**
- L36, L58: paths as given, through `check_rows()`. OK.

**flk_check_views.R**
- L160 `paths_of()`: paths as given. OK.
- L139, L172-209 `%in%` and `unique()` on `site`, `view` and `sites`, and L185-188
  `unique(data.frame())`: under C, the same site in two marks is two sites, which can give a
  false `site_empty` or `view_missing`. Caller strings are compared, not returned. Pre-existing.
  Note.
- `sprintf()` details interpolate site and view unchanged. OK.

**flk_index_link.R**
- L135 `regexpr(rule, path, perl = TRUE)`: under C, a UTF-8 non-ASCII pattern matches no
  "unknown" path. It warns, and the files are reported `flick_unplaced`.
- L140 `substring()`: matches the regex positions in both locales, so captured sites keep their
  bytes. OK.
- L165 `{.path {dup}}`: the cli formatting failure as at flk_index_read.R L100.
- L169 `match(path, rule_path)`: under C, mixed marks do not join, so the files are reported
  unplaced.
- L104 `order(checksum, site, view)`: the first key is ASCII (accepted). OK.
- All pre-existing and loud. Notes.

No other R/ file handles a caller string: `exif_time.R`, `jpeg_exif.R`, `media_type.R`,
`gps.R` and `crate.R` handle file metadata or constants.

Probes confirmed that the branch's C-locale tests reach multibyte input: under `LC_ALL=C`,
`as_unknown(paste0("/p/", e_acute, ".jpg"))` holds `c3 a9` bytes marked "unknown", and
`test-flk_check_duplicates.R` passes there, its one UTF-8-only test skipped.
