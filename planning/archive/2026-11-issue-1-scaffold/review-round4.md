# Code-check round 4: flick#1 scaffold (`git diff bedc9a0...HEAD`, HEAD 160d025)

## Checklist read

- **code-check.md** (38 index headings): the prose of all 14 H3s under `## Mechanisms`
  (table rows skipped), with "A guard's scope, escape hatches, and remedies" read closely for
  its compression rule ("treat any sentence that gained a quantifier, a tense change or a
  causal link as unsupported until the source is checked") and its never-measured
  justification clause; plus "Documentation Staleness". The rest of the index was checked
  against the diff; "A link to a repo-hosted artifact must be *tracked*" was checked
  mechanically (NEWS.md, CITATION.cff, LICENSE.md are all in `git ls-files`). 23 not read in full.
- **code-check-r.md** (121): read in full "Reproducibility" (the README pin line). Every
  other index item checked against the diff; this round's fixes touch only prose (README,
  dev.R comments, CLAUDE.md), so no other R heading's tool or shape is in the changed text.
  120 not read in full.
- **code-check-shell.md** (71): none read in full; the diff has no shell code. 71 not read.
  (While probing I hit "A verification command can be shadowed by a shell function or
  alias": `diff` in this shell is a `git diff --no-index` wrapper. My comparisons were
  re-read with that in mind: it exits 0 and prints nothing on equal files, so each "same"
  below is valid.)
- **code-check-spatial.md** (94): none read; no spatial code. 94 not read.

## Clean

No issues found.

All four fixes in 160d025 now match their primary sources:

1. **README.md:19** "private until flick is proven reliable, abstract and robust". flick#1
   body: "the repo stays private until it is proven reliable, abstract and robust (owner,
   2026-11-15)". Matches. The future-tense "once it has functions they will change between
   releases" is the accepted wording (conventions.md).
2. **dev/dev.R:4-6** "written by hand from our detection package's, so they match the scaffold flick is
   modelled on, rather than from usethis::create_package()'s defaults". The files part holds:
   `.Rbuildignore`, `.gitignore`, `.lintr`, `flick.Rproj` and `tests/testthat.R` are
   identical to our detection package `origin/main` once the package name is masked, and DESCRIPTION differs
   only in name, Title, Description and URLs. "The scaffold flick is modelled on" is our detection package, per
   the package-boundaries umbrella's flick#1 row ("Modelled on our detection package's scaffold issue"). The false
   create_package() claim is gone. The new "so they match" clause is a reason no decision
   record states: task_plan's gate still gives the old, disproved reason (accepted), and
   findings.md's Errors row corrects it without giving a new one. It describes a true state
   of the files, agrees with the package-boundaries umbrella, and makes no claim about usethis. So it is unsourced
   but true, not a defect.
3. **CLAUDE.md:22-27**, the tagline list. `git grep -n -i 'organise, clean' HEAD` outside
   `planning/` finds hand-written copies at DESCRIPTION:2 (Title, title case), DESCRIPTION:11
   (Description), tests/testthat/test-flick-package.R:5, README.md:8 and CLAUDE.md:3. That is
   five in the repo. The GitHub About reads "Photos and their metadata, offline: organise,
   clean, check". The package-boundaries umbrella holds it once, at line 28 (the flick row). the conventions repository's registry pull request (open, head
   b4b29c8) adds `tagline: "Photos and their metadata, offline: organise, clean, check"` to
   `ecosystem.yml`. That makes eight hand-written places, and the list names exactly those
   eight. No other place holds it: `git grep` across every local repo's HEAD finds it nowhere
   else, our conventions repository's remote branches have it only on `flick-ecosystem-row`, and a GitHub code
   search of the org returns 0. The generated copies are CITATION.cff:10,12,21 (cffr from
   DESCRIPTION, via update-citation-cff.yaml on main), man/flick-package.Rd:7,11 (roxygen
   `"_PACKAGE"` from DESCRIPTION) and our conventions repository's README table. The table is rendered by
   `ecosystem_registry.py` from the registry's `tagline`, with the GitHub description as the
   fallback (`tagline: r.get("tagline") or gh_row.get("description")`, origin/main line 868;
   `role = cell(r.get("tagline") or ...)`, line 1005). So "regenerated from those" holds for
   all three.
