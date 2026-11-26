# Where flick stops: its boundary, and where each inherited job goes

**Verified:** 2026-11-26 · **Issues:** #3, #4 for the photo tables, #5 for the checks, #11 for links, #6 for organise, #7 for derive, #8 for sheet · **Produced by:** each package's `NAMESPACE` on its
default branch, read through the GitHub API; the tool rows of our package registry; fpr's
photo functions at `b2806d6`, and `data-raw/callers_count.py` for who calls them (log:
`data-raw/logs/callers_count/20261116_*`) ·
**Status:** settled at #3's plan gate, and by the owner's answer of 2026-11-16 on duplicates.

## One subject

flick works on photos already on disk and their metadata, and nothing else.

- **In: files on disk.** Fetching them is bag's, whatever the source: a camera card, a phone,
  an online camera-trap database. flick never touches the network.
- **Storage is not flick's.** Where originals and resized copies live, and the store that
  holds them, belong to a separate package. flick holds no store.
- **Interface: rows for crate's photo tables**, `photo_files` and `photo_links`, registered in
  crate 0.17.0 (NewGraphEnvironment/crate#67). "The photo tables", below, is what they carry.
- **Out:** rows, files written where the caller says, and checks that report what is wrong.
  Never a formatted table or report prose.
- **Detections:** a package that models detections takes the records made from camera
  images. The images and their metadata stay flick's.

## Every tool, checked for what flick would repeat

Our package registry lists 31 tools: 26 public and 5 private, flick among the private ones.
Each one's exports were matched against the words of flick's subject (photo, image, exif,
metadata, resize, checksum, md5, sha, hash, camera, media, rename, duplicate, thumbnail, jpg,
png, file, folder, directory) and every hit was read. Three private repositories that are not
tools were added because they hold photo code.

| tool | exports | relation to flick |
|---|---|---|
| fpr | 85 | its 22 `fpr_photo_*` functions hold the jobs flick covers; the map is below. fpr keeps fish passage |
| bag | 14 | fetches to disk; flick reads what it wrote. No photo export |
| crate | 15 | will hold the photo-table schema; flick writes rows to that shape. Its receipts already carry a SHA-256 for each file part |
| ngr | 46 | no overlap: its file helpers (copy if missing, find what is missing from a directory, rename files containing some text) are general, not about photos, and ngr is retiring |
| fly | 12 | no overlap: `fly_camera_patb` is a camera model for air photo footprints, not a file on disk |
| knowledge | 70 | no overlap: `knw_walk_md5` matched on its letters and is a walk down a stream network |
| link, wet, gq | 70, 60, 37 | no overlap: each matched on a part of a word (`files`, `shape`, `share`) |
| fresh, flooded, drift, cd, mc, xciter, cred, breaks, diggs | 50, 18, 33, 25, 19, 10, 26, 1, 1 | no overlap: no export matched |
| floodplains, stacs, flows | not packages | no overlap |
| five dormant tools | 15 between the two that are packages | no overlap: no export matched |

The private ones, in words:

- **The package that holds the store** has one function that takes a form's photo columns
  and a listing of files (`path`, and optionally `size` and `checksum`) and reports both
  directions: references with no file, and files nothing refers to. flick does not repeat
  it. flick's index rows are that listing, so they carry `path`, `size` and `checksum` under
  those names.
- **A field-reporting package** has one function that removes all metadata from a photo
  through ExifTool. That job is flick's: `flk_derive_strip()` (#7) does it on a copy, and the
  old function is to become a forwarder to it. The old one ran `-all=` on the photo itself,
  overwriting it by default; removed the orientation too, so a portrait showed on its side;
  passed the path to the shell unquoted; and checked nothing it removed. Tests: the photo is
  untouched; the orientation stays; a location held only in XMP is removed and read back.
- **Field-data scripts** index every image under a project by lowercased file name and
  resolve a form's reference against that index. A name with more than one path is recorded
  as ambiguous. This is the matching job, mapped below.
- **The detection-modelling package** has no functions yet; it takes records, not images.
- **The table-rendering package** is not yet a package. flick hands it nothing: flick
  returns rows, and whoever renders them calls the renderer.
- **Two more private tools** (one for scraping, one dormant): no overlap.

## What flick would contradict

The walk above finds what flick would repeat. Three places where a neighbour already says
something flick's rows must agree with:

- **Which checksum.** flick's rows carry SHA-256. The package that holds the store passes a
  source's own checksum through its file listing, whatever algorithm the source used, and
  records MD5 for its own snapshot files. Two checksums can be compared only when both are the
  same algorithm, so a listing's `checksum` is SHA-256 or says what it is. This goes to the
  schema issue in crate and to the store.
- **Which clock.** That package notes that a photo's file name carries the camera's local
  time while a form's record is in UTC, and so parses no file name. flick's rows carry the
  camera's wall clock and its offset, or say it has none, and give an instant in UTC only
  with the offset, for the same reason.
- **One name, several files.** The field-data scripts record a name with more than one path
  as ambiguous, and do not pick one. flick's rows keep every path; a `check` reports the
  shared name, and nothing chooses between them.

## Where fpr's photo functions go

fpr exports 22 `fpr_photo_*` functions. `data-raw/callers_count.py` counts who calls each, on
the default branch of every repository cloned on the machine that ran it. Its log holds the
numbers, and the script stops if the table below disagrees with them. Sixteen have a caller:
the 12 the issue names, and four more (`rotate`, `sort_metadat`, `sort_plan`, `time_prep`),
which the log shows only in repositories named for 2021 to 2023. The issue's count of 12 was
taken by searching for `name(`, which does not see a function passed by name
(`purrr::map(fpr::fpr_photo_sort_plan)`). The log lists the functions that are only ever
passed that way.

Some older repositories define their own copy of a function under the same name. A call there
that is not written `fpr::name` is a call of the copy, and the log counts those apart: they
are the same job, and not a caller of fpr's export.

"Callers" is the repositories calling fpr's export and the sites where they do, called
directly or passed by name. A count is of the clones on one machine, as last fetched.

| fpr function | callers | the job | goes to | what the old code assumed or got wrong | the case a test must cover |
|---|---|---|---|---|---|
| `pull_by_str` | 15, 475 | list one site's photos whose names contain some text | `index` | photos live in `data/photos/<site>`; the default site is a global object; the text is read as a regular expression; the working directory is cut out of the path | a name holding `.` or `(`; photos outside the working directory |
| `document_all` | 14, 43 | list every photo under a directory | `index` | only jpg, jpeg and png count as photos | another extension given as an argument; an unreadable file is a row, not an omission |
| `paths_to_copy` | 14, 47 | pick a site's photos by view, in a fixed order, and keep the first ten | `index` gives the view; the order and the cap are the caller's | the order is a table inside fpr, and ten is a submission's limit, not a photo's | rows carry the view, so a caller can order and cap them |
| `qa` | 14, 40 | which views each site has | `check`: `flk_check_views()` (#5) | six views, written out twice; names must end `_<view>.`; a site with no folder returns nothing | views given as an argument; a site with no photos is reported |
| `qa_df` | 9, 34 | sites with a missing or repeated view, as one table | `check`: `flk_check_views()` (#5) | by default it reads one project's survey workbooks; a repeat is detected by a column having become a list | a repeated view is a row that says so |
| `qa_missing_all` | 8, 8 | sites with no photos at all | `check`: `flk_check_views(sites =)` (#5) | site ids are turned into numbers, so a site named with letters becomes `NA` | a site id that is not a number |
| `qa2` | 0 | `qa` with a looser name match | not carried | the same job with a different pattern | covered by the pattern being an argument |
| `remove_dupes` | 10, 76 | find repeated photos in a folder and delete them | `check` finds them, `flk_check_duplicates()` (#5); flick does not delete them (below) | two photos in one folder count as the same when taken in the same second by the same camera at the same ISO, so a burst loses frames and identical files in two folders are missed (both measured in #5); it stops with an error when no file has an ISO tag; one file is deleted per group, so three copies leave two; nothing records what was deleted; EXIF is read through a Perl program | two different photos from one second are kept; two identical files with different names are found |
| `rename` | 10, 36 | copy the photos a form names into a folder per site, with the view added to the name | `organise`: `flk_organise_rename()` (#6) | photo columns start `photo_`; five extra slots are written out by hand; every copy is named `.JPG` whatever it is, so a png is mislabelled; copies overwrite; a failed copy prints an alert and nothing is returned; two references with one file name collide | any number of slots; the extension is kept; nothing is overwritten unless asked; each failure is a row |
| `folders` | 15, 82 | make a folder per site | `organise`, inside `flk_organise_rename()` (#6) | none worth carrying | folders are made only for sites that get a photo |
| `sort_metadat`, `time_prep`, `interval_idx`, `sort_plan` | 6, 6 each (`interval_idx` 0) | assign photos to sites by when they were taken, from a table of visits | `index` reads the time; `flk_organise_visit()` sorts (#6) | it reads one project's workbooks itself; the last visit is given an end of 23:00; a photo in two visits breaks it; videos are dropped silently; it needs a global object | a photo in no visit is reported unassigned; a photo in two is reported ambiguous; the time zone is stated |
| `ext_to_change`, `change_ext`, `rename_ext` | 0 | make every extension `.JPG` | not carried as functions: `flk_organise_rename()` keeps the extension, and a caller who wants one case asks for it (`ext_case`) | renames without converting | covered by `rename` |
| `resize_convert` | 7, 13 | write a resized jpg copy of a photo | `derive`: `flk_derive_resize()` (#7) | a fixed size that forces the shape, so a portrait photo is squashed; with no folder given it writes to the root of the disk | a portrait photo keeps its shape; a folder is required |
| `resize_batch` | 10, 42 | resize every photo in a directory | `derive`: `flk_derive_resize()` over the rows of `flk_index_read()`, which looks in subfolders (#7). The copy still keeps the photo's name (owner, 2026-11-24): its `derived_from` tells the two apart, and `flk_organise_rename()` names it otherwise | it does not look in subfolders; the first file that fails stops the batch, with earlier copies written and later files never tried, and there is no result per file; a copy has the original's name, which is what defeats matching by name | one unreadable file among good ones: the good ones are copied and the bad one is a row; the row for a copy carries the checksum of the photo it was made from |
| `rotate` | 1, 1 | write a rotated copy | `derive`: `flk_derive_rotate()` (#7) | finds the photo by a piece of its name | the photo is given by path |
| `amalg_cv` | 14, 19 | tile six views of a site into one image | `sheet`: `flk_sheet_tile()` (#8), one image per site from the rows of `flk_index_read()` and `flk_index_link()` | the six views are picked by a naming habit and their order, the two columns and the output name are fixed; every photo is forced to `560x420!`, squashing a portrait; a missing view silently leaves a gap, a repeated one adds a panel; the image is written into the folder it read, where the next reading finds it | views, order and columns as arguments; a portrait beside a landscape keeps its shape in a square panel; a missing or repeated view is a row and no image; the image goes to the folder the caller names |
| `paths_to_copy_phase2` | 0 | pick photos by a naming habit of one season | not carried | a rule about one project's file names | none |

An image made from several photos has several sources, and crate's `photo_files` holds one
`derived_from`, whose absence means an original. So `flk_sheet_tile()` returns rows of flick's
own, naming the checksum shown in each panel, not `photo_files` rows (owner, 2026-11-26, #8),
and writes none of the photos' metadata into the image. Read back with `flk_index_read()`, the
image's row still reads as an original; how crate records a file made from many photos is
NewGraphEnvironment/crate#80.

Two jobs live outside fpr and come to flick too:

- **Matching a form's photo references to files.** Done today by lowercased file name, which
  a resized copy with the original's name defeats. flick does not write a matcher: the package
  that holds the store already reports references and files in both directions from a
  listing. flick's part is that listing, with a checksum that tells an original from its
  copy, and a `check` that reports files sharing a name or a checksum.
- **Removing metadata from a photo**, or only where it was taken: `flk_derive_strip()` (#7).

The search also matched five names of this shape that fpr does not export. Two were read by
hand in report scripts and are jobs already in the table: a function that rotates (an older
name for `rotate`) and one that shortens names too long for a submission, which is `organise`
with a `check` for the length.

## The photo tables

flick asked crate for one photo table (NewGraphEnvironment/crate#67), and crate registered two
in 0.17.0, which `flk_index_read()` and `flk_index_link()` write (#4).

**`photo_files`: one row per file**, keyed `(checksum, path)`, so one file's bytes at two paths
are two rows. Required: `path`, `checksum`, `size`.

| column | what it is | needed by |
|---|---|---|
| `path` | where the file is, as the caller gave it | every family; the store's listing |
| `checksum` | SHA-256 of the file's bytes, in hex (owner, 2026-11-15) | finding duplicates; telling an original from a copy; a crate receipt, with no second hash |
| `size` | bytes | the store's listing |
| `time` | the instant in UTC, only where the file gives an offset | sorting photos into visits; joining to a track |
| `time_local`, `time_offset` | the camera's wall clock, and its offset or missing. A camera writes local time, and often no offset, so the row says which it has | the same |
| `gps_lon`, `gps_lat` | where it was taken, or missing once removed | the storage convention's rule on positions |
| `width`, `height`, `media_type` | pixels of the stored frame, and the IANA media type from the bytes | deriving copies; sheets |
| `camera` | make and model | sorting when two cameras were in use |
| `derived_from` | the checksum of the photo a copy was made from; missing for an original | telling an original from its copy without reading names |
| `symlink` | where a symbolic link at `path` leads, as the link holds it; missing where the path is not known to be a link (not one, or the producer did not look). Declared from crate 0.21.0 (NewGraphEnvironment/crate#76) | telling a link from a copy (#11) |

flick adds two columns, which pass `crt_schema_conform()`: `orientation`, the EXIF rotation
(1 to 8) that `derive` needs to keep a portrait's shape, and `problem`, what was not read and
why. crate's decision log leaves a reason for an unreadable file to the producer.

**`photo_links`: one row per thing a photo shows**, joined on `checksum`: a form record by
its whole key (`project`, `form`, `source_version`, `record_id`), or a site and view with
`project`. `flk_index_link()` writes the site-and-view links from the caller's rule; linking
to a form record is the matcher's, and flick writes no matcher.

Against the Camtrap DP media table (version 1.0.2, 11 fields): `filePath`, `fileName`,
`fileMediatype` and `timestamp` have a counterpart here (crate's schema quotes the
standard's constraints on each), and `exifData` is not carried; `mediaID` and
`deploymentID` are a survey's identifiers, which a caller joins on; `filePublic`,
`favorite`, `captureMethod` and `mediaComments` are a survey's judgements, not a file's.
Camtrap DP has no checksum and no link from a copy to its original, so flick's rows can fill
a media table but a media table cannot stand in for flick's rows.

## Duplicates are reported, not deleted

`check` finds duplicates and returns them as rows. flick does not delete them (owner,
2026-11-16): deleting is the one job here that destroys a file, and the old function did it
without a record. What to do with a duplicate is the caller's decision.

## Organise copies, never moves or deletes

`flk_organise_rename()` copies each photo and leaves the original where it was (#6). The only
things it removes are its own: the temporary file a copy is checked in before it is renamed
into place, and a folder it made in the same call and left empty. Moving or deleting a photo
is the caller's decision, as deleting a duplicate is.

## Checks read rows, never the disk

The `check` family reads the rows the `index` family returns and nothing else (owner,
2026-11-17, #5). The disk is read once, by the index; a check that read it again would read
it from another working directory, machine or moment than the rows were, and in #5's review
each of three rounds found a case where the two disagreed: a relative path checked from
elsewhere, a moved file, a path that had come to lead to another file. One case cannot be
detected at all: two indexed copies, one of which has since been replaced by a link to the
other. So `flk_check_duplicates()` counts paths, joins only what a path's text shows (a `.`
segment, a repeated `/`; never `..`, which leads elsewhere through a link). Telling a link
from a copy is the index's to record: `flk_index_read()` writes each link's target into
`symlink` when it lists the files, and `flk_check_duplicates()` does not count a row with one
as a copy (#11). Only a link at the end of a path is marked, so a file reached through a
linked folder (one given to the index as a link) still reads as a second path with the same
bytes, and the documentation says so.

`flk_organise_visit()` reads rows only, for the same reason: its answer does not depend on where
or when it runs (#6). `flk_organise_rename()` has to read the disk to copy, so it checks each
copy against the checksum in its row and fails a source that has changed since it was indexed.
