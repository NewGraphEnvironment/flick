# Review: crate#76 `photo_files.symlink`, round 2

Worktree: /Users/airvine/Projects/repo/crate-76, staged diff (`git diff --cached`), 2026-11-18.

## Checklist read

- code-check-python.md: index only. Nothing in the diff is Python, so no section applies.
- code-check-r.md: read by heading. Read "Tests that silently do not run", "A `skip_if_not()` skips only its own `test_that()` block" and "Under `R CMD check`, tests run from a temp dir against the INSTALLED package". The rest were not read (about 150 headings), because they name tools and shapes this diff does not use.
- code-check-shell.md: read by heading. The diff has no shell, so no headings were read.
- code-check-spatial.md: read by heading. The diff has no spatial code, so no headings were read.
- code-check.md: read the prose of every H3 under `## Mechanisms`, skipping the `|` table rows. These are: A guard that fails toward pass, A fixture that cannot reach the failure mode, A proxy is not the property, Verification that reads its own output, A guard's scope, escape hatches, and remedies, A fix lands in one of two callers that share a harness, Restore the bug and prove the guard fires, A shared working tree, A wrapper's exit is not the work, Zero-length/empty/unset, The probe is broken before the world is, Written data outlives the fix, Serialization loses meaning silently, and One fact derived twice. No headings under "Rules that stand alone" were read; none applies.

## What I checked

- The tests pass. I loaded the package with `load_all` and set `NOT_CRAN=true`. `test-crt_photo.R` had 0 failures and no error. `test-crt_registry_integrity.R` had 0 failures, no error and 0 skips. That includes "decision entries referenced by a schema exist", so the new `decisions:` entry resolves.
- The guard fires. With an undeclared column, `crt_schema_conform()` passes `foo = NA` through as logical. So the test's second assertion (`x$symlink <- NA`, then expecting character) goes red when the schema does not declare `symlink`.
- Fix (2) is done: the new note is listed in the schema's `decisions:` and the file exists.
- Fix (3) is done: the Rationale bullet now cites decision 1 for "one file's bytes at two paths are two rows". That matches decision 1 of `20261116_photo_tables.md`.
- Public-repo check: the text names only crate's own issues (#76, #67). It names no private repo, host or client.

## Findings

- **[fragile]** inst/extdata/schemas/nge/photo_files.yaml:146-147 (the `symlink` notes, rewritten in round 1). The sentence "a row with `symlink` and a row without it that share a checksum may be one file at two paths, and are never two copies" is false whenever the link points at some file other than the unmarked row.
  - Probe: `site_1/A.jpg`, `cp` to `site_3/B.jpg`, and `site_2/L.jpg -> ../site_1/A.jpg` all give the same SHA-256.
  - Rows L (with `symlink`) and B (without) share a checksum, but they are not one file: L leads to A. A and B are two copies, so L and B are two copies of those bytes. This also holds when A lies outside the listed folder, so A has no row of its own.
  - A reader who trusts "never two copies" takes B to be L's target. The YAML description's sentence "a link and its target are one file" is correct. The notes widen it to "any link row and any unmarked row with its checksum".
  - Wording that is true: a row with `symlink` is never itself a copy, because it has no bytes. Its target may be a copy of another row, and only resolving `symlink` against the link's folder says which row it names.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (that section's paragraph on executing every claim a diff makes, including a universal quantifier).

- **[fragile]** decisions/nge/20261118_photo_files_symlink.md:52-53 (Consequences). The remedy "A reader deduplicating by checksum leaves rows with `symlink` out of the copies" does not prevent the failure the note's own Trigger names: "can remove the file and keep the link".
  - Same probe: rows L (with `symlink`, leading to A), A and B. The reader leaves L out and sees A and B as two copies. If it removes A, which is a legitimate pick between two copies, L dangles (`cat site_2/L.jpg` gives "No such file or directory").
  - Leaving link rows out is necessary but not enough. A reader that removes duplicates must also keep any row that a `symlink` leads to. Finding that row means resolving the unresolved target against the link's folder, and the note does not say this.
  - flick reports duplicates and does not delete them, so flick itself is not exposed. But the note is the schema's contract for every reader of `photo_files`.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (run the remedy yourself, for every input the clause can receive).

No other defects. Hard links are another way for two unmarked rows to be one file, besides linked folders. Removing one hard-linked path loses no bytes, so the text's wording, which names only linked folders, causes no data loss. It is not a finding.