4. **CLAUDE.md:45-48** (the photo_index sentence is lines 46-47), photo_index() provenance. Our trip-reporting repo origin/main (fetched):
   `git log -S photo_index` finds only `276135d5` (2026-09-04, "Fix the harvest photo
   resolver", "Fixes" the photo-manifest issue). The photo-manifest issue is the photos_resized/ manifest issue, closed.
   `git log -L` over the function shows `d9f6b023` (location project/archive/absent,
   "Relates to" the photo-lifecycle issue), `44ffe336` and `cc6d090c`, which give it today's signature,
   `photo_index(project_dir, archives = photo_archives(project_dir))`. The photo-lifecycle issue's body piece 1
   reads "teach the resolver about archives. `photo_index()` (added in the photo-manifest issue) ... should index
   configured archive roots as well". So "written for the photo-manifest issue and extended to archive roots
   by the photo-lifecycle issue's first piece" is exact. "Matches by lowercased basename today" still holds:
   `split(seq_along(paths), tolower(basename(paths)))`, and nothing has changed those lines
   since `cc6d090c`.

## Enumeration

**Rows of round 3's 44-row table whose verdict changed at HEAD:**

| round-3 row | old verdict | at HEAD |
|---|---|---|
| Tagline written in seven places (CLAUDE.md:22-25) | false, eight | **true**: the list is now eight places, all verified (above). Now at CLAUDE.md:22-27 |
| `photo_index()` is the photo-lifecycle issue's first piece (CLAUDE.md:44) | imprecise | **true**: "written for the photo-manifest issue and extended to archive roots by the photo-lifecycle issue's first piece" (276135d5; d9f6b023/44ffe336/cc6d090c; the photo-lifecycle issue body). Now at CLAUDE.md:46-47 |
| Private until a well-tested release (README.md:19) | false, our detection package's condition | **true**: flick#1's condition, verbatim in substance |
| Functions change between releases (README.md:20-21) | false for now | **accepted**: now future tense, "once it has functions" (conventions.md) |
| create_package() prompts in a non-empty directory (dev/dev.R:5-6) | false | **removed**; replaced by new claim N4 below |

Every other row keeps its verdict. Rows citing CLAUDE.md after line 22 now sit two lines
lower ("Setup steps" is CLAUDE.md:28, and the Boundary section rows are CLAUDE.md:32-50);
README and dev.R line numbers are unchanged. Row 66 (files written by hand from our detection package's) is
now verified for all of its named files, not only the three round 3 diffed.

**Restated claims the table did not cover, with verdicts:**

| # | claim | file:line | source | verdict |
|---|---|---|---|---|
| N1 | Tagline written by hand in eight places | CLAUDE.md:22 | git grep HEAD; About; the package-boundaries umbrella:28; the registry pull request's ecosystem.yml | true |
| N2 | "the opening line of this file" is one of them | CLAUDE.md:25 | CLAUDE.md:3; above-marker text is hand-kept by `/claude-md-init` | true |
| N3 | `CITATION.cff`, `man/flick-package.Rd` and our conventions repository's README table are regenerated from those | CLAUDE.md:26-27 | update-citation-cff.yaml / cffr from DESCRIPTION; roxygen `"_PACKAGE"`; ecosystem_registry.py render (lines 868, 1005) | true |
| N4 | Scaffold files hand-written from our detection package's so they match the scaffold flick is modelled on, rather than create_package()'s defaults | dev/dev.R:4-6 | our detection package origin/main file compare; the package-boundaries umbrella flick#1 row "Modelled on our detection package's scaffold issue" | true in fact; the purpose clause has no decision record (see Clean 2), not a defect |
| N5 | photo_index() written for the photo-manifest issue, extended to archive roots by the photo-lifecycle issue's first piece | CLAUDE.md:46-47 | our trip-reporting repo 276135d5 "Fixes" the photo-manifest issue; d9f6b023 "Relates to" the photo-lifecycle issue; the photo-lifecycle issue body | true |
| N6 | Private until proven reliable, abstract and robust | README.md:19 | flick#1 body | true |
| N7 | Photos arrive from camera traps, phones and online camera-trap databases, each in its own shape (pre-existing, uncovered) | README.md:10-11 | task_plan gate ("an online camera-trap database or from anywhere"); CLAUDE.md:37-38 | true (owner gate decision) |
| N8 | flick has no functions yet (pre-existing, uncovered) | README.md:11 | NAMESPACE empty; R/ holds only `"_PACKAGE"` | true |
| N9 | hexSticker draws text through showtext at showtext's own dpi (pre-existing, uncovered) | data-raw/make_hexsticker.R:28-31 | hexSticker 0.5.1 `load_font()` calls `showtext_auto()`; our conventions repository's canonical template carries the same comment | true |
| N10 | A package needing more than the inputs keeps its own workflow and says why at its top (pre-existing, uncovered) | R-CMD-check.yaml:7-9 (comment block) | our conventions repository templates/R-CMD-check.yaml (identical); ci-monitoring "R workflows live in NewGraphEnvironment/flows" | true |
| N11 | NEWS: scaffold with structure, checks, CI and citation, no functions yet (#1) (pre-existing, uncovered) | NEWS.md:3 | tree; flick#1 | true |
| N12 | Test comment: "CLAUDE.md lists them by name" | test-flick-package.R:1-2 | CLAUDE.md:22-27 | true (still holds after the list grew) |

**No restated claim in the diff now sits above (contradicts) its source.** The one
loose end is N4's purpose clause, which no decision record states but which nothing contradicts.

<worktree>/planning/active/review-round4.md
