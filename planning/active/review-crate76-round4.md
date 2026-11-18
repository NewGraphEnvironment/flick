## Checklist read

- code-check.md, `## Mechanisms`: read the prose of all fourteen H3s, skipping the evidence tables. These apply here:
  - "A guard's scope, escape hatches, and remedies", in particular "Compression runs both ways": promoting a remedy out of its source can drop the condition that made it true.
  - "A proxy is not the property".
  - "Zero-length, empty, and unset are three different things".
  - "Serialization loses meaning silently".
  - "A fixture that cannot reach the failure mode".
- code-check-r.md, the testthat headings:
  - "Tests that silently do not run". Handled: the run used `NOT_CRAN=true`.
  - "testthat counts an uncaught error under `error`". Handled: the mutation run counted `failed | error`.
- code-check.md, "Bare `y`, `n`, `on`, `off`…": `'null'` is quoted, and there is no bare boolean.
- code-check-python.md: no Python in the diff.

## Verified mechanically

All runs used the crate-76 staged tree.

- **Full suite.** `NOT_CRAN=true Rscript -e 'devtools::test()'` gives `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 2832 ]`, run at 15:52 UTC. The worktree's status was unchanged afterwards.
- **Mutation.** In a scratch worktree (HEAD plus the staged patch), I removed the `symlink` column from photo_files.yaml.
  - The new test then fails once, at the `x$symlink <- NA` → character assertion.
  - Its first three assertions pass whether or not the column is declared, because `crt_schema_conform()` leaves an undeclared character column untouched. The test is not defective: one assertion does pin the declaration.
  - The scratch worktree was removed.
- **Disk counter-case** for finding 1, built in a scratch tree:
  - `photos/site_1` is a folder link to `../other/site_1`, and `photos/site_3/L.jpg` is a leaf link to `../../other/site_1/A.jpg`.
  - `find -L` lists three rows with one checksum. Only L is marked.
  - `realpath(L)` resolves to `other/site_1/A.jpg`.
  - `rm photos/site_1/A.jpg` deleted the only file, and L then dangles.
- **Public repo.** crate is `public`. The added lines were grepped against every private NewGraphEnvironment repo name, and for host, user-path and tailnet words: no hits. `crate#67` and `crate#76` refer to crate itself.

## Findings

**[medium]** `inst/extdata/schemas/nge/photo_files.yaml:150-153`, the `symlink` notes: "a reader removing copies keeps every row that shares a link's checksum unless it has resolved the target on the disk itself".

As a licence to remove the other rows, this is false. Resolving the link's target does not show that the other rows sharing its checksum are separate files.

Counter-case, measured above:
- The rows are `other/site_1/A.jpg` (unmarked), `photos/site_1/A.jpg` (unmarked, reached through a folder link to `other/site_1`) and `photos/site_3/L.jpg` (marked, target `../../other/site_1/A.jpg`).
- A reader resolves L on the disk to `other/site_1/A.jpg`, keeps that row, and removes `photos/site_1/A.jpg` as a copy.
- That removal deletes the only file, and L is left leading to nothing. This is the crate#76 hazard.

The decision note's version of the rule (`decisions/nge/20261118_photo_files_symlink.md:62-65`) has a third clause, "and does not take unmarked rows for copies without knowing how they were listed", which blocks this. The column notes, which `crt_schema_cols_tbl()` serves per column, dropped it. The description at :13-15 does warn that an unmarked row is "not known to be a file", but it gives no instruction.

Fix: carry the decision's third clause into the notes. Alternatively, say "unless it has resolved, on the disk itself, the target and every row sharing its checksum".

