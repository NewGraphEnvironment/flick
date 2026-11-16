# Findings — Function names, families and boundaries, and a survey of the packages flick could build on (#3)

## Issue context

**If we do it:** every flick function gets a name and a home from one agreed scheme, and each dependency is taken because it was measured against the alternatives, including writing our own. **If we never do:** the function issues start one at a time, each picking its own names, its own idea of where flick stops, and whichever image or EXIF package its author knows; fpr's photo functions move over as they are, with their hard-coded assumptions, names and dependencies.

## Problem

flick is scaffolded (#1) and has no functions. Nothing says how its functions are named or grouped, where flick stops and its neighbours start, or how candidate packages are chosen. These three are settled before any function is written.

flick is a full refactor, not a port (owner, 2026-11-15). What the code below does is the specification of the jobs flick must cover; how it does them is not carried over. Each job is redesigned to be abstract (no fixed project, folder layout, view list or camera), robust (it says what it could not do instead of failing silently or guessing) and flexible (arguments with defaults where the old code hard-coded a value), and is tested against the cases that broke the old code.

The jobs, as the existing code shows them:

- **fpr's photo functions.** Of the `fpr_photo_*` functions fpr exports, 12 are in use, and their jobs are flick's: eight are called directly (`pull_by_str`, `qa`, `qa_df`, `qa_missing_all`, `remove_dupes`, `rename`, `resize_batch`, `resize_convert`) and four are referenced only by name (`amalg_cv`, `document_all`, `folders`, `paths_to_copy`). The rest are unused. Required views and tile count, fixed in fpr, are an example of what becomes an argument.
- **Photo matching in field-data scripts.** Scripts that match a form's photo references to the files on disk do it by lowercased file name, which a resized copy sharing an original's name defeats. A checksum is what separates them.

## Proposed Solution

### 1. Names and families

- **Prefix `flk_`**, word order `flk_<family>_<detail>`, unless this issue finds a reason not to.
- **Families** follow what happens to a set of photos. Candidates to settle at the plan gate: index (read files and their metadata into rows), check (missing views, duplicates, unreadable files), organise (rename, sort into folders), derive (resized and converted copies), and document (sheets and amalgamated images for reports). Each gets a name stem, a `reference:` section in `_pkgdown.yml`, and a place in an `flk_families` vector that a test holds every export to.
- **Every inherited job is mapped** to the family and the redesigned function that covers it, or to a reason flick does not do it, together with what the old code got wrong or assumed.

### 2. The boundary: one subject

flick works on photos already on disk and their metadata, and nothing else.

- **In:** files on disk. Fetching them is bag's, whatever the source: a camera card, a phone, an online camera-trap database.
- **Storage is not flick's.** Where originals and resized copies live, and the store that holds them, belong to a separate package; flick holds no store.
- **Interface:** rows for a photo table registered in crate (record id, site, view, path, checksum, time, GPS, size), keyed by checksum plus path or store key. Decide what flick needs that schema to carry before it is registered.
- **Out:** rows, files written where the caller says, and checks that report what is wrong. Never formatted tables or report prose.
- **Detections:** a package that models detections takes the records made from camera images; the images and their metadata stay flick's.
- Check the neighbouring packages for anything flick would repeat or contradict.

### 3. The dependency survey: use, wrap, or build our own

Measure each candidate for activity (commits by people, releases, how quickly issues get answered, whether the repo is the package's real home, reverse dependencies), build quality (CRAN check results across platforms, tests, system dependencies, breaking changes) and licence. Write the rule that bars a candidate before reading the measurements, and keep the measuring script in `data-raw/` so the survey can be run again.

Candidates, as a start:

- **Metadata:** exifr (reads through ExifTool, which needs Perl), exiftoolr, and reading EXIF ourselves.
- **Images:** magick (ImageMagick as a system dependency) and its alternatives for resizing and converting.
- **Checksums:** digest, openssl.
- **Camera-trap media:** camtrapdp and the Camtrap DP media table, where flick's rows and a camera-trap package's could share a shape.
- **Ours:** crate, bag.

**Output:** `research/boundary.md` and `research/dependencies.md` (with `research/README.md`), the naming and boundary decisions above the marker in `CLAUDE.md`, and one function issue per family, each saying what it waits on. Settled at this issue's plan gate.

Relates to #1

## Errors Encountered

| Error | Resolution |
|-------|------------|
