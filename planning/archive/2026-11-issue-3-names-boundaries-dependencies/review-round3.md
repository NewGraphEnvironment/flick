# Code-check round 3 (branch review, 2026-11-16 UTC)

Reviewed the whole branch (`git diff a1d3455...HEAD`, 3,787 lines, 28 files) at `7cfbc57`, and
first the fixes made after round 2 (284 lines). Every command that wrote a file ran in a
detached worktree of `HEAD`, removed afterwards; the checkout was clean before and after.
Nothing was installed and nothing was timed. `dependencies_measure.R` and
`dependencies_fail_check.R` were not run: where a result of theirs is needed below it is taken
from the committed logs, or modelled offline from the CSV of record and said to be a model.

Run here: the rule check (passes, 86 of 86), the mutation table (101 of 101), the checksum
script (its log reproduces byte for byte), the table script (rewrites the document to the same
bytes), `devtools::test()` (`FAIL 0 | WARN 0 | SKIP 0 | PASS 6`), and the temporary
`flk_bogus_x()` export against the tests and `pkgdown::check_pkgdown()`.

## Checklist read

- `code-check-python.md`: in full (8 headings).
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows skipped), and the
  rule text of "Documentation Staleness", "An assertion that matches an interpolated value
  cannot see the claim around it", "A pluralisation marker takes the quantity of whatever was
  substituted last", "A preview flag is only safe if it previews", "An ordered dispatch makes
  severity ordering load-bearing, and nothing enforces it", "Adopting Existing Config". 18 of
  38 headings not read.
- `code-check-r.md`: 30 of 121 headings, rule text with the evidence blocks skipped:
  "`system2(stdout = TRUE)` warns on a non-zero exit", "`$` on a list partial-matches",
  "`paste()` with a zero-length argument returns length ONE", "`strsplit()` drops a trailing
  empty field", "Rscript reads a script as it runs", "A `skip_if_not()` skips only its own
  `test_that()` block", "Tests that silently do not run", "Under `R CMD check`, tests run from a
  temp dir against the INSTALLED package", "`identical()` on two reader results tests the
  reader, not the file", "`match()` treats NA as a matchable VALUE", "`nzchar(NA)` is TRUE", "A
  `data-raw/` script must load the source tree", "`tempfile()` lives in the session tempdir",
  "`on.exit()` at a script's top level never fires", "A URL handed to a reader goes through R's
  60 s connection timeout", "`[[` on a named ATOMIC vector with an absent key", "CSV
  whitespace", "`ifelse()` with an all-NA test", "`R CMD build` ships every top-level
  directory not in `.Rbuildignore`", "A `pkg::` call in a test", "`package_version()` errors on
  a pre-release version string", "`sort()` and `order()` collate by `LC_COLLATE`",
  "Cross-function consistency for label/string normalization", "`data.frame()` recycles a
  scalar against a zero-length column", "`tryCatch()` nests its handlers", "`c(name = x)` keeps
  `x`'s own name", "`vapply(..., USE.NAMES = FALSE)` strips ALL dimnames", "`read.delim()`
  quotes by default", "as.POSIXct on character infers ONE format for the whole vector",
  "`sub()` takes one replacement, not one per element". 91 not read.
- `code-check-shell.md`: 4 of 71: "`grep -c` prints the count AND exits 1 when it is zero", "A
  verification command can be shadowed by a shell function or alias", "Paths", "`gh api` prints
  an HTTP error's body on stdout and exits 1, ignoring `--jq`". 67 not read.
- `code-check-spatial.md`: none (0 of 94): the diff holds no spatial code.

## Mechanism

One mechanism, seen from two sides: **a statement and the thing it states are two artifacts,
written at different moments, and nothing runs the first against the second.** I agree with
both mechanisms the brief names; they are the prose side and the check side of that one.

**Side 1, prose: a sentence written from a stand-in for its source.** Agreed, with one
sharpening that explains why the defects keep landing inside the fixes. A fix commit is the
unit that both moves the tree and writes sentences about the tree, and the sentences are
written before the tree stops moving. Round 2 found that a set of line counts had never been
measured; the fix measured them, in the same commit that then added 18 lines to one of the
files measured, so the figure written for that file is the file one edit earlier (finding 2).
The same commit rewrote "the rule check changed once" as "three times", from recall and not
from `git log`, which shows two (finding 1). The stand-ins met in this round, each with the
finding it produced:

- the tree before the commit's own change (finding 2);
- recall of what changed, where `git log` is the source (finding 1);
- the length of a list, where a count was measured (`length(pkgs)` printed beside
  `got$forced`, finding 4);
- the text of the script the copy came from (finding 5);
- the issue's own earlier classification, repeated in the paragraph that says the inventory
  behind it was unreliable (finding 3);
- a quantifier with no walk of its members ("every script", finding 6).

The tells: a number in a fix commit about a file the same commit changes; "every", "each",
"only", "N times" with no per-member evidence beside it; a sentence about history with no
commit named. Where the mechanism reaches is every checkable statement in the prose files,
which is Enumeration A: 211 statements, 190 hold, 7 are contradicted and 14 have no committed
producer. Of the 7, three sit inside round 2's fixes: two sentences in the planning log, and the
progress line that calls round 2's findings all fixed.

**Side 2, checks: a hand-written list that must equal what another script does.** Agreed, and
after two rounds this side is nearly closed, because most of the lists now have a mechanical
complement: the read sites are parsed from the measuring script, `rule_inputs` is held to the
CSV's header, the verdicts and roles are held to the CSV, the selectors are held to
`flk_families` by a test, and round 2's complement test holds the unlisted cells. Enumeration
B measures each list against its other side and they agree. What is left is where a list has
no complement, or is exempt from its own:

- a listed cell is matched by substring and exempted from the complement, so the half of a
  cell its read should leave alone is unheld (finding 8);
- the mutation table has no complement over the rule's branches: two branches have no entry,
  and removing either changes an answer the scripts can write without the check noticing
  (finding 7);
- the summary line of the forced-failure check prints a count from the list, not from what was
  forced (finding 4).