Rule: code-check.md "A guard's scope, escape hatches, and remedies" ("Compression runs both ways": the column notes compress the decision's rule and dropped the condition that made it safe).

**[low]** `inst/extdata/schemas/nge/photo_files.yaml:14-15`, the description: "a path reached through a linked folder is never marked".

This is false for a leaf link under a linked folder: that row has `symlink`. The column's own notes (:148-149, "a link under a linked folder") name it as a marked case. The decision's Consequences (:51-53) word it correctly, because their subject is "A file reached through a linked folder".

Fix: say "a linked folder on the path is never marked", or "a file reached through a linked folder has no `symlink`".

Rule: none (a quantifier, "never", wider than its set).

**[low]** `inst/extdata/schemas/nge/photo_files.yaml:154-155` (`'null'`: "the last component of `path` is not one, or the producer did not look") and `decisions/nge/20261118_photo_files_symlink.md:11-12` ("the path is not one, or its producer did not look").

Both state "or" as the full list of causes, and it is not. A value the producer did write can be lost on the way to the reader. Example: the rows pass through a table or store built from photo_files' column set before this change (crate 0.17.0's), and come back with the column missing or NA.

This is round 3's mechanism one hop downstream: a fact about how the producer ran is stated for a row. The headline, "Not known to be a link", stays true, so a reader acting on it is safe.

Fix: "for example", or add "or the value was not carried".

Rule: code-check.md "Serialization loses meaning silently".

**[low]** `decisions/nge/20261118_photo_files_symlink.md:32`: "Resolving it would be a second reading of the disk, with the same problem."

This is false. A producer that resolves the link during the same listing reads at the same moment, from the same working directory, on the same machine. None of the three differences at :28-30 applies to it.

This is the reason the note gives for not recording a resolved target. Not recording it is what makes readers resolve on the disk later (:62-64), which is exactly the second reading :28-30 warns about. Real reasons exist: an absolute resolved path names the producer's own layout, and a target outside the listed root has no row. The stated reason is not one of them.

Fix: replace it with a reason that holds.

Rule: none (a rationale that was never true).

**[low]** Rationale overstatements in `decisions/nge/20261118_photo_files_symlink.md`. No reader acts on these.

- :25-26, "the one a producer can mark from the path it lists". :55-56 says a linked folder could be marked by asking every folder on the path, and is out of scope by choice. Both cases can be marked from the path; only the leaf is marked here.
- :43, "a link's photo would vanish from the rows". This is false when the target is listed too. The photo, identified by its checksum (`20261116_photo_tables.md`, decision 1), stays, and only its second path goes. The clause after it ("a caller who listed through it would find nothing there") carries the rejection on its own.

Rule: none.

## Enumeration

Verdicts are for the staged text.

### photo_files.yaml, description (new sentences)

| # | sentence | verdict |
|---|---|---|
| Y1 | "A symbolic link to a file is a second path with no bytes of its own" | True |
| Y2 | "a producer that looks for links records it in `symlink`" | True, as a contract (leaf only, stated in the notes) |
| Y3 | "A row with no `symlink` is not known to be a file" | True |
| Y4 | "its producer may not have looked" | True |
| Y5 | "and a path reached through a linked folder is never marked" | **False**: a leaf link under a linked folder is marked (finding 2) |

### photo_files.yaml, `symlink`

| # | sentence | verdict |
|---|---|---|
| R | `relative_to: the folder holding the link at path, when relative` | True (the OS resolves against the physical folder holding the link) |
| N1 | "Where the symbolic link at `path` leads, as the link holds it, not resolved, so a relative target is relative to the link's folder." | True |
| N2 | "A link holds no bytes of its own: its `checksum`, `size` and metadata are its target's" | True as a contract. A producer using lstat size would break it; flick's `file.size()` follows the link |
| N3 | "so a row with `symlink` is never itself a copy" | True |
| N4 | "Its target may be another row with its checksum, and removing that row leaves the link leading to nothing." | True (removing the file that row names) |
| N5 | "The target text does not always name a row (an absolute target beside a relative `path`, a link under a linked folder, a chain of links)" | True: none records where the listing started; `..` is resolved physically; a chain's text names the next link, not the file |
| N6 | "so a reader removing copies keeps every row that shares a link's checksum unless it has resolved the target on the disk itself" | **False** as a sufficient condition: an unmarked row reached through a folder link is the same file (finding 1) |
| N7 | "Only a link at `path`'s last component is marked." | True |
| null-1 | "Not known to be a link" | True, row by row, across binds |
| null-2 | "the last component of `path` is not one, or the producer did not look" | **False** as an exhaustive list: a value lost downstream (finding 3) |
| null-3 | "A folder before it may be a link either way." | True |

### decisions/nge/20261118_photo_files_symlink.md

