## Checklist read

- code-check.md, `## Mechanisms`: the opening prose of all fourteen H3s. The ones that apply here are "Zero-length, empty, and unset are three different things", "A proxy is not the property", "Serialization loses meaning silently" and "A fixture that cannot reach the failure mode".
- code-check-r.md: the testthat headings ("Tests that silently do not run", "testthat counts an uncaught error under `error`", "Under `R CMD check`, tests run from a temp dir…"). The diff's test reads no files and uses no snapshots, so none of them applies.
- code-check.md "Bare `y`, `n`, `on`, `off`…": the YAML has no bare boolean, and `'null'` is quoted.
- code-check-python.md was read in full. Nothing in it applies, since the diff has no Python.

Verified mechanically (crate-76 staged tree, `NOT_CRAN=true`, `load_all()` then `testthat::test_file`):

| file | failed | error | passed |
|---|---|---|---|
| test-crt_photo | 0 | 0 | 45 |
| test-crt_registry_integrity | 0 | 0 | 795 |
| test-crt_schema_meaning | 0 | 0 | 37 |
| test-crt_schema_fingerprint | 0 | 0 | 23 |
| test-crt_schema_conform | 0 | 0 | 51 |
| test-crt_files | 0 | 0 | 12 |

- **`relative_to`:** it is a key the registry documents (`inst/extdata/schemas/README.md`, "Saying what a column means"), and `crt_schema_cols_tbl()` reads it. No integrity test whitelists keys, so any key would pass. This one is a real, documented key.
- **The new decision file** exists, and the decisions-exist test passes.
- **Public-repo check:** crate is `public`. No private repo name, host or client appears in the added lines (checked by grep against the org's private repo list).

## Mechanism

Every claim was written from one picture:

- one producer that looks for links,
- listing one tree once,
- with a relative link at the leaf of `path` that points at a sibling row.

The claims then generalise that run's properties into properties of any conforming table. R1 assumed the link sits at the leaf. R2 assumed the link leads to the only row with its checksum. Both findings below follow the same pattern:

- the table came from a single producer, so column presence describes every row;
- the target can be matched to a row from the rows alone.

In short, a fact about how the producer ran is stated as a fact about the rows.

## Findings

**[medium]** inst/extdata/schemas/nge/photo_files.yaml:150-154, and decisions/nge/20261118_photo_files_symlink.md:10-12 and :47.

The rule says:

- a missing value in a present column means "looked, not a link";
- no column means "not looked".

That rule puts a per-row fact into a per-table signal. Binding rows from a producer that looks with rows from one that does not erases the difference. So does writing to any store with a fixed column set.

Measured with `dplyr::bind_rows()` of two conformed frames: the rows from the producer that did not look get `NA`. The schema's `'null'` text then states something false about them: "The last component of `path` is not a symbolic link".

Counter-case:

- Listing 1 comes from a producer that does not look. It holds a link L to A.
- Listing 2 comes from flick. It holds A and a real copy B.
- Bound together, L reads as "looked, not a link". It is taken for a copy, and a deduplicating reader may keep L and remove A and B, leaving L dangling.

That is exactly the crate#76 hazard, reintroduced by the R2 change ("a missing value now means looked").

The column is a proxy for "this row was looked at". Possible fixes:

- state that the signal holds per producer's table and is lost when rows are combined, and that a combined table's missing values are "not known";
- or carry the per-row fact some other way.

**Rule:** code-check.md "Zero-length, empty, and unset are three different things"; "A proxy is not the property"; "Serialization loses meaning silently".

**[low]** inst/extdata/schemas/nge/photo_files.yaml:145-149, and the decision note :52-57.

The text says "only resolving `symlink` against the link's folder says which" target row it is, and that a reader "keeps the row a link leads to". Both assume the target can be resolved to a row from the table. Often it cannot. Measured in a scratch tree:

1. **Absolute target, relative `path`.** A link at `photos/site_3/abs.jpg` holds `/…/root/photos/site_1/A.jpg`. The table does not record the directory the caller listed from (`path`'s own `relative_to`), so nothing matches it to the row `photos/site_1/A.jpg`.
2. **`..` under a linked folder.** `photos/site_2` is a folder link to `other/deep`, and `photos/site_2/L.jpg` holds `../site_1/A.jpg`. Lexical resolution gives `photos/site_1/A.jpg`, but the real target is `other/site_1/A.jpg`. The reader keeps the wrong row, and if `other/` was listed too, it can remove the real target.
3. **Other cases:**
   - a chain whose middle link lies outside the listing;
   - a case-insensitive filesystem where the target's spelling differs from the row's.

The text gives no fallback for an unresolvable target. The safe one is to keep every row that shares a link's checksum. Without it, a reader that cannot resolve the target falls back to treating the rows as copies, which leads to the dangling link the note warns about.

The test fixture (a relative sibling target, no folder links) cannot reach any of these cases.

**Rule:** code-check.md "A proxy is not the property" (a lexical path match stands in for "the file the link leads to"); "A fixture that cannot reach the failure mode".

**[low]** inst/extdata/schemas/nge/photo_files.yaml:11-13.

The description says "A symbolic link to a file is a second path … and its `symlink` says so". That is false wherever the column is absent, which the schema explicitly allows for a producer that does not look. The description never says that an absent column means "not looked". A reader of the description alone, given a table with no `symlink` column, concludes that no row is a link. The next sentence gives only the linked-folder reason why one checksum can still be one file.

**Rule:** none (claim scope; agent-operations §3 "Treat `every`, `each`…").

## Enumeration

Verdicts are for the text as staged.

### photo_files.yaml, description

| # | sentence | verdict |
|---|---|---|
| Y1 | "The key is `(checksum, path)`: one file's bytes can sit at two paths, and both rows are kept." (pre-existing) | True |
| Y2 | "A symbolic link to a file is a second path with no bytes of its own" | True |
| Y3 | "…and its `symlink` says so" | **False** when the column is absent (a producer that did not look), and after a bind (finding 1) |
| Y4 | "so a link and its target are one file, not two copies" | True for a link to a file |
| Y5 | "A path reached through a linked folder is not marked, so two rows with one checksum and no `symlink` can still be one file." | True ("can"). Its reasons are incomplete: an absent column, or a hard link (one inode; harmless to deduplicate), also qualify |

### photo_files.yaml, `symlink` column

| # | sentence | verdict |
|---|---|---|
| R | `relative_to: the folder holding the link at path, when relative` | True |
| N1 | "Where the symbolic link at `path` leads, as the link holds it, not resolved, so a relative target is relative to the link's folder." | True |
| N2 | "A link holds no bytes of its own: its `checksum`, `size` and metadata are its target's" | True as a declaration on producers. As a fact it holds only if the producer follows the link: `fs::file_info()` defaults to lstat, which gives the link's own size. flick uses `file.size()`, so it complies |
| N3 | "so a row with `symlink` is never itself a copy" | True |
| N4 | "Its target may be another row with its checksum" | True |
| N5 | "and only resolving `symlink` against the link's folder says which" | True as "necessary". **False** as "sufficient": an absolute target with a relative `path`, `..` under a linked folder, a chain out of the listing (finding 2) |
| N6 | "a reader removing copies keeps the row a link leads to, or the link is left leading to nothing" | True where the target resolves. Gives no instruction where it cannot (finding 2) |
| N7 | "Only a link at `path`'s last component is marked: a file reached through a linked folder is not." | True |
| N8 | "A producer that does not look for links leaves the column out." | True as a rule. The signal does not survive combining rows (finding 1) |
| null-1 | "The last component of `path` is not a symbolic link." | **False** for rows from a producer that did not look, once bound beside rows that did (`bind_rows` gives NA). Also a producer obligation: one that cannot read links (an error, a platform without readlink) must leave the column out, not write NA |
| null-2 | "A folder before it may still be a link." | True |

### decisions/nge/20261118_photo_files_symlink.md

| # | sentence | verdict |
|---|---|---|
| D1 | "…the target a symbolic link at `path` names, as the link holds it, not resolved, so a relative target stays relative to the link's folder." | True |
| D2 | "It is missing where `path` is not a link." | True as stated (not a link implies missing). The converse a reader draws (missing implies no link anywhere on the path) is false for a linked folder. The Decision section carries no narrowing until Consequences |
| D3 | "A producer that does not look for links leaves the column out, so a missing value in a present column means the producer looked." | **False** after a bind (finding 1) |
| D4 | "A row with `symlink` holds no bytes of its own: its `checksum`, `size` and metadata are its target's." | True (declaration; see N2) |
| T1 | "A photo indexer lists a symbolic link to a file as a file, and its row is identical to its target's: same checksum, size and metadata." | True, apart from `path`, which the clause after the colon makes clear |
| T2 | "A reader that removes duplicates by checksum cannot tell a link from a copy, and can remove the file and keep the link." | True |
| Ra1 | "one file's bytes at two paths are two rows (`20261116_photo_tables.md`, decision 1)" | True: the quote matches decision 1 |
| Ra2 | "A link is the case where two such rows are one file" | Overstated. It is *a* case: a linked folder (admitted in Consequences) and a hard link are others. Not harmful |
| Ra3 | "Only the producer can tell … a reader that looks later … may find the link moved, gone, or leading elsewhere." | True |
| Ra4 | "The target as the link holds it records what was seen, and a flag is its presence. Resolving it would be a second reading of the disk, with the same problem." | True |
| Ra5 | "a store's listing and a producer that does not look have no links to report, leave the column out, and their rows still conform" | Conformance is true (measured: conform does not add absent optional columns). "Have no links" is loose: a directory-backed store can hold links it does not report. Harmless as wording, but this is the population finding 1's bind comes from |
| A1 | "A logical flag: says a path is a link, not where it leads." | True |
| A2 | "Leaving links out … a caller who listed through it would find nothing there." | True |
| A3 | "The producer's own extra column: it would pass `crt_schema_conform()`" | True: extra columns are left untouched (`crt_schema_apply` docs) |
| C1 | "A reader can tell 'no link' (a missing value) from 'not looked for' (no column)." | **False** after a bind (finding 1). Also "no link" overstates it for a linked folder (C2 narrows that) |
| C2 | "Only a link at the last component of `path` is marked. A file reached through a linked folder … has no `symlink`, and its row reads like a copy's. Marking it would mean asking every folder on the path…" | True |
| C3a | "A row with `symlink` is never itself a copy" | True |
| C3b | "but its target may be one of a real pair: with a file, a copy of it and a link to the file, removing the file leaves the link leading to nothing" | True |
| C3c | "A reader deduplicating by checksum leaves rows with `symlink` out of the copies" | True |
| C3d | "keeps any row a link leads to (resolved against the link's folder)" | True where it resolves. **Unachievable** for an absolute target with relative paths, and wrong under `..` through a linked folder (finding 2). Gives no fallback (keep every row with the link's checksum) |
| C3e | "and still does not take the rest for copies without knowing how the paths were listed" | True. For hard links, knowing the listing does not reveal them, but removing one is harmless |

### Accepted, not re-flagged

- A logical TRUE becomes "TRUE".
- NEWS is written at merge.