What would end the recurrence is not another round but a change of order: every figure in the
prose taken by one command at the final tree, in a commit that changes nothing else, or
printed by the scripts into a committed log, as the deadline counts now are.

## Enumeration A

Every statement in the named files that is a number, a count, a version, a date, a name of a
function, file, column or issue, or uses "every, each, all, none, no, only, both, never,
always". Verdicts: HOLDS, CONTRADICTED, NO PRODUCER (nothing committed can re-derive it).
Statements about private repositories were checked from local clones and through the API, and
are described in words. Times of day were not checked.

"CSV" is `research/dependencies.csv`; "log" is the measuring log; "sibling copy" is the six
scripts fetched from the sibling package's default branch at its commit of
2026-11-16T00:32:31Z; "session output" is a file the authoring session saved outside the repo.

### research/dependencies.md (prose outside the generated tables)

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| dependencies.md:3 | verified 2026-11-16 | HOLDS | `measured_on` in the CSV; log header |
| :3 | feeds the five family issues | HOLDS | #4 to #8 exist, one per stem |
| :4-6 | produced by the measuring script over the candidate list; tables written by the table script; the rule file | HOLDS | table script re-run in a worktree: same bytes; rule columns recomputed from the CSV match |
| :7 | logs under the `20261116_*` prefix | HOLDS | four logs carry it |
| :7-9 | every metadata and image verdict is provisional | HOLDS | the three verdicts taken in those roles say "provisional" |
| :13-15 | takes digest, fs, tibble, dplyr, chk, cli and crate | HOLDS | the verdict list |
| :15-16 | installing crate installs the other six | HOLDS | crate's `DESCRIPTION` on its default branch imports all six |
| :18-22 | magick, exif first (JPEG only), exiftoolr wrapped | HOLDS | verdict list; exif's CRAN title |
| :27 | the rule bars 3 of the 30: exifr, exiftoolr, camtrapR | HOLDS | `rule_out` in the CSV |
| :28 | no clause untested on any row; each "use" passed every clause | HOLDS | `rule_untested` empty on 30 rows; the table script's guard |
| :43-48 | clauses written at the gate; three amended before the first measuring run; two candidates state Perl | HOLDS | the rule's two commits are ancestors of the commit that first adds the CSV; exifr and exiftoolr state `Perl`. Round 2's note stands: the third amendment changed what counts as read, in the measuring script |
| :48 | requirements read for all 30 | HOLDS | 30 rows carry the columns |
| :48-50 | the rule last changed for a clause in the commit before the one that first adds the CSV | HOLDS | `git log`: that commit's parent is the amendment |
| :50 | one later change (`Perl5`) moved no cell | HOLDS | diff of the round-1 fix; rule check part 1 passes on the unchanged CSV |
| :53-59 | six clauses | HOLDS | `rule_apply` |
| :78 | 116 of 25,784 packages had a deadline | HOLDS | log |
| :79-80 | five candidates with an ERROR and no date, named | HOLDS | CSV |
| :81-82 | 68, 48 and 555 | HOLDS | log |
| :82-83 | no candidate has a date | HOLDS | CSV |
| :84-87 | the names matched; whole word; not marked optional; own or brought | HOLDS | `install_word`, `install_package`, `required()` |
| :88-89 | every repository read is public | HOLDS | 30 of 30 in the CSV |
| :90-92 | eight under GPL or LGPL, named; crate is MIT and imports digest | HOLDS | CSV; crate's `DESCRIPTION` |
| :93-94 | CRAN names a fork for imager | HOLDS | the only row with `fork` TRUE |
| :99-111 | every requirement the rule has no word for is classed (21 libraries, 4 build tools, zoneinfo, pandoc and a clipboard tool, X11) | HOLDS | rule check part 5 re-run: each of its 41 items falls in a class |
| :109-110 | of the packages marked "use", only crate brings the clipboard requirement, through a package it uses to read files | HOLDS | CSV; the installed dependency graph gives readr |
| :113-114 | one optional requirement left out: R2camtrapdp's Python | HOLDS | rule check part 4 prints that one |
| :131-134 | exif: one package, compiled, no system requirement, 3,249 downloads, no reverse dependency, one author, two test files, no NEWS, JPEG only, writes nothing | HOLDS | CSV; its repository's file list; one exported function, `read_exif`; one `aut` in `DESCRIPTION` |
| :135-136 | exiftoolr: all three outside issues answered, median under a day | HOLDS | CSV: 3 of 3, 0.8 d |
| :137-138 | exifr: what the old photo functions use; no commit in 12 months; last release 2021; Perl | HOLDS | fpr calls `exifr::read_exif` twice; CSV |
| :141-142 | base R has no function for either | HOLDS | no object named for EXIF or HEIC in the 32 base and recommended packages |
| :161-163 | magick does all four; 102; 9 of 14; binaries carry ImageMagick | HOLDS | CSV; fpr's calls to scale, rotate, append and write |
| :164-165 | jpeg, png, fastpng: one format each | HOLDS | CRAN titles |
| :166-167 | imager 20 and X11; OpenImageR 34, last published 2023 | HOLDS | CSV |
| :168 | base R has no function that resamples an image | HOLDS | same search of base and recommended |
| :184-186 | digest is what crate uses, with that call; installs nothing else | HOLDS | crate's receipt writer; CSV |
| :187-189 | `tools::sha256sum()` from R 4.5.0; flick supports R 4.1 and up; same string | HOLDS | R's NEWS; `DESCRIPTION`; checksum log |
| :190 | openssl and secretbase pass every clause | HOLDS | CSV |
| :191-193 | five ways agree on a png and on 50 MB | HOLDS | script re-run: log identical |
| :210-212 | camtrapdp and frictionless pass; 100% for both; 65 | HOLDS | CSV |
| :213 | camtrapR needs ExifTool; R2camtrapdp converts formats | HOLDS | CSV; CRAN title |
| :228-230 | fs installs nothing else; 328; what our other packages use | HOLDS | CSV; crate imports it; fpr calls it |
| :249-252 | tibble and dplyr come with crate; tidyr, purrr, stringr also | HOLDS | crate's imports and their dependencies |
| :253-255 | janitor: 24 packages; two functions, both named; no commit in 12 months | HOLDS | CSV; fpr: one call to `clean_names`, five to `make_clean_names` |
| :273-276 | chk is what crate uses; cli installs nothing else; rlang comes with tibble and dplyr | HOLDS | crate's source; CSV; dependency lists |
| :287-290 | crate: not on CRAN; 16 releases; the latest breaks what `crt_receipt_write()` returns | HOLDS | CSV; its NEWS for 0.16.0 |
| :294-298 | 13 packages; each file searched whole; one line found is not a breaking change (cli 2.1.0) | HOLDS | 13 verdicts start "use" or "wrap"; all files fetched again and every line saying "breaking" mapped to its release |
| :300 | exif has no NEWS file | HOLDS | file list |
| :301 | exiftoolr 124 lines, digest's ChangeLog 1,653 lines: no line says it | HOLDS | line counts; no match |
| :302-303 | magick 1.3 and 1.6 | HOLDS | NEWS |
| :304 | fs 1.1.0, 1.2.0, 1.3.0; `recursive` to `recurse`; none since | HOLDS | NEWS |
| :305-306 | tibble 1.1, 2.0.0, 3.0.0, 3.1.7, 3.2.0 | HOLDS | NEWS |
| :307-308 | dplyr: eight releases, 0.5.0 to 1.2.0; `if_else()` | HOLDS | NEWS: 0.5.0, 0.7.0, 0.7.5, 0.8.0, 0.8.1, 1.0.0, 1.1.0, 1.2.0 |
| :309 | cli 3.1.0 and 3.2.0 | HOLDS | NEWS |
| :310 | tidyr 0.7.0, 1.0.0, 1.2.0, 1.3.0; 0.8.0 says none is deliberate | HOLDS | NEWS |
| :311 | purrr 0.2.3, 0.3.0, 1.0.0, 1.2.0 | HOLDS | NEWS |
| :312-313 | stringr 1.5.0 and 1.6.0 | HOLDS | NEWS |
| :314 | chk 0.11.0: R 4.1; `check_data()`, `check_values()` | HOLDS | NEWS |
| :319 | six scripts adapted | HOLDS | six files in the sibling copy |
| :322-335 | nine differences from the scripts as copied | HOLDS | each is absent from the sibling copy |
| :329-331 | the forced-failure check holds each failed read to its own cells and every other cell to the untouched run | HOLDS | for whole cells in columns 2 to 8: Enumeration B (i). Finding 8 is the half of a cell |
| :337 | three of these are defects in the scripts as copied | HOLDS | the sibling copy has the any-cell test, the unguarded variable and the owner taken from one name |
| :341-342 | nothing installed beyond gh, httr2 and jsonlite | HOLDS | the measuring script calls gh, httr2 and base packages only |
| :345-348 | durations: about 3 minutes; seconds; under a minute | NO PRODUCER | not timed here. The mutation table's own docstring says "about a minute" |
| :350 | the checksum script needs the four packages it compares | HOLDS | five ways: base R and four packages |
| :353-355 | the table script refuses a "use" for a candidate the rule bars or could not fully test | HOLDS | its guard; round 1 saw it fire |

