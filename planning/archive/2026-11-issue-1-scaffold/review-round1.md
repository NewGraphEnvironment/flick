# Code-check review, round 1: flick `git diff bedc9a0...HEAD` (HEAD 0264e99)

## Checklist read

- **code-check.md** (38 index headings): read the full prose of all 14 H3s under `## Mechanisms`, with the table rows skipped. Also read in full: "A link to a repo-hosted artifact must be *tracked*, not merely present", "Documentation Staleness", "Bare `y`, `n`, `on`, `off`, `yes`, `no` are booleans in YAML 1.1" and "Secrets in Committed Files". 20 headings not read in full (index only).
- **code-check-r.md** (121): read "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`R CMD build` ships the `.git` FILE when you build from a worktree", "`.Rbuildignore` has no comment syntax — every line is a live regex", "`cffr::cff_create()` writes a CRAN DOI for any package that shares a name with a CRAN package", "Under `R CMD check`, tests run from a temp dir against the INSTALLED package", "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared", "Reproducibility", "pak Behavior" and "`download.file(quiet = TRUE)` never tells you the HTTP status — read it from `curl`". 112 not read (index only).
- **code-check-shell.md** (71): no shell script is in the diff, and the workflow shell lives in flows. 0 read, 71 not read (index checked).
- **code-check-spatial.md** (94): nothing spatial in the diff. 0 read, 94 not read (index checked).

## Checks run

- Built the tarball with `R CMD build` from a detached worktree, the layout where `.git` is a file. The tarball holds only DESCRIPTION, LICENSE, NAMESPACE, NEWS.md, README.md, R/, man/ (with figures), inst/CITATION and tests/. No `.git`, `planning`, `dev`, `data-raw`, `pkgdown` or `.claude`. The worktree has been removed.
- Fetched flows `r-cmd-check.yaml`, `r-pkgdown.yaml` and `r-citation-cff.yaml` at v1:
  - `deploy` is a boolean input, and the deploy step is gated on `inputs.deploy && github.event_name != 'pull_request'`.
  - The caller's `permissions: read-all` plus no job-level grant leaves the token read-only.
  - The citation recipe drops any CRAN-namesake DOI. There is no CRAN `flick` anyway (404).
  - The caller sets no concurrency group of its own, as `r-citation-cff.yaml` asks.
  - pkgdown's default `allowed-pages` covers the root pages this site produces: index, authors, LICENSE, LICENSE-text and 404. NEWS goes to `news/`, and CLAUDE.md is removed before the build.
- Compared with our conventions repository `templates/` (origin/main):
  - `R-CMD-check.yaml` is identical.
  - `make_hexsticker.R` differs only by its `# nolint` comment.
  - `pkgdown.yaml` differs only by the intended `deploy: false` and the removed `contents: write`.
- Checked CLAUDE.md (above the marker) against the repo and the issues it names:
  - The our storage package exports `trp_backend_dir`, `trp_backend_s3`, `trp_store_key` and `trp_form_photos` exist in our storage package's NAMESPACE.
  - the package-boundaries umbrella's body holds the tagline row, `ngr_s3_*` → our storage package, and the next-issue and wait-on-the-photo-storage-convention rows.
  - our detection package's names-and-boundaries issue holds the images/detections seam.
  - The GitHub About matches the tagline.
  - our conventions repository `conventions/readme.md` and `pkgdown-publishing.md` say what the comments cite them for.

## Findings

- **[severity: fragile]** CLAUDE.md, "Boundary" section: the "Storage is our storage package's" bullet and the "Interface" bullet state two things about the photo-lifecycle issue that neither its body nor our trip-reporting repo's code supports.
  - (1) "the photo-lifecycle issue's resolver, which matches photos by checksum". Our trip-reporting repo's resolver is `photo_index()` in `scripts/gis/mergin_data-harvest.R` (origin/main). It indexes and resolves by **lowercased basename** (`split(seq_along(paths), tolower(basename(paths)))`; lookup `index[[tolower(basename(ref))]]`), and an ambiguity is reported as `n_match > 1`. No checksum is computed anywhere in it, and the photo-lifecycle issue's body never mentions a checksum.
  - (2) "the photo-lifecycle issue puts the move-off-Mergin lifecycle there". The body says the lifecycle "**probably** belongs in our storage package" and that it is being filed in our trip-reporting repo "deliberately … Say the word and it moves". So nothing has put it in our storage package yet.
  - The claims are copied from the package-boundaries umbrella's row ("the photo-lifecycle issue's resolver matches photos by checksum"). Two documents agreeing here corroborate nothing, because one was written from the other.
  - Why it matters: this is the instruction text that guides flick's interface design. The sentence makes "a checksum and a path or store key are the seam" read as a match to an existing consumer, when the consumer matches by basename. The next session's boundary survey would design the seam against a resolver that does not exist.
  - Fix: say "checksum" as the seam flick intends, not as what our trip-reporting repo's resolver does today; or point at the planned resolver; or fix the package-boundaries umbrella's row as well. Write our storage package lifecycle as proposed ("the photo-lifecycle issue proposes our storage package as its home").
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Notes (not findings)

- CLAUDE.md says "flick#1 built … our conventions repository's registry row". Our conventions repository origin/main's `ecosystem.yml` has no `flick` row yet. The row exists only as an **uncommitted** edit in the worktree `<conventions worktree>` (branch `flick-ecosystem-row`, not on the remote). The sentence becomes true only once that lands. The same goes for "the tagline is written in seven places": the seventh, `ecosystem.yml`, does not exist on main yet.
- The pkgdown URL `https://newgraphenvironment.github.io/flick/` sits in DESCRIPTION `URL`, so cffr writes it into CITATION.cff `url` and into preferred-citation `url`. It also sits in `_pkgdown.yml`. Today it redirects to `www.newgraphenvironment.com/flick/` and returns 404, because deploy is off. So "Cite this repository" carries a dead link, while `inst/CITATION` takes the first URL (GitHub). The pattern is identical in our detection package (private, same 404) and follows from the accepted deploy-off decision, so it is not flagged.

Verdict: one finding (a factual claim in CLAUDE.md). The code, the build configuration, the workflows and the citation files are otherwise clean.
