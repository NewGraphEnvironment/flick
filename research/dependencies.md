# The packages flick could build on: use, wrap or build

**Verified:** 2026-11-26 · **Issues:** #3; it feeds the five family issues, #4 settled
the metadata readers, #7 the image package and #8 placing photos in one image · **Produced by:**
`data-raw/dependencies_measure.R` over `data-raw/dependencies_candidates.csv`, which writes
`dependencies.csv`; the tables below are written from that file by
`data-raw/dependencies_tables.py`; the rule is `data-raw/dependencies_rule.R` · **Log:**
`data-raw/logs/dependencies_measure/20261116_*`; for the metadata readers,
`data-raw/exif_compare-fixtures.R` (log: `data-raw/logs/exif_compare/20261116_*`) ·
**Status:** settled. The image verdict was confirmed by `derive` (#7) and `sheet` (#8) on
the fixture files.

## What was decided

flick takes **digest** for checksums, **fs** for paths and files, **tibble** and **dplyr**
for the rows it returns, **chk** for argument checks, **cli** for conditions a caller can
catch, and our own **crate** for the photo tables, registered in crate 0.17.0. Installing
crate already installs the other six, so none of them adds anything to what a user installs.

For changing images it uses **magick**, in Suggests (#7): resizing, converting and turning
were tested on the fixture files, JPEG, PNG and HEIC, and only callers who change images need
ImageMagick. For reading metadata it reads JPEG
itself, in base R, and wraps **exiftoolr** behind its own function for every other format and
for removing metadata. exif was tried first on the `index` family's fixture files (#4) and
misread them (Metadata, below). dplyr is not imported yet: no function so far joins or groups.

flick takes nothing for camera-trap data. Its rows can fill a Camtrap DP media table
(`research/boundary.md`), and a caller who wants a data package hands them to camtrapdp.

The rule bars 3 of the 30 packages measured from being used directly: exifr, exiftoolr and
camtrapR. No clause went untested on any row. Each package marked "use" passed every clause.

## The three verdicts

- **Use:** flick calls it directly and lists it in `Imports`.
- **Wrap:** flick's own function is the interface, and the package is one backend behind it,
  in `Suggests`. A caller without the package is told what to install, by name.
- **Build:** we write it, on base R.

This survey measures maintenance, build quality and licence. It does not open a photo. So
each verdict for reading metadata and for changing images waited for the family issue that
reads real photos to confirm or replace it, with a test on fixture files: #4 did for metadata,
#7 for changing images.

## The rule

The rule's clauses were written at #3's plan gate. Three were then amended, before the first
measuring run: a review of the plan read what two candidates say they need (`Perl`) and
found the rule had no word for it, so the clause the gate had stated in advance (a package
that needs ExifTool can be wrapped, not imported) would not have fired. `Perl` was added, the
public-source clause was made to read a repository's visibility, and an unread fix-by date
was made untested. What each candidate states it needs was then read for all 30. The rule
file last changed for a clause in the commit before the one that first adds
`dependencies.csv`; one later change (`Perl5` counts as Perl) moved no cell. A candidate is
ruled out of *use* by any one of:

- no public source, no stated licence, or a licence that bars redistribution or commercial use;
- archived, or the repository measured is a fork or mirror and not the package's home;
- a CRAN check ERROR or FAILURE on any platform, where CRAN has also asked for a fix by a date;
- no commit by a person in 12 months and no CRAN publication in 24;
- something the user installs apart from R packages, which makes it wrap at most;
- not on CRAN, unless it is our own: an import from outside CRAN needs `Remotes:` and bars
  flick from CRAN later.

`data-raw/dependencies_rule.R` applies the clauses to every candidate, so the "ruled out of
use by" column in each table is the rule and not a judgement. A clause that could not be
tested from what was read is listed as untested, and is not a pass.

<!-- table: clauses -->
| clause | candidates | which |
|---|---|---|
| needs a separate install | 3 | exifr, exiftoolr, camtrapR |
| unmaintained | 1 | exifr |
| **any clause** | **3 of 30** | |
| a clause that could not be tested | 0 |  |
<!-- end table -->

How the clauses are applied:

- **A check error counts only with a fix-by date.** CRAN's package database carries a
  `Deadline` for a package whose maintainer has been asked to fix check problems by a date.
  The measuring log counts them: on the day, 116 of CRAN's 25,784 packages had one. Five
  candidates had an ERROR on at least one platform and no date (dplyr, purrr, stringr, rlang,
  cli), and an ERROR alone would have barred all five. A date is not the same thing as an
  error that persists: 68 of the 116 had an ERROR or FAILURE, 48 had neither, and 555
  packages had an ERROR or FAILURE with no date. The tables show a date wherever there is
  one. No candidate has one.
- **"Something the user installs apart from R packages"** is matched by name: Perl, ExifTool,
  Python, JAGS, or a package that brings Stan or JAGS, as a whole word in a requirement that
  is not marked optional, in the candidate's own requirements or in those of a package it
  installs. Perl is on the list because Windows does not come with it.
- **A repository that is not public is no public source**, whatever the reader's access. Every
  repository read here is public.
- **The licence clause reads the licence's name.** Eight candidates are under the GPL or LGPL
  (exifr, exiftoolr, jpeg, png, imager, OpenImageR, digest, camtrapR). The rule does not bar
  them: flick's own code stays MIT, and crate, which is MIT, already imports digest.
- **A fork counts only where CRAN does not name it as the home.** CRAN names a fork for
  imager.

What the rule has no word for. A requirement that matches none of the names above passes in
silence, so the rule's check lists every such item after each run, and each is classed here:

- **Libraries that CRAN's Windows and macOS binaries carry**, and that a Linux install from
  source needs from the system: libcurl, libuv, libjpeg, libpng, libtiff, fftw3, zlib,
  libxml2, libjq, OpenSSL, GEOS, PROJ, sqlite3, udunits-2, TBB, Abseil, V8, libarmadillo,
  BLAS, LAPACK and ARPACK. ImageMagick and GDAL are of this kind too, and are named in the
  tables beside the packages that need them. None bars a candidate.
- **Tools for building from source:** GNU make, cmake, gfortran, a C++17 compiler. Not a
  separate install for a user of binaries.
- **zoneinfo:** comes with the operating system, or with R on Windows.
- **pandoc, and a clipboard tool on Linux** (xclip, xsel or wl-clipboard): real separate
  installs, each needed by one function of a package that a candidate installs (rendering
  documents; copying to the clipboard). flick calls neither. Of the packages marked "use",
  only crate brings the clipboard requirement, through a package it uses to read files.
- **X11:** imager needs it; imager is not taken.

One requirement marked optional was left out of the clause: R2camtrapdp's Python, needed by
one function.

## Metadata

What flick needs: for each file, when it was taken and with what offset from UTC, where
(GPS), by which camera, its orientation and its pixel size; and a way to write a copy with
the metadata removed. Photos arrive as JPEG, and from phones often as HEIC.

<!-- table: metadata -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| exifr | 0.3.2, 2021-03-20; OK 13 | 15,579; 1 | GPL-2 | 0 (0) | 3; 85.8% | none opened | 15; Perl | unmaintained; needs Perl | not taken |
| exiftoolr | 0.2.10, 2026-10-28; OK 13 | 15,023; 1 | GPL-2 | 3 (1) | 0; none published | 3 of 3; 0.8 d | 6; Perl | needs Perl | wrap, for what flick does not read |
| exif | 0.1.1, 2025-11-30; OK 13 | 3,249; 0 | BSD_2_clause + file LICENSE | 2 (1) | 2; none published | none opened | 1; compiled | nothing | not taken: misreads the fixture files |
| build our own | | | | | | | | | build, for JPEG |
<!-- end table -->

- **exif** passes every clause: it installs one other package, is compiled, and states no
  system requirement. It is small in every sense: 3,249 downloads in a year, no package on
  CRAN that needs it, one author, two test files, no NEWS file. It reads JPEG only and writes
  nothing. Not taken, measured on the fixture files (2026-11-16, exif 0.1.1, #4):
  - it returns no offset from UTC, because its parser has no field for one;
  - it gives a missing position as 0, 0, on 2 of the 5 files it read;
  - its pixel size is the EXIF tag's, so a resized copy reads as its original's 32 x 24, not
    its own 16 x 12, and a file with no size tag reads 0 x 0, on 4 of 5;
  - it stops the whole vector at the first file it cannot parse, and a valid JPEG with no
    EXIF block is one, so one such file loses every row.

  It read the time correctly on all 5.
- **exiftoolr** reads and writes through ExifTool, a Perl program. That makes it a backend,
  not an import. All three outside issues were answered, in a median of under a day. Through
  it flick reads PNG, TIFF, HEIC, AVIF and video, tested on a PNG and a HEIC fixture with
  ExifTool 13.55; its Composite GPS tags carry the hemisphere's sign.
- **exifr** is what the old photo functions use. No commit by a person in 12 months, last
  CRAN release in 2021, and it needs Perl.
- **Build our own:** the tags above sit in one block of a JPEG, in a format that has not
  changed in decades, so a reader for JPEG is small enough to hold and test. HEIC is not: the
  block sits inside a container that needs a parser of its own. Base R has no function for
  either. Built for JPEG in #4, about 200 lines: it walks the segments by length, reads the
  pixel size from the image frame, and reads the tags in both byte orders. The fixture files
  are tagged by ExifTool, so the reader is checked against an independent writer.

## Images

What flick needs: write a resized or converted copy that keeps its shape, rotate, and place
several photos in one image.

<!-- table: images -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| magick | 2.9.1, 2026-02-28; OK 13 | 2,211,286; 102 | MIT + file LICENSE | 12 (2) | 2; 68.4% | 9 of 14; 0 d | 3; compiled, ImageMagick | nothing | use |
| jpeg | 0.1-11, 2025-03-21; OK 11, WARNING 2 | 2,110,585; 72 | GPL-2 or GPL-3 | 0 (0) | 1; none published | 4 of 4; 0.4 d | 0; compiled | nothing | not taken |
| png | 0.1-9, 2026-03-15; OK 13 | 4,849,603; 177 | GPL-2 or GPL-3 | 8 (2) | 0; none published | 2 of 3; 1.3 d | 0; compiled | nothing | not taken |
| fastpng | 0.1.9, 2026-07-18; OK 13 | 3,924; 0 | MIT + file LICENSE | 2 (1) | 10; none published | 0 of 1 | 1; compiled | nothing | not taken |
| imager | 1.0.8, 2025-12-23; OK 11, NOTE 2 | 107,005; 30 | LGPL-3 | 27 (3); 0 sweep, 5 bot | 6; none published | 6 of 8; 3.7 d | 20; compiled | nothing | not taken |
| OpenImageR | 1.3.0, 2023-07-08; OK 8, NOTE 5 | 44,836; 7 | GPL-3 | 65 (1) | 67; 82.5% | none opened | 34; compiled | nothing | not taken |
| build our own | | | | | | | | | not taken |
<!-- end table -->

- **magick** does all four, measured in #7 (magick 2.9.0, ImageMagick 6.9.13) and, for placing
  several photos in one image, in #8 (magick 2.9.1): it reads a
  photo from its bytes, applies the EXIF orientation (`image_orient()`, which sets it to 1),
  and writes the same bytes from run to run but for a PNG's `tIME` chunk
  (`research/exiftool.md`, "Writing"). It ignores a HEIC's EXIF orientation, as a HEIF
  decoder should, and drops metadata in some conversions, which flick carries back. 102 CRAN
  packages need it; 9 of 14 outside issues answered. It
  needs ImageMagick, which CRAN's Windows and macOS binaries carry and a Linux install from
  source needs from the system. For a sheet (#8) it fits each photo into a panel
  (`image_resize()`), centres it on a background (`image_extent()`) and appends the panels
  into a grid (`image_append()`); the joined image keeps the first photo's EXIF (its time,
  position and camera, measured on the fixtures), so flick removes it with `image_strip()`.
- **jpeg, png, fastpng** read and write one format each as arrays. Resizing would be ours to
  write, well and for every format, which is not small.
- **imager** installs 20 packages and needs X11. **OpenImageR** installs 34 and was last
  published in 2023.
- **Build our own:** base R has no function that resamples an image. Not taken.

## Checksums

What flick needs: the SHA-256 of a file's bytes as 64 lower-case hex characters, the same
string crate's receipts hold.

<!-- table: checksums -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| digest | 0.6.39, 2025-11-19; OK 13 | 14,675,536; 441 | GPL (>= 2) | 20 (4) | 14; 99.8% | 1 of 1; 0 d | 0; compiled | nothing | use |
| openssl | 2.5.0, 2026-11-02; OK 13 | 11,832,896; 115 | MIT + file LICENSE | 22 (2) | 27; 82.3% | 9 of 10; 0 d | 2; compiled | nothing | not taken |
| secretbase | 1.3.1, 2026-09-25; OK 13 | 200,147; 9 | MIT + file LICENSE | 45 (2) | 1; 98.8% | none opened | 0; compiled | nothing | not taken |
| build our own | | | | | | | | | later: `tools::sha256sum()`, once flick requires R 4.5 |
<!-- end table -->

- **digest** is what crate uses for exactly this (`digest::digest(path, algo = "sha256",
  file = TRUE)`), so flick's checksum equals a receipt's by construction, and taking crate
  already installs it. It installs nothing else.
- **Base R** has `tools::sha256sum()` from R 4.5.0. flick supports R 4.1 and up, so it is not
  taken now. It gives the same string, so it can replace digest later without changing a
  stored checksum.
- **openssl** and **secretbase** pass every clause; neither is needed beside digest.
- `data-raw/dependencies_checksums.R` compares base R, digest, openssl, secretbase and
  `cli::hash_file_sha256()` on a png and on 50 MB of seeded bytes: all five give the same 64
  lower-case hex characters (its log is beside the measuring log).

## Camera-trap media

What flick needs: nothing yet. Its rows are files and what is known about them; a camera-trap
data package adds deployments and observations, which are not flick's.

<!-- table: camera-trap media -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| camtrapdp | 0.6.1, 2026-10-23; OK 13 | 6,355; 1 | MIT + file LICENSE | 99 (5) | 26; 100% | 5 of 8; 0.2 d | 65; nothing more | nothing | not taken: a caller's choice |
| frictionless | 2.0.1, 2026-10-29; OK 13 | 12,499; 2 | MIT + file LICENSE | 499 (4); 0 sweep, 4 bot | 24; 100% | 2 of 2; 0.2 d | 35; nothing more | nothing | not taken |
| camtrapR | 3.1.0, 2026-07-28; OK 13 | 17,575; 0 | GPL (>= 2) | 47 (1) | 27; 67.3% | 4 of 7; 27 d | 94; ExifTool, GDAL | needs ExifTool | not taken |
| R2camtrapdp | 2.0.0, 2026-06-29; OK 13 | 1,349; 0 | MIT + file LICENSE | 122 (3) | 3; none published | 1 of 2; 53 d | 44; nothing more | nothing | not taken |
| build our own | | | | | | | | | not needed yet |
<!-- end table -->

- **camtrapdp** and **frictionless** pass every clause and are well tested (100% coverage
  published for both). camtrapdp installs 65 packages. A caller who wants a data package
  uses them on flick's rows.
- **camtrapR** needs ExifTool. **R2camtrapdp** converts one data format to another.
- **Build our own:** a map from flick's columns to the media table's, if a family needs it.

## Files

What flick needs: list files under a directory, build paths, copy without overwriting, make
directories.

<!-- table: files -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| fs | 2.1.0, 2026-04-18; OK 13 | 18,831,624; 328 | MIT + file LICENSE | 16 (1); 0 sweep, 1 bot | 23; 83.8% | 13 of 24; 1.7 d | 0; compiled | nothing | use |
| build our own | | | | | | | | | not taken |
<!-- end table -->

- **fs** installs nothing else, 328 CRAN packages need it, and it is what our other packages
  use. **Build our own** on base R is possible and gains nothing: base R's file functions
  return `FALSE` where fs raises an error.

## Rows

What flick needs: return rows, join a form's columns to them, group and count.

<!-- table: rows -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| dplyr | 1.2.1, 2026-04-03; OK 6, NOTE 4, ERROR 3 | 21,448,066; 5108 | MIT + file LICENSE | 46 (7) | 86; 91.8% | 29 of 47; 0.4 d | 14; compiled | nothing | use |
| tibble | 3.3.1, 2026-01-11; OK 8, NOTE 5 | 22,391,757; 2564 | MIT + file LICENSE | 121 (3); 0 sweep, 4 bot | 46; 82.9% | 10 of 17; 0.3 d | 9; compiled | nothing | use |
| tidyr | 1.3.2, 2025-12-19; OK 13 | 15,179,346; 2526 | MIT + file LICENSE | 11 (4) | 32; 99% | 18 of 44; 1.5 d | 19; compiled | nothing | use when a function needs it |
| purrr | 1.2.2, 2026-04-10; OK 12, ERROR 1 | 16,007,538; 2148 | MIT + file LICENSE | 38 (12) | 57; 94% | 27 of 33; 15.4 d | 6; compiled | nothing | use when a function needs it |
| stringr | 1.6.0, 2025-11-04; OK 12, ERROR 1 | 15,107,669; 2275 | MIT + file LICENSE | 10 (8) | 31; 99.7% | 9 of 25; 99.2 d | 7; nothing more | nothing | use when a function needs it |
| janitor | 2.2.1, 2024-12-22; OK 8, NOTE 5 | 3,084,938; 154 | MIT + file LICENSE | 0 (0) | 27; 100% | 4 of 6; 0.2 d | 24; nothing more | nothing | not taken |
| lubridate | 1.9.5, 2026-02-04; OK 8, NOTE 5 | 8,642,356; 864 | MIT + file LICENSE | 12 (5) | 36; 81.5% | 16 of 39; 44.8 d | 3; compiled | nothing | not taken |
| build our own | | | | | | | | | not taken |
<!-- end table -->

- **tibble** and **dplyr** come with crate. flick returns tibbles and uses dplyr where a
  function joins or groups.
- **tidyr, purrr, stringr** also come with crate, and each is taken by the first function
  that needs it, not before: an unused import is a check NOTE.
- **janitor** installs 24 packages for the two functions the old code calls, both of which
  tidy names (`clean_names()`, `make_clean_names()`), and had no commit by a person in 12
  months. **lubridate** is not needed to read a camera's time stamp with a
  stated zone, which base R does.

## Checks and messages

What flick needs: refuse a bad argument with a message that names it, and raise errors and
warnings a caller can catch, where the old code printed an alert.

<!-- table: checks and messages -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| chk | 0.11.0, 2026-09-03; OK 13 | 227,112; 31 | MIT + file LICENSE | 156 (3); 0 sweep, 33 bot | 80; 97.7% | 1 of 1; 0.1 d | 3; nothing more | nothing | use |
| checkmate | 2.3.4, 2026-02-03; OK 13 | 9,366,921; 592 | BSD_3_clause + file LICENSE | 1 (1) | 65; 97.1% | 4 of 10; 6.5 d | 1; compiled | nothing | not taken |
| rlang | 1.3.0, 2026-07-05; OK 4, NOTE 7, ERROR 2 | 29,811,915; 4063 | MIT + file LICENSE | 215 (11); 0 sweep, 1 bot | 83; 84.9% | 15 of 24; 0.6 d | 0; compiled | nothing | not imported by name |
| cli | 3.6.6, 2026-04-09; OK 11, ERROR 2 | 25,563,802; 1864 | MIT + file LICENSE | 83 (15) | 80; 73.5% | 26 of 44; 0.7 d | 0; compiled | nothing | use |
| build our own | | | | | | | | | not taken |
<!-- end table -->

- **chk** is what crate uses for argument checks. **cli** raises classed conditions
  (`cli_abort()`, `cli_warn()`), and installs nothing else.
- **rlang** comes with tibble and dplyr and is not imported by name unless a function needs it.
  **checkmate** does what chk does.

## Our own

<!-- table: our own -->
| package | CRAN: version, published; checks | downloads in a year; CRAN packages that need it | licence | commits by people (authors) in 12 months | test files; coverage | outside issues and pull requests answered; median days | packages it installs; what else it needs | ruled out of use by | verdict |
|---|---|---|---|---|---|---|---|---|---|
| crate | not on CRAN | not on r-universe | MIT + file LICENSE | 260 (1); 0 sweep, 16 bot | 26; none published | none opened | 35; nothing more | nothing | use (>= 0.21.0, for `photo_files`' `symlink`, #11) |
| bag | not on CRAN | not on r-universe | MIT + file LICENSE | 110 (2); 0 sweep, 12 bot | 17; none published | none opened | 95; GDAL | nothing | not a dependency |
<!-- end table -->

- **crate** holds table schemas, and holds the photo tables from 0.17.0 (`photo_files`,
  `photo_links`). It is not on CRAN, so flick lists it under `Remotes:`. It moves fast: 17
  releases, one with a breaking change to what `crt_receipt_write()` returns. flick requires
  `crate (>= 0.17.0)` and leaves the remote unpinned, since two packages pinning one remote
  at different tags cannot both be installed.
- **bag** fetches files to disk. flick reads what it wrote and does not call it.

## Breaking changes, read by hand

For each of the 13 packages whose verdict starts "use" or "wrap", the NEWS or ChangeLog was
read on 2026-11-16 from its repository's default branch: the whole file was searched for
"breaking", and each line found was read. The versions below are the ones a maintainer marked;
a change nobody called breaking is not in this list. One line found was not a breaking change
(cli 2.1.0, about a non-breaking space) and is left out.

- **exif:** has no NEWS file.
- **exiftoolr** (124 lines) and **digest** (a ChangeLog of 1,653 lines): no line says it.
- **magick:** 1.3 and 1.6 (what `image_compare()` returns; the scale of a `fuzz` argument).
  Neither touches resizing, converting, rotating or appending.
- **fs:** 1.1.0, 1.2.0 and 1.3.0, the last renaming `recursive` to `recurse`. None since.
- **tibble:** 1.1, 2.0.0, 3.0.0, 3.1.7 and 3.2.0. 3.0.0 made subsetting and assigning into a
  tibble stricter, which is the kind of change flick's callers would meet in its rows.
- **dplyr:** eight releases from 0.5.0 to 1.2.0, the latest stopping `if_else()` taking an
  array as its condition.
- **cli:** 3.1.0 and 3.2.0.
- **tidyr:** 0.7.0, 1.0.0, 1.2.0 and 1.3.0; 0.8.0 has the heading and says none is deliberate.
- **purrr:** 0.2.3, 0.3.0, 1.0.0 and 1.2.0.
- **stringr:** 1.5.0 and 1.6.0, the latter changing what a replacement function receives in
  `str_replace_all()`.
- **chk:** 0.11.0, which requires R 4.1 and tightens `check_data()` and `check_values()`.
- **crate:** 0.16.0, above.

## What differs from the scripts this survey was adapted from

The six scripts were adapted from a sibling package of ours, which ran the first survey of
this kind. The main differences, besides the candidate list, the verdicts and the roles (the
list is a summary):

- the CRAN clause, and the two columns it reads (`cran_deadline_read`, `cran_deadline`);
- `Perl` as an install word;
- the public-source clause reads the repository's visibility;
- the rule's check builds its "on CRAN with no repository" row when no candidate is one, and
  lists the requirements the rule has no word for;
- the table script stops when the CSV's roles and its tables differ, or when a repository
  that is not public was read;
- the forced-failure check names three of this survey's candidates and a group of three that
  share an owner, holds each failed read to its own cells of the tables, and holds every
  other cell to what it read when nothing failed;
- the table script refuses another CSV unless it is only printing rows;
- a row's owner, for telling whether all of an owner's repositories were read, is taken from
  both the name GitHub answers with and the name as given;
- `data-raw/dependencies_checksums.R` is new.

Three of these are defects in the scripts as copied, so the copy they came from has them too.

## How to measure again

From the repository root, with a GitHub token in the environment and nothing else installed
beyond gh, httr2 and jsonlite:

```sh
TZ=UTC Rscript data-raw/dependencies_measure.R      # needs the network; writes the CSV and a log
Rscript data-raw/dependencies_rule_check.R          # offline
python3 data-raw/dependencies_rule_mutate.py        # offline
TZ=UTC Rscript data-raw/dependencies_fail_check.R   # needs the network
python3 data-raw/dependencies_tables.py             # rewrites the tables in this file
TZ=UTC Rscript data-raw/dependencies_checksums.R    # offline; needs the four packages it compares
```

A candidate is a row in `data-raw/dependencies_candidates.csv`; a verdict is a line in
`data-raw/dependencies_tables.py`, which refuses a "use" for a candidate the rule bars or
could not fully test.