| # | sentence | verdict |
|---|---|---|
| D1 | "the target a symbolic link at `path` names, as the link holds it, not resolved, so a relative target stays relative to the link's folder" | True |
| D2 | "Only a link at the last component of `path` is marked." | True |
| D3 | "A missing value says only that the row is not known to be a link" | True |
| D4 | "the path is not one, or its producer did not look" | **False** as an exhaustive list (finding 3) |
| D5 | "A row with `symlink` holds no bytes of its own: its `checksum`, `size` and metadata are its target's." | True, as a contract (see N2) |
| T1 | "A photo indexer lists a symbolic link to a file as a file, and its row is identical to its target's: same checksum, size and metadata." | True (apart from `path`, as the colon makes clear) |
| T2 | "A reader that removes duplicates by checksum cannot tell a link from a copy, and can remove the file and keep the link." | True |
| Ra1 | "The key is `(checksum, path)`, and one file's bytes at two paths are two rows (`20261116_photo_tables.md`, decision 1)." | True: it matches decision 1 |
| Ra2 | "A link is one case where two such rows are one file" | True |
| Ra3 | "and the one a producer can mark from the path it lists" | **False** (overstated): a linked folder can be marked too, and is out of scope by choice, as :55-56 says (finding 5) |
| Ra4 | "so any reader of the table needs to know it, not only the producer" | True |
| Ra5 | "Only the producer can tell: it reads the disk when it lists the files." | True of what the row records. Consequences let a reader resolve on the disk for its own removal decision, which is a different question |
| Ra6 | "A reader that looks later … may find the link moved, gone, or leading elsewhere." | True |
| Ra7 | "The target as the link holds it records what was seen, and a flag is its presence." | True |
| Ra8 | "Resolving it would be a second reading of the disk, with the same problem." | **False**: a producer resolving during its own listing has none of Ra6's problems (finding 4) |
| Ra9 | "a producer that does not look for links, and a store's listing that does not report them, write no `symlink`, and their rows still conform" | True: an absent optional column conforms (round 3 measured this) |
| Ra10 | "Missing means 'not known to be a link', row by row … a fact kept in whether the column is present would be lost there." | True |
| A1 | "A logical flag: says a path is a link, not where it leads." | True |
| A2 | "a link's photo would vanish from the rows" | **False** when the target is listed too (finding 5) |
| A3 | "a caller who listed through it would find nothing there" | True |
| A4 | "it would pass `crt_schema_conform()`, but only that producer's readers would know of it, untyped … the fact is about `path`, half of this table's key" | True |
| C1 | "A row with no `symlink` is not proof of a file. A reader that must know asks the producer how the rows were made." | True |
| C2 | "Only a link at the last component of `path` is marked." | True |
| C3 | "A file reached through a linked folder (…) has no `symlink`, and its row reads like a copy's." | True (its subject is a file, not a link) |
| C4 | "Marking it would mean asking every folder on the path whether it is a link; that is out of scope here." | True |
| C5 | "A row with `symlink` is never itself a copy, but its target may be one of a real pair: … removing the file leaves the link leading to nothing." | True |
| C6 | "The target text does not always name a row: … all defeat a match by text." | True for a one-step match; a chain that leaves the listing defeats any match by text. An iterated text match would follow a chain inside the listing, but no rule depends on that |
| C7 | "leaves rows with `symlink` out of the copies" | True |
| C8 | "keeps every row that shares a link's checksum unless it has resolved the target on the disk itself" | True, together with C9. Read per link, a second unresolved link to the same checksum keeps its rows |
| C9 | "and does not take unmarked rows for copies without knowing how they were listed" | True. This is the clause the YAML dropped (finding 1) |

### tests/testthat/test-crt_photo.R

| # | claim | verdict |
|---|---|---|
| T-a | Test title: "a symbolic link is a second path to the same bytes, and says where it leads" | True of the fixture |
| T-b | Comment: "A producer that recorded no link at all writes a missing column of no type." | True: a logical NA, coerced to character (the mutation shows this assertion pins the declaration) |

### Accepted, not re-flagged

- A logical TRUE becomes "TRUE".
- NEWS is written at merge.
- Hard links are not covered.