### research/boundary.md

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| boundary.md:3-6 | exports read from each `NAMESPACE` on its default branch; fpr's photo functions at `b2806d6` | HOLDS | all read again; fpr's four photo files are unchanged between that commit and its default branch |
| :7 | one question is open | HOLDS | one "Open question" section |
| :17-18 | the photo table's schema is not registered in crate yet | HOLDS | no photo schema in crate's schema directory; no issue filed |
| :26 | 31 tools: 26 public and 5 private, flick among the private | HOLDS | the registry file and each repository's visibility |
| :27-29 | 19 words; every hit read | HOLDS | exports of the 20 public packages matched again: hits in fpr, ngr, fly, knowledge, link, wet, gq and crate only |
| :29-30 | three private repositories that are not tools were added | HOLDS | all three are registered as coordination |
| :34 | fpr: 85 exports, 22 `fpr_photo_*` | HOLDS | `NAMESPACE` |
| :35 | bag: 14; no photo export | HOLDS | `NAMESPACE` |
| :36 | crate: 15; receipts carry a SHA-256 for each file part | HOLDS | `NAMESPACE`; its receipt writer's documentation |
| :37 | ngr: 46; three file helpers; retiring | HOLDS | `NAMESPACE` holds the three; the umbrella issue's title |
| :38 | fly: 12; `fly_camera_patb` | HOLDS | `NAMESPACE` |
| :39 | knowledge: 70; `knw_walk_md5` | HOLDS | `NAMESPACE` |
| :40 | link, wet, gq: 70, 60, 37; matched on `files`, `shape`, `share` | HOLDS | `NAMESPACE` |
| :41 | nine packages: 50, 18, 33, 25, 19, 10, 26, 1, 1; no export matched | HOLDS | `NAMESPACE` of each |
| :42 | floodplains, stacs, flows: not packages | HOLDS | no `NAMESPACE` |
| :43 | five dormant tools; 15 exports between the two that are packages | HOLDS | 8 and 7; no match |
| :47-51 | the store package: one function, a listing with `path` and optionally `size` and `checksum`, both directions | HOLDS | its source and documentation |
| :52-54 | a field-reporting package: one function removes all metadata through ExifTool | HOLDS | its source |
| :55-57 | field-data scripts: index by lowercased file name; more than one path is ambiguous | HOLDS | the script |
| :58 | the detection-modelling package has no functions yet | HOLDS | a `NAMESPACE` with no export |
| :59 | the table-rendering package is not yet a package | HOLDS | its repository holds a README only |
| :61 | two more private tools: no overlap | HOLDS | one has five exports, none matching; the other has no `NAMESPACE` |
| :65 | three places | HOLDS | three bullets |
| :68-72 | the store passes a source's checksum through and records MD5 for its snapshots | HOLDS | its source |
| :73-75 | it notes file names carry local time and records are UTC | HOLDS | a section of its documentation says so |
| :76-78 | the scripts record a shared name as ambiguous and pick none | HOLDS | the script |
| :82 | fpr exports 22 `fpr_photo_*` functions | HOLDS | `NAMESPACE` |
| :82-84 | sixteen have a caller: the 12 the issue names and four more, called only in report scripts of the 2021 to 2023 seasons | NO PRODUCER | recounted from session output: 16; the four's callers are dated 2021 to 2023 |
| :84-86 | the earlier count came from a search for `name(` over unfetched checkouts | NO PRODUCER | the earlier inventory's method is recorded nowhere committed |
| :86 | four of the 12 are used only that way | CONTRADICTED | session output: three are (0 direct calls of 46, 79 and 51 sites); the fourth, `amalg_cv`, is called directly at 2 of its 14 sites. Finding 3 |
| :87-88 | one repository not cloned names `change_ext` and `rename_ext`; not checked which | NO PRODUCER | session output holds those lines; they are local definitions |
| :94-110 | the callers column: repositories and call sites for 22 functions | NO PRODUCER | recounted from session output: call sites agree for 20 of 22 and are one higher for two; repositories are one higher for 11 functions in the recount, which did not merge clones of one origin, and one such pair calls exactly those 11. Finding 9 |
| :94-110 | what the old code assumed or got wrong, 17 rows | HOLDS | each cell read against fpr's four photo files at the cited commit |
| :112 | two jobs live outside fpr | HOLDS | two bullets; both read in the private sources |
| :121-123 | two local copies in report scripts | NO PRODUCER | session output: five matched names are not fpr exports, these two among them |
| :127-139 | the photo table: 14 named columns in 9 rows, SHA-256 (owner, 2026-11-15) | HOLDS | the same columns as the crate draft, which alone names the offset's column |
| :145-150 | Camtrap DP media table 1.0.2: 11 fields, split 5, 2 and 4; no checksum | HOLDS | the schema at that tag |
| :154-157 | the old function deleted without a record | HOLDS | fpr: `file.remove` mapped over the picks, names not kept |

