# Code-check enumeration for #6, after round 3 (2026-11-24)

Round 2 found defects inside round 1's fixes, so a quiet round cannot end the loop (`/code-check`,
stopping rule). Round 3 named the mechanism: **one fact derived twice**. The code decided on a
copy it built in memory (a folded name, a parsed time, a formatted number, a lead row's target)
without checking it against what actually decides: the disk, the source text, or the column's
own type. Round 3's two broken places are fixed in the same commit as this file.

The candidate set is every place in `flk_organise_rename()` and `flk_organise_visit()` where a
decision rests on such a derived fact. It comes from walking each `fold_case`, `organise_id`,
`organise_type`, `path_type_resolved`, `check_text`/`text_number`, `as.POSIXct`/`format`,
`grepl`, `digest`, `match`/`%in%` and `identical` call in `R/flk_organise_rename.R`,
`R/flk_organise_visit.R` and `R/organise.R` (grep list, 2026-11-24). The evidence for each is
a test that turned red when the guard was removed, unless the line says otherwise.

| # | where | decision | what decides | verdict and evidence |
|---|---|---|---|---|
| 1 | rename :109 | `to` is a folder | the disk (links followed: a link to a folder is the caller's choice) | holds: `arguments are checked` |
| 2 | rename :153-155 | extension and `stem` | the name's own bytes (`path_ext_bytes`) | holds: extension test, mutation red |
| 3 | rename :156 | a column's value as text | the column's type: plain doubles in full, classed values by their method | holds: numeric and classed tests, mutations red (r1, r2) |
| 4 | rename :161 | readable | the row's checksum and media type (rows by design) | holds: `unreadable` test |
| 5 | rename :164-176 | `no_name`, `bad_name` | the value's bytes | holds: tests; control-character and `no_name` mutations red |
| 6 | rename :190-197 | clash group | folded name; the disk decides the rest at #9 | holds: case test, case-fold-key mutation red |
| 7 | rename :196-199 | a twin's target and folders | the lead row's, both (`lead`) | holds by construction; the case-sensitive test runs only on CI's Linux runners (this disk ignores case) |
| 8 | rename :216-221 | `same_bytes` by folded name | the same target text: every row with one folded name is in one group, either refused (different bytes) or given the lead's exact target | holds: twin test, mutation red |
| 9 | rename :225-237 | a regular file already at the target | the disk's identity of the file (device and inode) against every target placed this call | holds: composed/decomposed test (first and second run, same bytes), three mutations red (r3) |
| 10 | rename :241-246 | which outcomes count as placed | every status that leaves the photo at the target: copied, overwritten, present | holds: second-run test, mutation red (r3) |
| 11 | rename :325-334 | each folder level | the disk, without following a link | holds: folder-link test, mutation red |
| 12 | rename :338-340 | the target's type | the disk, without following a link | holds: directory and link tests, mutation red |
| 13 | rename :348-349 | `present` | the target's bytes against the row's checksum | holds: second-run test, mutation red |
| 14 | rename :351 | a target that is a photo in `x` | the disk's identity of every `x$path` | holds: swap test, mutation red (r1) |
| 15 | rename :380-381 | a copy is good | the copy's bytes against the row's checksum | holds: changed-source test, mutation red |
| 16 | rename :250 | remove a folder | the disk's listing, only for folders this call made | holds: changed-source test, mutation red |
| 17 | rename :204 | the set of sources | every path in `x`, not only the rows placed | holds: read |
| 18 | rename :278-280 | a link's checksum is in `x` | rows against rows (by design) | holds: stray-checksum test |
| 19 | rename :293-295 | the path a link copies from | the first of its bytes' paths by bytes | holds: twin-through-links test |
| 20 | visit :91 | a site as text | the column's type (`text_number`) | holds: numeric test, mutation red |
| 21 | visit :214-229 | an instant | the POSIXct's own zone attribute; text, dates and a zoneless POSIXct are refused | holds: zone tests, mutation red |
| 22 | visit :184-185 | which clock texts are parsed | the text's bytes, matched before any parse | holds: invalid-bytes test, mutation red (r3) |
| 23 | visit :195 | a parsed clock time is the text | the parse read back against the text | holds: trailing-text, 24:00 and leap-second tests, mutation red (r2) |
| 24 | visit :199-201 | the instants a clock time names in `tz` | each candidate read back in `tz` | holds: gap and fall-back tests, mutation red |
| 25 | visit :129-132 | the sites of a twice-read time | both readings' site sets compared | holds: split-visit test, mutation red |

25 places, 0 broken. One place (#7) is proved only where the disk is case-sensitive, which this
machine's is not. Its test runs on CI's Linux runners.
