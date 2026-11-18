# Review: crate#76 (`symlink` on `nge/photo_files`), round 1

Reviewed: staged diff in the crate-76 worktree (branch 76-photo-files-symlink),
`inst/extdata/schemas/nge/photo_files.yaml`, `tests/testthat/test-crt_photo.R`,
`decisions/nge/20261118_photo_files_symlink.md`, against
`decisions/nge/20261116_photo_tables.md`, `decisions/README.md`,
`tests/testthat/test-crt_registry_integrity.R` and `crt_schema_conform()`.

## Checklist read

- code-check-python.md: not read (diff touches no Python).
- code-check.md: every H3 under `## Mechanisms` read in prose (14), table rows skipped; of the
  stand-alone rules, "Bare `y`, `n`, `on`, `off`, `yes`, `no` are booleans in YAML 1.1" and
  "Documentation Staleness" from the index. Others not read (not relevant to a YAML/test/markdown diff).
- code-check-r.md: by heading, from the index: "Tests that silently do not run", "testthat counts an
  uncaught error under `error`, not `failed`", "`R CMD build` ships every top-level directory not in
  `.Rbuildignore`" (decisions/ is ignored). The rest (about 100) not read: no tool or shape in the diff.
- code-check-shell.md, code-check-spatial.md: no headings read; the diff uses none of their tools.

## Probes run (read-only)

- `test-crt_photo.R`, `test-crt_registry_integrity.R`, `test-crt_schema_meaning.R`,
  `test-crt_schema_conform.R`, `test-crt_schema_read.R`, `test-crt_schema_fingerprint.R` under
  `pkgload::load_all()` with `NOT_CRAN=true`: 0 failed, 0 errors, 0 skipped (registry).
- Mutation, in a `git archive` copy in the scratchpad: the `symlink` column removed from the schema
  turns the new test red (1 failure, the all-NA `expect_type(..., "character")` arm). The guard fires.
- `crt_schema_conform()` types an all-NA logical `symlink` to character, as the test says.
- Every file that names `photo_files` (NEWS.md, CLAUDE.md, registry CSV, photo_links.yaml, tests,
  decisions): none enumerates the full column set, so nothing now disagrees. The registry's
  `canonical_cols` is `path,checksum,size`, a subset, which the integrity test allows.
- `git diff --cached --check`: clean. `origin/main` has nothing the branch lacks.
- Public-repo text: the new text names only crate's own issues (crate#67, crate#76) and describes
  the indexer in words. No private repo, host or client name.

## Findings

- **[fragile]** inst/extdata/schemas/nge/photo_files.yaml:11-13 and :146, decisions/nge/20261118_photo_files_symlink.md:49
  — The contract says a link and its target "are one file, not two copies", and the decision's
  Consequence tells a deduplicating reader to leave rows with `symlink` out of the copies. But
  `symlink` is set only when the last component of `path` is a link. A file reached through a
  symbolically linked *directory* (a producer that follows directory links, or a caller whose listed
  root, or one of two listed roots, is itself a link to the other) has a path that is not a link, so
  `symlink` is missing, and the `'null'` text reads it as "`path` is not a symbolic link". Two such
  rows share a checksum and both read as real copies; a reader following the Consequence removes one,
  and removing it removes the only bytes, which is the exact data loss the decision's Trigger names.
  The column stands in for "this row shares its storage with another row" and covers only the
  final-component case. At minimum the `'null'` text and the Consequence should not promise more
  than the final-component case (say a path reached through a linked directory is not marked), or
  the decision should record that out of scope; whether to mark it is a contract choice for the plan
  gate, not this review.
  - **Rule:** code-check.md "A proxy is not the property"

- **[fragile]** inst/extdata/schemas/nge/photo_files.yaml:152-153 — the schema's `decisions:` list
  still names only `20261116_photo_tables.md`; the new entry, which says it covers
  `schemas/nge/photo_files.yaml`, is not referenced. `decisions/README.md` says schema YAMLs
  reference their decision entries, and `track_sessions.yaml` / `track_annotations.yaml` list a later
  follow-up decision beside the first, so a reader of the schema finds no reason for `symlink`.
  Nothing tests the reverse direction (the integrity test only checks that referenced entries
  exist), so it stays silent.
  - **Rule:** none

- **[fragile]** decisions/nge/20261118_photo_files_symlink.md:23-24 — the quotation
  "one file's bytes can sit at two paths, and both rows are kept" is attributed to
  `20261116_photo_tables.md`, decision 1, but those words are in `photo_files.yaml`'s description;
  decision 1 reads "one file's bytes at two paths are two rows". The meaning matches, but a quoted
  string in a permanent record cites a source that does not contain it. Cite the schema
  description, or quote decision 1's own words.
  - **Rule:** none

Not findings: a logical `TRUE` passed as `symlink` conforms silently to the string `"TRUE"`, but
that is how `crt_schema_apply()` treats every `string` column and predates this diff.