### research/README.md

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| README.md:9 | fpr's 22 photo functions; one open question | HOLDS | `boundary.md` |
| :11 | the CSV is written by the measuring script; the rule fills `rule_out` and `rule_untested` | HOLDS | scripts |
| :13 | naming from 2026-11-16 | HOLDS | two topic files, no dated name |

### data-raw/logs/dependencies_measure/README.md

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| README.md:6-8 | a log holds the candidates in order, failed reads, sweeps by day, last-push days of any organisation with three or more candidates | HOLDS | the log; `sweep_repos <- 3` |
| :9 | a re-run on the same day overwrites that day's log | HOLDS | `unlink(path_log)` |
| :13-14 | each of the measuring script's reads made to fail on three candidates | CONTRADICTED | 10 of its 12 reads are forced, and one of the ten fails on 2 of the 3 (log: "downloads: made to fail 2 time(s)"). Finding 4 |
| :16-17 | the mutation log: how many restored defects the check noticed | HOLDS | log; re-run gives the same line |
| :19-21 | base R, digest, openssl, secretbase and cli | HOLDS | the script's five ways |
| :23-26 | four log names, from 2026-11-16 | HOLDS | directory listing |

### CLAUDE.md above the marker

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| CLAUDE.md:3-5 | the tagline; private; prefix `flk_`; the umbrella issue | HOLDS | `DESCRIPTION`; repository visibility; the issue is open and has flick's rows |
| :12-13 | #1 built the skeleton; the registry row's pull request | HOLDS | #1's title; the pull request's title |
| :13-17 | #3; #4 `index`, #5 `check`, #6 `organise`, #7 `derive`, #8 `sheet`; the schema is drafted and not filed | HOLDS | issue titles; the draft; no such issue in crate |
| :18-21 | the research files; 22 | HOLDS | files |
| :22-23 | `deploy: false`; no `contents: write` | HOLDS | the workflow file |
| :32-36 | the tagline in eight places | HOLDS | all eight read |
| :36-37 | three files regenerated from those | HOLDS | present, each with the tagline |
| :38 | `dev/dev.R`; `data-raw/make_hexsticker.R` | HOLDS | present |
| :44-47 | every export is `flk_<family>_<detail>`; each stem one `reference:` section | HOLDS | Enumeration B (viii) |
| :49-55 | five stems | HOLDS | `flk_families` |
| :58-59 | `sheet` was `document`; `fpr_photo_document_all()` lists files | HOLDS | the issue's first body; fpr's code |
| :62-65 | the test fails on an export off the scheme | HOLDS | measured in a worktree: `FAIL 1`, `actual: "flk_bogus_x"` |
| :66-68 | `check_pkgdown()` fails on a documented function no section selects | HOLDS | measured, pkgdown 2.2.0: "1 topic missing from index" |
| :82 | #3 was written this way | HOLDS | its body holds no private name |
| :84-88 | #1 and pull request #2; the tracked files the command finds; it matches "camera-trap" and finds no host or path | HOLDS | #1 is an issue, #2 a pull request; the search run over all tracked files: every hit is in a file this branch did not change |
| :111-116 | the store package's four exports; three issues in two other repositories | HOLDS | its `NAMESPACE`; the issues' titles and bodies |
| :117-121 | SHA-256; crate's receipts; the resolver function, by lowercased basename, and its two issues | HOLDS | crate; the script and the issues its commits cite |
| :122-128 | the form-photos function's three arguments and its listing; a checksum passed through; MD5 for snapshots | HOLDS | its source |
| :129-131 | the metadata-removal function, through ExifTool; rule 3 is the forwarder rule | HOLDS | its source; the umbrella issue |
| :132-133 | the detection package takes the records; two issues | HOLDS | both resolve and are about that |
| :136-138 | `research/boundary.md` holds one open question | HOLDS | file |

