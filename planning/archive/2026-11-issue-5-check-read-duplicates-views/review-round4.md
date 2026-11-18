# Code-check round 4: branch `5-flk-check-report-missing-views-duplicate`

Reviewed at `e7ec6ce`, read-only against the checkout. Probes ran from scratch scripts under
`pkgload::load_all()`, in temp directories outside the repo (fs 2.1.0, macOS).

## Checklist read

- `code-check-python.md`: in full. No Python in the diff.
- `code-check-r.md`, by heading. I read 16 of 122 sections in full: "Tests that silently do not
  run"; "`$` on a list partial-matches…"; "`nzchar(NA)` is TRUE…"; "`paste()` with a zero-length
  argument…"; "`identical()` on two reader results…"; "`sort()` and `order()` collate…"; "A scalar
  helper called from `glue()`…"; "`vapply(..., USE.NAMES = FALSE)`…"; "`match()` treats NA…";
  "`unlist()` prefixes a `split()` group's name…"; "`[[` on a named ATOMIC vector…";
  "`data.frame()` recycles a scalar…"; "A `function(...)` mock hides arguments…";
  "`normalizePath()` renames through a symlink…"; "Base `file.info()` has no inode column…";
  "`ifelse()` with an all-NA test…". I did not read the other 106.
- `code-check-shell.md`, by heading. I read 0 of 72, because the diff uses no shell tool.
- `code-check-spatial.md`, by heading. I read 0 of 94, because the diff uses no spatial tool.
- `code-check.md`: the prose of all 14 H3s under `## Mechanisms`, without the table rows. I did
  not read the other 24 headings.

## Mechanism

**Round 3 kept only half of the snapshot-versus-now contract.** `x` is a snapshot: each path
string has a checksum and size read at index time. At check time, `flk_check_duplicates()`
re-reads each string against the file system, from whatever working directory or machine it
runs on. Round 3 dealt with the case where the string reaches **nothing** now: that path is
counted as its own file and named in `detail`. It did nothing for the case where the string
reaches **a different file** from the one indexed. That file's device and inode become the
path's identity, and the code never checks them against what `x` says about the path.

Two facts in hand can show that a found file is not the indexed one:

- **Checksums.** One file id holding two checksums in `x` is impossible for one file. Round 3
  added this test, but only to the `same_file` filter (`R/flk_check_duplicates.R:110-112`). The
  `same_name` filter, `files` and both `detail` counts trust the id without it.
- **Size.** `x$size` against `info$size`. Nothing compares them.

Where the mechanism reaches:

| place | verdict |
|---|---|
| `R/flk_check_duplicates.R:85-88` `fs::file_info()` → `dev:inode` | **defect**: a path that reaches a different file now takes that file's identity, with no note (Findings 1 and 2) |
| `R/flk_check_duplicates.R:89-90` `normalizePath()` → `real:` | same defect, for ids of 2^53 and above: it resolves whatever the string reaches now |
| `:86` `found` and the "not found from here" note | correct for a path that reaches nothing; says nothing about a path found at the wrong file |
| `:108` `bytes` filter, `unique(file) > 1` within one checksum | trusts the id; undetectable by checksum, so it rests on size, or is out of reach (Finding 2) |
| `:110-112` `same` filter, one checksum | guarded (round 3) |
| `:113` `names_` filter, `unique(file) > 1` | **defect**: trusts an id that `x` contradicts, so the row is dropped silently (Finding 1) |
| `:102` `files` count in the `same_bytes` and `same_name` details | **defect**: counts contradicted ids, so the sentence contradicts itself (Finding 1) |
| `:74` `basename(path)` | string only, no file-system read: fine |
| `flk_check_read()`, `flk_check_views()` | read no file system: fine (they have another defect, Finding 3) |
| test "relative paths checked from another working directory…" (`test-flk_check_duplicates.R:190`) | its "elsewhere" directory holds nothing at those relative paths, so it covers only the not-found case; nothing covers found-but-different |
| findings.md "Enumeration 2" row for `:85`: "every path passes through it; a path not found is counted and named" | true, and incomplete: a path found at the wrong file is neither counted nor named |

The same pattern appears a third time below, in Finding 3. A value standing for "unknown" is
read as a real value: `""` taken as a checksum, an id `x` contradicts taken as a file.

## Findings