### planning/active/findings.md (after "## Issue context")

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| findings.md:55-60 | 183 clones with an `origin/HEAD`; the counting rule | NO PRODUCER | 177 of the 184 clones one level down have one today; the scope searched is not recorded |
| :60-62 | 352 hits, 31 repositories; two with no local clone, one holding calls | NO PRODUCER | the same search reports 336 today |
| :64-65 | 16 of 22 have a caller; six named only, listed | NO PRODUCER | agrees with the table in `boundary.md` and with a recount of session output |
| :66-68 | the issue's "12: eight called, four named"; its four named are passed to `purrr::map()` in 9 to 14 repositories each | NO PRODUCER | recount: 9 to 14 holds. The issue's text is at :15 |
| :68-70 | four it marked unused are called in 2021 to 2023 report scripts: three in 5 repositories each, `rotate` in one | NO PRODUCER | recount agrees |
| :71-72 | five names matched that are not fpr exports | NO PRODUCER | recount: five |
| :77 | the registry: 60 rows, 31 tools, 26 public, 5 private | HOLDS | the registry file |
| :78 | exports read from each `NAMESPACE`; none failed | HOLDS | all read again |
| :78-79 | nine have no `NAMESPACE` | HOLDS | of the 34 repositories walked: 8 of the 31 tools and the field-data scripts. The sentence follows a count of 31 and does not say which population it means |
| :80-84 | word matches dismissed; real overlap, both private | HOLDS | as `boundary.md` |
| :85-86 | Camtrap DP 1.0.2: 11 fields, key `mediaID`, no checksum | HOLDS | the schema at that tag |
| :90 | copied at the sibling's commit of 2026-11-16T00:32Z | HOLDS | its default branch's tip is dated 00:32:31Z |
| :91-93 | lines added and removed for six scripts, at the end of the second round | CONTRADICTED | five hold. The forced-failure check is +62 -16 at the commit that wrote this and at `HEAD`; +44 -16 is the file before that commit changed it. Finding 2 |
| :93-95 | the counts first written were not measurements | HOLDS | round 2; the Errors Encountered row |
| :97 | every script's header names this issue and says where it was adapted from | CONTRADICTED | five of the six adapted scripts name #3; `dependencies_rule.R` does not. Finding 6 |
| :98-101 | two columns from `Deadline`; both join `rule_inputs` | HOLDS | scripts |
| :102-103 | eleven known answers for the clause in place of three | HOLDS | 11 here, 3 in the sibling copy |
| :104-105 | one mutation entry follows the new text; five added | HOLDS | 94 at the first commit, 89 in the sibling copy |
| :106-107 | the three candidates and the same-owner group | HOLDS | script |
| :108-109 | not changed: the words matched and the role name | HOLDS | sibling copy |
| :111 | 30 packages and 7 "build our own" rows in 8 roles | HOLDS | candidate list |
| :113-114 | seven candidates from a search | HOLDS | seven rows with that origin |
| :114-115 | `xxhashlite` cannot compute SHA-256 | HOLDS | its CRAN description: xxHash only |
| :115-116 | `tools::sha256sum()` from 4.5.0 | HOLDS | R's NEWS |
| :120-123 | three amendments, committed before the first measuring run | HOLDS | the commit is dated 11 seconds before the run's start stamp in session output; it is the parent of the commit that adds the CSV |
| :125-129 | the three amendments | HOLDS | that commit's diff |
| :131-134 | nine requirement names; part 5 lists these; none added to the rule | HOLDS | each is in the CSV and in part 5's output |
| :138-139 | first run: 37 rows, 61 columns, 28 of 30, 30 repositories; two reads failed, both HTTP 500 | HOLDS | the first log, from git |
| :140-144 | 116 of 25,784; three ruled out; five with an ERROR and no deadline | HOLDS | log; CSV |
| :145-147 | no candidate is on CRAN with no repository; the base row is built | HOLDS | CSV; rule check |
| :148 | 84 of 84; 99 of 99 | HOLDS | 84 cases and the log at that commit |
| :152-155 | second run: 2 of 2,257 cells differ, both `coverage_read` | HOLDS | the two CSVs compared from git |
| :156-158 | 12 reads; each of the 10 that fill a column made to fail on digest, exifr and crate | CONTRADICTED | nine were; the downloads read is not made for a package off CRAN, and the log says it failed twice. Finding 4 |
| :158-159 | rlang and cli went to "not all read" | HOLDS | log |
| :160-161 | hand check of exif, magick and digest | HOLDS | checked again against CRAN's database and GitHub |
| :162-164 | 116, 68, 48, 555, 27 | HOLDS | log |
| :165-167 | five ways give the same string | HOLDS | re-run |
| :168-170 | one change to the rule after the first measurement; no `rule_out` cell moved | HOLDS | `git log`; rule check part 1 |
| :170-172 | the rule check changed three times after it | CONTRADICTED | two commits after the first measurement touch it. The third change named, listing unmatched requirements, is in the amendment commit before the first measurement, as :133 says. Finding 1 |
| :176-177 | nine findings: four and five | HOLDS | round 1's file |
| :179-180 | third run: 0 of 2,257 cells differ | HOLDS | the CSV in git is the second run's and the working tree is clean |
| :181-182 | 86 of 86; 101 of 101 | HOLDS | re-run |
| :183-185 | the tightened check fails on a planted defect, with that message | HOLDS | session output holds the message and exit 1; reproducible from the committed check |
| :186-187 | first read from the top 250 lines of each file | NO PRODUCER | history of the session |
| :191-192 | six findings, five inside round 1's fixes | HOLDS | round 2's file |
| :194-196 | three cells listed where six change; all six now; the complement | HOLDS | script; Enumeration B (i) |
| :197-198 | five ways; an error unless all ran | HOLDS | script |
| :199-200 | one hit is a non-breaking space; three packages added | HOLDS | cli's NEWS; the write-up |
| :203-206 | run again: passes; fails on a second planted defect, with that message | HOLDS | the committed log is that run's output; session output holds the failure |

### planning/active/progress.md

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| progress.md:5-6 | three gate decisions | HOLDS | three numbered items in the plan |
| :7 | branch cut from `origin/main` at `a1d3455` | HOLDS | merge base |
| :10-13 | phase 1: `FAIL 1 PASS 4` with the temporary export, `FAIL 0 PASS 5` without; pkgdown aborts, then clean; 0 lints | HOLDS | re-measured. The suite had five expectations at that commit and has six now |
| :14 | 31 tool rows; all 22 exports | HOLDS | as above |
| :16 | the caller count is 16 of 22, not 12 | NO PRODUCER | as `boundary.md`:82-84 |
| :17 | two blockers and ten gaps | HOLDS | the plan review's tables |
| :19-20 | six scripts; 37 rows; two runs differing in 2 cells; 84 of 84; 99 of 99 | HOLDS | as above |
| :22 | #4 to #8 filed, one per stem | HOLDS | issues |
| :23 | #3's body edited once | HOLDS | its edit history has one edit in this session's hours; an earlier one is three minutes after it was filed |
| :23-25 | the umbrella issue edited; #3 to #8 attached to a track; no private name in #3 to #8 | HOLDS | edit time; one track label on all six; the six bodies searched again |
| :26 | round 1: 9 findings | HOLDS | its file |
| :27 | round 2: 6 findings, 5 inside round 1's fixes, all fixed | CONTRADICTED | the counts hold. The sixth is not fixed: both statements written to correct it are contradicted again (findings 1 and 2) |

### planning/active/task_plan.md ("Context" and "Decided at the gate")

| file:line | the statement | verdict | how checked |
|---|---|---|---|
| task_plan.md:13 | the issue has no comments | HOLDS | 0 |
| :17-22 | the sibling's work: six scripts; about five and a half minutes; four rounds, 29 defects, no verdict moved | HOLDS | its archive summary (11, 6, 8 and 4) and write-up. Its summary counts defects in the script and its write-up, not the scripts alone |
| :23-24 | 22 functions in four files, about 900 lines | HOLDS | 903 |
| :25-30 | nine assumptions read from the code; photo dependencies exifr and magick | HOLDS | fpr's four files |
| :31-33 | checksums in the neighbours | HOLDS | crate; the two private sources |
| :34-35 | 31 tool rows; the store package is registered as coordination | HOLDS | registry |
| :36 | 116 packages carry a deadline | HOLDS | log |
| :39-40 | ten packages installed, two not | HOLDS | the same today |
| :41 | `research/` did not exist; `^research$` already ignored | HOLDS | the base commit's tree |
| :45-47 | five stems; `document` collides | HOLDS | as above |
| :48-51 | the scripts are copied, changed only where they name their package | HOLDS | as the record of a decision; the plan review (A1) records that it underestimated the copy |
| :52-53 | SHA-256; crate's receipts carry it | HOLDS | crate |
| :55-56 | our other packages also put the stem second | HOLDS | exports of fpr, crate and bag |
| :62-63 | all 22 mapped, not only the 12 | HOLDS | the table has 22 |
| :64-74 | the sibling's six clauses with one change it asked for; the old clause barred rlang and lme4 | HOLDS | the sibling's write-up |
| :75-78 | three verdicts; nothing installed; reads CRAN, r-universe, Codecov and GitHub | HOLDS | the measuring script |
| :79 | the crate issue is drafted, not filed | HOLDS | the draft; crate's issues |

### Counts

211 statements: 190 HOLD, 7 CONTRADICTED, 14 NO PRODUCER. By file: `dependencies.md` 65 (64, 0,
1); `boundary.md` 38 (32, 1, 5); `research/README.md` 3 (3, 0, 0); the log README 6 (5, 1, 0);
`CLAUDE.md` 21 (21, 0, 0); `findings.md` 49 (38, 4, 7); `progress.md` 12 (10, 1, 1);
`task_plan.md` 17 (17, 0, 0).

The 7 contradicted rows are findings 1, 2, 3, 4 (two rows) and 6, and the progress line, which
findings 1 and 2 answer. The 14 rows with no producer are finding 9.

## Enumeration B

### (i) `shows` against what `line()` prints for a failed read

Not run against the network. Each failed read was modelled on all 30 measured rows of the CSV
of record, from what the measuring script leaves when that read fails, the rule columns were
recomputed, and the table script printed the rows. The model's base CSV is byte-identical to
the CSV of record, and its rows for digest, exifr and crate equal the committed log for all
ten reads.

| read | cells that change, on CRAN (28 rows) | off CRAN (2 rows) | `shows` | agrees? |
|---|---|---|---|---|
| repo | 5, 6, 7 | 3, 4, 5, 6, 7, 8 | 5, 6, 7 all; 3, 4, 8 off CRAN | yes |
| DESCRIPTION | none | 4, 8 | 4, 8 off CRAN | yes |
| commits | 5 | 5 | 5 all | yes |
| tree | 6 | 6, 8 | 6 all; 8 off CRAN | yes |
| releases | none | none | no entry: whole rows compared | yes |
| tags | none | none | no entry: whole rows compared | yes |
| issues | 7 | 7 | 7 all | yes |
| coverage | 6 | 6 | 6 all | yes |
| r-universe | none | 3 | 3 off CRAN | yes |
| downloads | 3 | none: the read is not made | 3 on CRAN | yes |

- **Column 2** changes for no read and is in the complement.
- **Column 9** changes for repo (30 rows), DESCRIPTION and commits (4 rows each). It is not in
  the complement and is held another way: the script's `rule_out` and `rule_untested` are
  compared with the rule applied to the modelled row, and the cell is those two columns joined.
- **Column 10** is held nowhere and cannot change: it is a constant per package.
- **Still unheld:** the half of column 6 that a read should leave alone (finding 8), and row
  kinds no fixture is: a package on CRAN whose repository is behind CRAN prints "repo is
  behind CRAN" in column 5 whatever the commits read did. No row of this CSV is one.

### (ii) `reads` and `log_only` against every `try_read(` in the measuring script