- **[severity: bug]** `R/flk_check_duplicates.R:113` (and `:102`, `:136-139`). The `same_name`
  filter, and the `files` count in its sentence, trust a file id even when `x` gives that id two
  checksums. Round 3's own rule says that cannot be one file ("One file has one checksum",
  `:109`). The rule is applied to `same_file` (`:110-112`) and not here.
  - **What happens.** `x` is indexed somewhere `a/IMG.jpg` and `b/IMG.jpg` are different photos
    (different checksums and sizes). It is checked from a directory, or on a machine, where the
    same relative (or absolute) layout exists and `b/IMG.jpg` is a link to `a/IMG.jpg`. The
    check then returns **0 rows**: `same_file` is refused by the checksum guard, and
    `same_name` is dropped because the two paths share one id. The name clash in `x` is
    silently left out, and nothing in the output says identity was in doubt.
  - **With a third photo of that name**, the row survives with a sentence that contradicts
    itself: `"2 files are named img.jpg, with 3 different checksums"`.
  - **In `x` itself, the size disagrees with the file found now** (20 bytes against 10), so a
    size check would also have caught it.
  - **Probes** (scratch scripts `r4/p1.R` and `r4/p2.R`):
    ```r
    pkgload::load_all("/Users/airvine/Projects/repo/flick-4")
    td <- tempfile(); A <- file.path(td, "A"); B <- file.path(td, "B")
    for (d in c(A, B)) for (s in c("a", "b")) dir.create(file.path(d, s), recursive = TRUE)
    writeBin(as.raw(1:10), file.path(A, "a/IMG.jpg")); writeBin(as.raw(11:30), file.path(A, "b/IMG.jpg"))
    setwd(A); x <- data.frame(path = c("a/IMG.jpg", "b/IMG.jpg"), checksum = c("s1", "s2"), size = c(10, 20))
    flk_check_duplicates(x)$problem          #> "same_name"   (the truth, from A)
    writeBin(as.raw(1:10), file.path(B, "a/IMG.jpg"))
    file.symlink(file.path(B, "a/IMG.jpg"), file.path(B, "b/IMG.jpg"))
    setwd(B); flk_check_duplicates(x)$problem #> character(0) -- dropped, no note
    # add c/IMG.jpg (s3, found, distinct):
    #> "2 files are named img.jpg, with 3 different checksums"
    ```
  - **Remedy.** Apply the one-checksum rule where `file` is built, not in one filter. Demote
    every path whose id holds more than one checksum, and, where `x` has `size`, every found
    path whose `info$size` differs from it, to path identity (`"path:"`), as round 3 does for
    a path not found. Count those paths in the same note, reworded to cover "found, but not
    the file indexed". `same`'s guard at `:111` then becomes the harness's rule, not a caller's.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness" ;
    code-check.md "A proxy is not the property" ; code-check.md "One fact derived twice"

- **[severity: fragile]** `R/flk_check_duplicates.R:85-90`. The mirror case cannot be seen
  from the checksum. `x` was indexed where two paths are **two copies** (one checksum). It is
  checked where one path links to the other. The result is one `same_file` row ("one file is
  reached by 2 paths (a link, or a folder listed twice)") and no `same_bytes` row, so a real
  duplicate in the tree `x` describes is relabelled as a link and dropped. Sizes and
  checksums agree, so only provenance can catch it: for example, refuse to read identity for
  relative paths unless the caller confirms the base, or record the device and inode at
  index time. At minimum, say in the roxygen that a found path is assumed to be the file
  indexed. Today the doc, at `:15-18`, says only that "not found" is handled.
  - Probe (`r4/p1.R`, second half): a pair of copies indexed in `A2`, checked from `B2`
    where `b/Q.jpg -> a/P.jpg`, returns `same_file` only.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A fixture that
    cannot reach the failure mode"

- **[severity: fragile]** `R/flk_check_duplicates.R:70`, `R/flk_check_read.R:113`. "No
  checksum" is tested only as `NA`. When `x` has been through a writer whose missing value is
  the empty field, every unreadable file's checksum comes back as `""`: `write.csv(na = "")`
  or `data.table::fwrite()` (default `na = ""`), read back with `read.csv()`.
  - `flk_check_duplicates()` then reports all unreadable files as **one `same_bytes` group
    with key `""`**.
  - `flk_check_read()` reports **none of them as unreadable**.
  - Each function's documented exclusion ("A row with no checksum … is left out"; problem
    `"unreadable"`) fails toward a confident wrong row in one function and silence in the
    other.
  - Probe:
    ```r
    f <- tempfile(fileext = ".csv")
    write.csv(data.frame(path = c("p/a.jpg", "q/b.jpg", "r/c.jpg"), checksum = c(NA, NA, "s9"),
                         size = c(5, 7, 9)), f, row.names = FALSE, na = "")
    x2 <- read.csv(f)                         # checksum: "" "" "s9"
    flk_check_duplicates(x2)[c("problem", "key")]   #> same_bytes, ""
    nrow(flk_check_read(x2))                  #> 0
    ```
  - **Remedy.** Fold `""` (or anything that is not 64 hex characters) to `NA` once, in a shared
    helper both functions call.
  - The same shape reaches `flk_check_views()`: a `links$site` or `links$view` of `""` is read
    as a site or view named `""`, not as `no_site` or `no_view`.
  - **Rule:** code-check.md "Serialization loses meaning silently" ; code-check.md "A guard
    that fails toward pass" ; code-check-r.md "`nzchar(NA)` is TRUE — non-empty checks
    silently pass NA"

Not findings, because I checked them and they hold:

- **Round 3's `< 2^53` gate.** Rounding is monotone and 2^53 is representable, so no true id at
  or above 2^53 can round below it.
- **The empty-input path through `groups()`, `unfound()` and `check_rows()`.** Zero-length
  input stays zero-length, and the "no rows" test pins it.
- **Both round-3 mocks.** They match the call's formals and reach `fs::file_info()`.
- **A dangling link.** With `follow = TRUE` it reads as not found, so it is kept and noted.