| site in the measuring script | forced by | agrees? |
|---|---|---|
| "the GitHub rate limit" | `log_only` | yes |
| "downloads of" | downloads | yes |
| "repo" | repo | yes |
| "commits of" | commits | yes |
| "releases of" | releases | yes |
| "tags of" | tags | yes |
| "tree of" | tree | yes |
| "DESCRIPTION of" | DESCRIPTION | yes |
| "issues of" | issues | yes |
| "coverage of" | coverage | yes |
| "r-universe for" | r-universe | yes |
| "repos of" | `log_only` | yes |

12 sites and 12 `try_read(` in the text; no pattern is unused; the repo pattern does not match
"repos of". Two reads are outside `try_read` and stop the script if they fail: CRAN's package
database and its check results.

### (iii) `rule_inputs` and `read_failures`

| member | this side | other side | agrees? |
|---|---|---|---|
| `rule_inputs` | 26 names | 26 distinct `row$` reads in `rule_apply`, `required` and `needs_named` | yes, the same set |
| repo | 11 columns empty, `gh_found` and `owner_commits_read` FALSE, three dependency columns empty off CRAN | the script returns only `gh_found` and `repo_named`; no owner row is read; nothing says what an off-CRAN package needs | yes; the committed log shows no input differing on 3 rows |
| DESCRIPTION | 3 columns empty, `description_read` FALSE, dependency columns empty off CRAN | the four DESCRIPTION fields are not set; `repo_behind_cran` is not computed | yes |
| commits | `commits_people` empty, two flags FALSE | counts are set only when the read succeeded | yes |
| the other seven reads | no entry: predicted to change no input | they fill 17 columns, none in `rule_inputs` | yes |

The rule inputs no forced read can reach (`cran_checks`, `cran_flavors`, `cran_deadline_read`)
are modelled offline only, by two changes in the rule check's part 2.

### (iv) `cols` in the measuring script against the columns read from the CSV

| reader | columns it reads | missing from the CSV | agrees? |
|---|---|---|---|
| the rule | 26 | none | yes |
| the table script | 38 | none | yes |
| the forced-failure check | 7 and `rule_inputs` | none | yes |
| the rule check | `rule_inputs` and the columns its cases name | none | yes |

58 names in `cols`, none repeated; the CSV's header is those 58 and the rule's three. Twelve
columns are written that no script reads, the releases and tags among them.

### (v) `ROLES` and `VERDICT` against the candidate list

| member | this side | other side | agrees? |
|---|---|---|---|
| `ROLES` | 8, in order | 8 roles in the candidate list, in the same order | yes |
| `VERDICT` | 37 keys | 37 candidates, same order, none missing or extra | yes |
| tables in the document | 8 and `clauses` | `ROLES` and `clauses` | yes |

### (vi) `ways` against what the write-up says was compared

| member | script | `dependencies.md`:191-193 | log README | agrees? |
|---|---|---|---|---|
| `tools::sha256sum` | yes | base R | base R | yes |
| `digest::digest` | yes | digest | digest | yes |
| `openssl::sha256` | yes | openssl | openssl | yes |
| `secretbase::sha256` | yes | secretbase | secretbase | yes |
| `cli::hash_file_sha256` | yes | named | cli | yes |

### (vii) the mutation table against the clauses of `rule_apply`

Every clause that writes to `out` or `untested` has at least one entry (22 writes, each with
an entry that removes or blocks it), and `101 of 101` on a fresh run. The branch conditions
below have no entry. Each was removed in a copy and the rule check run without its part 1.

| branch with no entry | the check | changes an answer the scripts can write? |
|---|---|---|
| `!blank(row$repo_named)` before "the repo could not be read" | notices | |
| which licence is read, CRAN's or the repository's (two ways) | notices | |
| `on_cran \|\| found` around the unmaintained clause | notices | |
| `on_cran \|\| found` around the licence clause | does not notice | yes: a row with no source read gains "licence" in untested |
| `on_cran \|\| found` around the separate-installs clause | does not notice | yes: the same row gains "separate installs" |
| each alternative of the three unread flags | does not notice | no: the script sets all three from one read |
| each alternative of the unread CRAN checks | does not notice | no: an empty `cran_checks` and zero flavours come together |
| `yes(row$commits_read)`, and `!blank(row$commits_people)` | does not notice | no: the count is set exactly when the read succeeded |
| `!on_cran`, and the blank test, in `old_cran` | does not notice | no: off CRAN the date is always empty |
| the word joining two separate installs | does not notice | wording only; no known answer has two |

### (viii) `flk_families` against the places that repeat it

| stem | `flk_families` | `_pkgdown.yml` | `test-names.R` | CLAUDE.md's table | issue |
|---|---|---|---|---|---|
| `index` | 1st | `starts_with("flk_index_")` | `flk_index_read` | row 1 | #4 |
| `check` | 2nd | `starts_with("flk_check_")` | `flk_check_views` | row 2 | #5 |
| `organise` | 3rd | `starts_with("flk_organise_")` | `flk_organise_rename` | row 3 | #6 |
| `derive` | 4th | `starts_with("flk_derive_")` | `flk_derive_resize` | row 4 | #7 |
| `sheet` | 5th | `starts_with("flk_sheet_")` | `flk_sheet_tile` | row 5 | #8 |

All agree, in order. A test holds the selectors to the vector; nothing holds CLAUDE.md's
table or the issue titles, and both agree today.

## Findings

Nine. Two sit inside round 2's fixes, and a third in part. None moves a verdict or a
`rule_out` cell.

1. **[severity: bug]** `planning/active/findings.md:170-172` — "The rule check itself changed
   three times after it", the third being that it lists the requirements the rule has no word
   for. Two commits after the first measurement touch the rule check: the one that builds the
   base row, and round 1's fix, which adds two known answers. The listing of unmatched
   requirements is in the amendment commit, which is the parent of the commit that first adds
   the CSV, and line 133 of the same file places it there. (inside a round-2 fix: yes; the
   sentence was written by it)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

2. **[severity: bug]** `planning/active/findings.md:91-93` — "forced-failure check +44 -16",
   given as measured "at the end of the second review round". Against the sibling's scripts at
   the commit named, the file is +62 -16 in the commit that wrote this sentence and at `HEAD`.
   +44 -16 is the file as round 1 left it: the same commit then added the three cells and the
   complement test. The other five pairs hold (+35 -6, +25 -5, +78 -4, +21 -3, +56 -55).
   (inside a round-2 fix: yes)
   - **Rule:** code-check.md "The probe is broken before the world is" ; code-check.md "One
     fact derived twice"

3. **[severity: bug]** `research/boundary.md:86` — "Four of the 12 are used only that way"
   (passed by name). In the search output the session saved, three of the issue's four are:
   `document_all`, `folders` and `paths_to_copy` have no direct call among 46, 79 and 51
   sites. `amalg_cv` is called directly at 2 of its 14 sites, in two repositories. The
   paragraph says the inventory behind the issue's count was unreliable and then repeats its
   split. Going the other way, `resize_convert`, one of the issue's eight "called directly",
   is passed by name at 10 of its 13 sites. No committed file can show either, which is
   finding 9. (inside a round-2 fix: no)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

4. **[severity: bug]** `data-raw/dependencies_fail_check.R:187-188`, with `:109`;
   `data-raw/logs/dependencies_measure/README.md:13-14`; `planning/active/findings.md:156-158`
   — the check ends "10 that fill a column each failed for real on 3 candidates", and its
   committed log, a few lines above that, reads "downloads: made to fail 2 time(s)": the
   downloads read is not made for a package off CRAN. The line prints `length(pkgs)`; the
   count measured, `got$forced`, is tested only against zero. So a pattern that matched one
   repository of three would also end "on 3 candidates", and for the two reads with neither a
   model nor a cell (releases, tags) nothing else would say so. The README widens it to "each
   of the measuring script's reads", where 10 of 12 are forced. (inside a round-2 fix: no)
   - **Rule:** code-check.md "One fact derived twice"

5. **[severity: bug]** `data-raw/dependencies_fail_check.R:8` — "it runs the measuring script
   thirteen times on three or four candidates". Thirteen is right (one untouched, ten reads,
   two for the same-owner group). Every run here is on three: `pkgs` has three and `peers` has
   three. "Or four" is the sibling's same-owner group, which has four, and the sentence came
   over with the copy. (inside a round-2 fix: no)
   - **Rule:** code-check.md "Documentation Staleness"

6. **[severity: bug]** `planning/active/findings.md:97` — "Every script: the header names this
   issue and says where the script was adapted from." Five of the six adapted scripts name #3.
   `data-raw/dependencies_rule.R` says where it was adapted from and names no issue, in its
   first commit and now. (inside a round-2 fix: no)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

7. **[severity: fragile]** `data-raw/dependencies_rule_mutate.py:15-16`, with
   `data-raw/dependencies_rule.R:90` and `:148` — the docstring says what is not in the table
   is left out "because they change no answer the scripts can produce". Two branch conditions
   have no entry and do change one: `if (on_cran || found)` around the licence clause and
   around the separate-installs clause. With either made always true, the rule check without
   its part 1 still passes, and the row the measuring script writes for crate when its repo
   read fails goes from "untested: the repo could not be read" to that plus "licence", or plus
   "separate installs". Nothing notices because part 2 asks only that the named mark is
   present, and the one known answer with no source read keeps its licence and its dependency
   count. Seven more conditions with no entry go unnoticed and change nothing the script can
   write (Enumeration B, vii); they are not in the "Equivalent" list either. (inside a round-2
   fix: no)
   - **Rule:** code-check.md "Restore the bug and prove the guard fires"

8. **[severity: fragile]** `data-raw/dependencies_fail_check.R:60` and `:62`, with `:138` and
   `:148` — column 6 holds two reads' results, "test files; coverage". The tree read is held
   to it by the substring "not read;" and the coverage read by "; not read", and a listed
   cell is left out of the complement. So "not read; not read" satisfies both: a coverage
   failure that also emptied the test-file count, or a tree failure that also emptied the
   coverage, passes. Run on the check's own comparison: both return TRUE for that cell against
   crate's untouched "26; none published". Neither half is a rule input, so the model does not
   hold them either. The other listed cells are whole-cell values or are also held by the
   model. (inside a round-2 fix: in part: the exemption of listed cells is round 2's; the two
   texts are round 1's)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

9. **[severity: fragile]** `research/boundary.md:82-88`, `:94-110` and `:121-123`;
   `planning/active/findings.md:55-73` and `:186-187`; `planning/active/progress.md:16`;
   `research/dependencies.md:345-348` — fourteen rows of Enumeration A have no committed
   producer. The largest is the callers column: two numbers for each of 22 functions, the
   count of 16 that corrected the issue, and the sentences built on them, from a search whose
   output is in no tracked file. A recount of the output the session saved agrees with the
   column, bar one call site for two functions, so nothing here is contradicted except finding
   3. Two figures of the method no longer reproduce: 183 clones (177 of 184 one level down
   today) and 352 code-search hits (336 today). The durations were not timed in this round,
   and one differs between the write-up ("under a minute") and the script's own docstring
   ("about a minute"). (inside a round-2 fix: no)
   - **Rule:** none

## Checked and holding

- **The committed artifacts are current.** The fail-check log is the last run's output with
  its blank lines removed, made after the script's last change; the measuring log and the CSV
  are from the measuring script as it stands; the mutation and checksum logs reproduce; the
  document's tables are what the table script writes.
- **Round 2's fixes, read first.** The six cells for a failed repo read are the six that
  change off CRAN; the complement covers columns 2 to 8 for each read with a cell; the
  checksum script stops unless all five ways ran; the breaking-changes list matches the 13
  files line by line; the README's naming line has the fourth log.
- **Public text.** The organisation's 76 private repository names as whole words, with
  "camera-trap" removed from each line first so it cannot hide a second name, and the nearest
  neighbours' names and prefixes, hosts and home paths as substrings: no hit in the 27 changed
  files other than `CLAUDE.md`, in the bodies of #3 to #8 fetched again, or in the branch's
  commit messages. Nothing below CLAUDE.md's marker moved.
