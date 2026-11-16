# Code-check round 4 (branch review, 2026-11-16 UTC)

Reviewed at `848bf2f`: the fixes made after round 3 (`git diff 7cfbc57..HEAD`, 15 files, round
3's own file left out of the statement count), the new `data-raw/callers_count.py` with its log
and README, and round 3's rows that the fixes could have moved. Every command that wrote a file
ran in a detached worktree of `HEAD`, removed afterwards; the checkout was clean before and
after. Nothing was installed and nothing was timed. `dependencies_measure.R` and
`dependencies_fail_check.R` were not run.

Run here, in the copy: the callers script (its log reproduces the committed one byte for byte),
the rule check (passes, 87 of 87), the mutation table (103 of 103, the committed log's line),
the table script (rewrites the document to the same bytes), the checksum script (same log),
`devtools::test()` (`FAIL 0 | WARN 0 | SKIP 0 | PASS 6`). Read-only, against the clones: an
independent recount of every caller (a different parse), a plain `git grep` spot check of five
functions, and probes of what the script skips.

Seven findings. One is a counting bug in the new script that leaves a repository with 43 call
sites out of the log; four are statements written by round 3's fixes that a source contradicts.
None moves a verdict or a `rule_out` cell.

## Checklist read

- `code-check-python.md`: in full (8 headings).
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows skipped), and in
  full "Do not edit files a long test run is reading", "A preview flag is only safe if it
  previews", "Documentation Staleness", "An ordered dispatch makes severity ordering
  load-bearing, and nothing enforces it", "An assertion that matches an interpolated value
  cannot see the claim around it", "A pluralisation marker takes the quantity of whatever was
  substituted last". 18 of 38 headings not read.
- `code-check-shell.md`: 11 of 71 in full: "`git diff a..b` compares TIPS", "git pathspec
  excludes: use the long form", "Paths", "On a fork, `main` may track upstream by design", "Git
  plumbing calls whose default answers a different question", "A verification command can be
  shadowed by a shell function or alias", "`grep -c` prints the count AND exits 1 when it is
  zero", "A failed `git fetch` leaves the comparison you make next reading stale refs", "A fetch
  can fail and still deliver the commit", "`git worktree prune` deregisters every missing
  worktree in the repo", "A Python CLI redirected to a log writes nothing until it exits". 60
  not read.
- `code-check-r.md`: 12 of 121 in full: "`$` on a list partial-matches", "`nzchar(NA)` is
  TRUE", "`paste()` with a zero-length argument returns length ONE", "`strsplit()` drops a
  trailing empty field", "`identical()` on two reader results tests the reader", "`match()`
  treats NA as a matchable VALUE", "`[[` on a named ATOMIC vector with an absent key",
  "`tempfile()` lives in the session tempdir", "Rscript reads a script as it runs",
  "`system2(stdout = TRUE)` warns on a non-zero exit", "`ifelse()` with an all-NA test",
  "`sub()` takes one replacement". 109 not read.
- `code-check-spatial.md`: none (0 of 94): the diff holds no spatial code.

## Job 1

### `data-raw/callers_count.py`

**It reproduces.** Run in the copy against the same directory of clones and the same fpr
checkout (`b2806d6`), its log is byte-identical to the committed one and its stdout is the log.

**The rule, recounted another way.** I parsed `git grep -z` output (so a colon in a path cannot
split a row), took names with a pattern that cannot end in a dot, tracked whether each
`.Rmd`/`.qmd` line sits inside an R chunk, and applied the documented rule. All 22 rows agree
with the log in all six count columns. Shapes of the 901 call-shaped hits on code lines: 690
direct (671 written `fpr::`), 211 passed by name, of which 55 stand on a line of their own
after `fpr::` and before a comma. Eleven code-line mentions are definitions (`name <-
function`), two are help lookups (`?fpr::name`), and 25 follow a backtick.

**Spot check by plain `git grep`**, over every distinct origin, counting `name(`, `name,` and
`name)` on lines of `.R`, `.Rmd` and `.qmd` files that do not start with `#`, are not after a
backtick and are not a definition:

| function | repositories, sites | the log |
|---|---|---|
| `time_prep` | 5, 5 | 5, 5 |
| `qa_missing_all` | 8, 8 | 8, 8 |
| `rotate` | 1, 1 | 1, 1 |
| `sort_plan` | 5, 5 | 5, 5 |
| `qa` | 14, 37 | 13, 36, and 1, 1 for a local copy, which this check does not separate |

**Where it counts wrongly (finding 1).** `git grep` exits 1 for no match and 128 for an error,
and the script takes any non-zero exit as "no hit". Six of the 175 origins it reports as read
have an `origin/HEAD` that still names `origin/master`, a ref that no longer exists in the
clone; the search fails with `unable to resolve revision` and the clone is skipped without a
word, and without the fetch. The remote of all six answers `main` as its default branch. One of
the six, named for 2022, holds 43 call sites of seven fpr photo functions on `origin/main`,
which is level with its remote.

**Where its rule counts something that is not a call (finding 3).** A name inside a quoted
string counts. One repository is among the callers of `rename` only through two test
descriptions.

**Asked about, and not reached by today's clones:**

- *`row.split(":", 3)`.* A ref cannot hold a colon (git refuses one in a ref name). A path can:
  the row would then be cut at the path's colon, the extension test would fail and every hit in
  that file would become a mention, with no error. No path among the hit rows holds a colon,
  and none is one git quotes. `splitlines()` also splits a row at a form feed or a lone
  carriage return; my recount split on newlines only and agrees.
- *A name that is a prefix of another.* The match is greedy, so `fpr_photo_qa`,
  `fpr_photo_qa2` and `fpr_photo_qa_df` are three names, as are `paths_to_copy` and
  `paths_to_copy_phase2`; the recount with another pattern and the plain grep both agree. The
  dot in the character class would turn `fpr_photo_qa.` at the end of a sentence into a name
  fpr does not export. No hit is one: the five non-export names are two functions, two
  internal objects of one package, and one branch name in a data file.
- *De-duplication by origin* compares the URL as written, lower-cased, without `.git`. An ssh
  and an https URL for one repository would count twice. All 183 clones with an origin use one
  spelling: 176 distinct either way, 175 without fpr, which is the log's figure. Five origins
  have more than one clone (seven extra clones); the first in name order is the one read.
- *No `origin/HEAD`.* One directory: it has no remote. It is counted and printed.
- *A bare name passed without `fpr::` on a line of its own* would be a mention under the rule.
  No hit has that shape.
- *The fetch's result is not checked.* The log says "as last fetched", which covers it.
- *The log names no repository and no path.* It prints export names, counts and years only. No
  clone's or origin's name (181 checked as whole words) is in the log, its README or the
  script.
- *After this branch merges*, flick's own default branch will hold the log, which names all 22
  functions, so the next run's "repos that only mention it" column rises by one for 21 of
  them. No quoted number is taken from that column.

### `data-raw/dependencies_fail_check.R`

- **`holds()`**, exercised offline on fifteen inputs. A right cell passes and a wrong one fails
  for: the tree read and the coverage read on column 6, both ways round ("not read; not read"
  fails for each, which is round 3's finding 8 closed); a cell with no "; " (fails); a `part`
  beyond the length (fails); a part count that changes (fails); an empty or missing cell
  (fails); a cell that already read "not read" untouched (fails); a whole-cell entry.
  - *FALSE for a right cell:* `shown(8, "compiled: not read", "off CRAN", part = 2)`. The
    table script prints the unread flag and the named needs as one part, joined by a comma,
    so the other off-CRAN candidate of this survey would print `95; compiled: not read, GDAL`
    and fail. Finding 6.
  - *TRUE for a wrong cell:* only a cell with a trailing "; ", which `strsplit()` drops. The
    table script cannot print one.
- **`asked_of`** is right for all ten reads on these candidates. In the measuring script one
  read, the download count, sits in the branch a package off CRAN never reaches; the other
  nine are made for every candidate whose repository is named, on CRAN or off, and all 30
  candidates name one. The committed log agrees: nine reads failed 3 times and downloads 2.
  A candidate with no repository named would make the count wrong for nine reads; none of the
  three is one.
- **The forced-count assertion and the last line** read `got$forced` and the untouched run's
  `on_cran`, not the length of a list, which closes round 3's finding 4.
- **The header:** thirteen runs is right (one untouched, ten reads, two for the same-owner
  group), and each group has three candidates.
- **The committed log is a real run of this version.** It equals the output the authoring
  session saved from a run that started after the commit that last changed the script, with
  blank lines removed, and the script has not changed since that commit.

### `dependencies_rule_check.R` and `dependencies_rule_mutate.py`

- The new known answer gives `out` "no public source read" and `untested` "the repo could not
  be read" from the rule as it stands, by reading: neither `on_cran` nor `found` holds, so the
  licence and separate-install clauses do not run. 87 of 87 on a run.
- Each new mutation entry's text is found once in the rule, and both are noticed: 103 of 103,
  103 distinct keys in the source.
- The docstring's new sentence is true of the file: three "Equivalent" lines, and the
  conditions round 3 listed with neither an entry nor a line there are, by that sentence, gaps.

## Job 2 (table and counts)

Every added or changed line of prose in the fixes. Line numbers are at `HEAD`. "The log" is the
callers log unless a row says otherwise.

### research/boundary.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| boundary.md:5-6 | the callers script produces who calls them; its log is under `20261116_*` | HOLDS | the file is there; the script reproduces it |
| :82 | fpr exports 22 `fpr_photo_*` functions | HOLDS | fpr's `NAMESPACE` at `b2806d6`; the log's first line |
| :82-83 | the script counts who calls each on the default branch of every repository cloned where it ran | CONTRADICTED | six clones with a stale `origin/HEAD` are searched nowhere and counted as read; one holds 43 call sites on its default branch. Finding 1 |
| :83-84 | the log is where the numbers below come from | HOLDS | all 22 functions' cells compared with the log by script: equal |
| :84-85 | sixteen have a caller: the 12 the issue names and four more | HOLDS | the log's "with a caller: 16 of 22"; the 16 less the four named are the issue's twelve |
| :85-86 | `sort_metadat`, `sort_plan`, `time_prep` are called in five repositories each, all named for 2021 or 2022 | HOLDS | the log; each of the five names carries 2021 or 2022 (measured). On the skipped clone's default branch a sixth, named for 2022, calls all three (finding 1) |
| :86 | `rotate` is called once, in one named for 2023 | HOLDS | the log |
| :87-88 | the issue's count of 12 was taken by searching for `name(` | NO PRODUCER | as in round 3: nothing committed records the earlier method |
| :88-89 | five of the sixteen are only ever passed by name, named | HOLDS | the log's "passed by name only" line |
| :90 | `amalg_cv` is passed by name at 16 of its 18 call sites | HOLDS | 2 direct and 16 by name |
| :92-94 | some older repositories define their own copy; the log counts calls of it apart | HOLDS | the log's last two columns are non-zero for four functions; the script's `copies` |
| :94-95 | `change_ext` has no caller and three such calls | HOLDS | the log: 0, and 3 calls in 2 repositories |
| :97-98 | what "callers" is; a count is of the clones on one machine, as last fetched | HOLDS | the script. One of the 11 repositories counted for `rename` holds the name only in quoted strings (finding 3) |
| :100-118 | the callers column, 22 functions in 17 rows | HOLDS | each equals the log |
| :129 | the search matched five names fpr does not export | HOLDS | the log's last line; the five listed here by the script's own pattern |
| :129-132 | two of them are a rotate under an older name and a function that shortens names | HOLDS | fpr's history renames `rotate` from the first; the second is defined and called in report scripts. "Read by hand" has no record |

### planning/active/findings.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| findings.md:55-56 | counted by the script; the log holds the numbers; `boundary.md` quotes it; the method is in the header | HOLDS | read |
| :58 | 16 of 22 have a caller; the log names the six that have none | HOLDS | the log |
| :59 | the issue's split was taken by searching for `name(` | NO PRODUCER | as `boundary.md`:87 |
| :59-60 | its four "named" are passed to `purrr::map()` | HOLDS | every by-name hit of the four is inside `purrr::map(` or `map(` (measured on the hit lines and the lines above them) |
| :60-62 | four it left out are called in repositories named for 2021 to 2023: three in five each, `rotate` in one | HOLDS | the log; each calling repository's name has a year |
| :63-65 | the first count differs from the log in a few cells, because it counted a local copy's call as fpr's and missed a name passed on a line of its own | CONTRADICTED | 11 of the table's 17 rows changed. Ten fell, and nine of the ten have no local copy in the log; a missed call can only make a first count lower. Finding 2 |
| :65 | the script does neither | HOLDS | local copies are counted apart; 55 by-name hits on a line of their own are counted |
| :65-66 | a reviewer asked for a committed producer | HOLDS | round 3, finding 9 |
| :67-68 | code search named two repositories that are not cloned; they are not in the count | NO PRODUCER | nothing committed holds the search; known and accepted |
| :85-87 | no line counts are given; the copy is not in this repository | HOLDS | none of the old figures is left in the file; no sibling copy is tracked |
| :88-90 | counts were written twice and were wrong twice | HOLDS | round 2's finding; round 3's finding 2 |
| :90-91 | what differs is described below and in `research/dependencies.md` | HOLDS | as a pointer. The list there now lacks three differences (finding 7) |
| :152-154 | 12 reads; each of the 10 that fill a column failed on every one of the three it is made for, downloads on two | HOLDS | the fail-check log |
| :164-165 | changes to the rule after the first measurement are the commits `git log bfc8e0e.. -- data-raw/dependencies_rule.R` lists | HOLDS | two commits; the measuring commit itself did not touch the rule |
| :165-166 | the one that changes a clause makes `Perl5` count as Perl | HOLDS | round 1's fix; the other changes one header comment line |
| :166-167 | the rule check recomputes the stored columns on every run and they match | HOLDS | run: 30 rows match |
| :167-168 | the same command on the rule check lists the changes to the check | CONTRADICTED | it lists two commits. The check's first change after the first measuring run, the built base row, is in `bfc8e0e` itself, which `bfc8e0e..` leaves out. Finding 4 |
| :206 | round 3's file | HOLDS | present |
| :211-213 | 211 statements: 190, 7 and 14 | HOLDS | round 3's Counts |
| :213-214 | Enumeration B: eight lists, all agree | HOLDS | eight tables in round 3's file |
| :215-216 | each contradicted statement is corrected or replaced by a pointer | HOLDS | seven walked: six corrected; the seventh is the pointer at :167-168, which is finding 4 |
| :216-219 | each unproduced number either has a producer now or is gone | CONTRADICTED | of round 3's 14 rows, "the top 250 lines of each NEWS file" (:182) is still there with no producer, and so is "two repositories" (:67). Finding 5 |
| :220 | a cell holding two reads' results is held part by part | HOLDS | `holds()`, exercised |
| :221-223 | against a copy whose table script prints coverage as unread whenever the tree was, the check fails, with that message | HOLDS | `holds()` returns FALSE for that cell offline and the format string gives the quoted words; the session's saved output has the line |
| :223-224 | the check counts how many candidates each read failed on, and its last line says so | HOLDS | script and log |
| :224 | two rule conditions that had no mutation entry have one | HOLDS | 103 entries; both noticed |

### planning/active/progress.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| progress.md:27 | round 2: 6 findings, 5 inside round 1's fixes; five fixed | HOLDS | round 2's and round 3's files |
| :28 | the sixth (two statements) was corrected wrongly and fixed in round 3 | CONTRADICTED | one of the two is gone; the other is the pointer of finding 4, wrong a third time |
| :29-30 | round 3: 211 statements, 21 not holding, 9 findings, 2 inside round 2's fixes | HOLDS | round 3's file |
| :31 | four review agents: a plan review and three rounds | HOLDS | four files, when written; this round is a fifth |

### The log READMEs

| file:line | statement | verdict | how checked |
|---|---|---|---|
| dependencies_measure/README.md:12-15 | each read that fills a column, made to fail on every one of three candidates the read is made for | HOLDS | the log: 3 for nine reads, 2 for downloads |
| :15 | its last line gives the counts | HOLDS | the log's last line |
| callers_count/README.md:3-4 | counts the callers on the default branch of every clone in one directory | CONTRADICTED | finding 1 |
| :6-8 | each log: the clones read, then a row per function with five things | HOLDS | the log. Its last two columns, for local copies, are not described |
| :9 | no repository is named | HOLDS | 181 names checked |
| :9-10 | a count is of the clones on that machine, as last fetched | HOLDS | the script |
| :12-13 | `research/boundary.md` quotes them | HOLDS | read |
| :15 | the name pattern, from 2026-11-16 | HOLDS | the one file |

### Script headers and docstrings

| file:line | statement | verdict | how checked |
|---|---|---|---|
| callers_count.py:5-6 | for every clone one level down it reads the default branch as last fetched (`origin/HEAD`) | CONTRADICTED | finding 1 |
| :6 | after fetching each clone that has a hit | HOLDS | code; the fetch's exit status is not read |
| :6-8 | tracked files outside `docs/` and `renv/`; html, json and lock files left out | HOLDS | the pathspecs; `docs` and `renv` at the top level |
| :8 | fpr is left out; two clones of one origin count once | HOLDS | 183 clones, 176 origins, 175 without fpr |
| :10-13 | when a hit is a call | HOLDS | `kind()`; an independent recount gives the same 22 rows. A quoted string is not excluded (finding 3) |
| :15-17 | a call of a local copy is counted apart | HOLDS | `defined_here()` and the loop |
| :19-20 | it writes counts only; no repository is named | HOLDS | every printed line read |
| :20 | a year is the four digits in a calling repository's name | HOLDS | the pattern, `20` and two digits. 5 of the 20 calling repositories have none |
| :21 | `research/boundary.md` quotes this log | HOLDS | read |
| dependencies_fail_check.R:8 | thirteen runs, on three candidates | HOLDS | thirteen calls of `measure()`; three in each group |
| :8-9 | a few minutes in all | NO PRODUCER | not timed; a duration the same fix removed elsewhere |
| :50-52 | a cell can hold two results; `part` must read exactly `text` and the other parts as they did | HOLDS | `holds()`. "Exactly" is what finding 6 is about |
| :69-70 | every read is made for all candidates, but download counts are asked of CRAN alone | HOLDS | the measuring script, for candidates that name a repository; all 30 do |
| dependencies_rule.R:5 | names #3 | HOLDS | all six adapted scripts now name it |
| dependencies_rule_check.R:283 | one mark, not three | HOLDS | of `untested`: one mark, where the two defects together would give three |
| dependencies_rule_mutate.py:15-17 | what is not in the table; a condition with no entry and no line is a gap | HOLDS | three "Equivalent" lines |
| research/dependencies.md:345 | the measuring script needs the network and writes the CSV and a log | HOLDS | script |
| :346-347 | the rule check and the mutation table are offline | HOLDS | both run here with no network call in their text |

### Counts

72 statements: 61 HOLD, 7 are CONTRADICTED, 4 have NO PRODUCER. By file: `boundary.md` 16
(14, 1, 1); `findings.md` 26 (21, 3, 2); `progress.md` 4 (3, 1, 0); the two log READMEs 8
(7, 1, 0); script headers and the run comments 18 (16, 1, 1).

The 7 contradicted rows are finding 1 (three rows: the write-up, the README and the docstring
say one thing), finding 2, finding 4 (two rows) and finding 5. The caller numbers in
`research/boundary.md` each equal the log.

The two commit messages since round 3 were read as statements too. Both hold against their own
diffs, with one note: "durations ... are gone" is true of the files that commit changed, and
three script headers still give one (`dependencies_fail_check.R`:8-9, rewritten one commit
earlier; `dependencies_rule_mutate.py`:12; `dependencies_rule_check.R`:1).

## Job 3 (table and counts)

Round 3's rows marked HOLDS whose subject is a file changed since `7cfbc57`. The first column
is round 3's reference; where the line has moved, the line at `HEAD` follows it.

| round 3's row | statement | verdict at HEAD | how re-measured |
|---|---|---|---|
| dependencies.md:4-6 | written by the measuring script, the table script and the rule file | HOLDS | table script re-run: same bytes; rule columns recomputed from the CSV: 30 rows match |
| dependencies.md:7 | logs under the `20261116_*` prefix | HOLDS | four logs in that directory, two rewritten since |
| dependencies.md:27 | the rule bars 3 of the 30 | HOLDS | the rule's text changed in one comment line; recomputed columns match the CSV |
| dependencies.md:28 | no clause untested; each "use" passed every clause | HOLDS | the table script's guard ran and exited 0 |
| dependencies.md:48-50 | the rule last changed for a clause in the commit before the one that first adds the CSV | HOLDS | `git log`: that commit is the parent |
| dependencies.md:50 | one later change (`Perl5`) moved no cell | HOLDS | two later commits now touch the file; the second changes one header comment line |
| dependencies.md:99-111 | every requirement with no word is classed | HOLDS | the rule check's part 5 prints what it printed in round 3 |
| dependencies.md:113-114 | one optional requirement left out | HOLDS | part 4, the same line |
| dependencies.md:319 | six scripts adapted | HOLDS | six |
| dependencies.md:322-335 | nine differences from the scripts as copied | HOLDS | each of the nine is still a difference. The list is no longer all of them: finding 7 |
| dependencies.md:329-331 | the forced-failure check holds each failed read to its own cells and every other cell to the untouched run | HOLDS | the script, now part by part; the complement is unchanged |
| dependencies.md:353-355 | the table script refuses a "use" the rule bars | HOLDS | unchanged script; ran |
| boundary.md:3-6 | fpr's photo functions at `b2806d6` | HOLDS | the checkout is at that commit; its four photo files and `NAMESPACE` do not differ from its default branch |
| boundary.md:82 | fpr exports 22 | HOLDS | `NAMESPACE` |
| boundary.md:94-110, now :100-118 | what the old code assumed or got wrong, 17 rows | HOLDS | every cell but "callers" is identical to the file at `7cfbc57`, row by row |
| research/README.md:9 | fpr's 22 photo functions; one open question | HOLDS | 22 names in the table; one "Open question" heading |
| log README:16-17 | the mutation log is how many restored defects the check noticed | HOLDS | re-run: the committed line, 103 of 103 |
| log README:23-26 | four log names | HOLDS | four files; the callers log has its own directory and README |
| CLAUDE.md:18-21 | the research files; 22 | HOLDS | as above. Nothing above the marker quotes a caller count |
| findings.md:102-103, now :98-99 | eleven known answers for the CRAN clause in place of three | HOLDS | 11 at `HEAD`, 3 in the copy round 3 saved |
| findings.md:104-105, now :100-101 | one mutation entry follows the new text and five are added | HOLDS | the six entries for that clause at `HEAD`. The table has 103 entries against the copy's 89; the sentence is about one clause |
| findings.md:106-107, now :102-103 | the three candidates and the same-owner group | HOLDS | `pkgs` and `peers` |
| findings.md:131-134, now :127-130 | the rule check's part 5 lists these | HOLDS | run |
| findings.md:145-147, now :141-143 | no candidate is on CRAN with no repository; the base row is built | HOLDS | the CSV; the check |
| findings.md:148, now :144 | 84 of 84; 99 of 99 | HOLDS | dated to the first measuring run. At `HEAD`: 87 and 103 |
| findings.md:158-159, now :154-155 | `rlang` and `cli` went to "not all read" | HOLDS | the re-made fail-check log, its two lines before the last |
| findings.md:181-182, now :177-178 | 86 of 86; 101 of 101 | HOLDS | dated to round 1. At `HEAD`: 87 and 103 |
| findings.md:183-185, now :179-181 | the tightened check fails on a planted defect, with that message | HOLDS | dated. At `HEAD` the same cell still fails `holds()`; the message's wording has since changed |
| findings.md:194-196, now :190-192 | it now lists all six cells and holds the complement | HOLDS | the script |
| findings.md:203-206, now :199-202 | run again: passes; fails on a second planted defect, with that message | HOLDS | dated. The committed log is now a later run's |
| progress.md:19-20 | phase 3: 84 of 84, 99 of 99 | HOLDS | dated |
| task_plan.md:62-63 | all 22 mapped, not only the 12 | HOLDS | 22 in the table. The plan quotes no caller count |

32 rows re-measured: all 32 hold, five of them as dated entries whose figures have since moved
(none is worded as present fact). The other 158 of the 190 could not have been affected. Their
subjects are the CSV and the measuring log, the candidates' NEWS files, the neighbours'
exports, the registry, issue titles, fpr's source, the names test and its pkgdown sections, the
candidate list, the checksum script and the plan, and none of those is among the 15 files that
changed: the fixes touched four scripts (one of them in a comment line only), one new script,
three logs, two READMEs and four prose files.

One statement round 3 did not enumerate was made false since, and it is the one the brief
names: four script headers say "What differs from that copy is listed in
research/dependencies.md". Finding 7.

Caller counts quoted anywhere else: `CLAUDE.md` above the marker and `task_plan.md` quote
none. Issue #3's body, edited after round 3, gives 22, 16, the twelve, the four and "six have
no caller", and each agrees with the log.

## Findings

1. **[severity: bug]** `data-raw/callers_count.py:88-89`, with `:79-82`, `:92-93` and
   `:123-124` — a search that errors is taken for a search that found nothing. `git grep`
   exits 1 for no match and 128 for an error, and both tests are `returncode != 0`. Six of the
   175 origins the log calls read have an `origin/HEAD` that names `origin/master`, which is
   gone from the clone (the default branch was renamed and the old tracking ref pruned);
   `symbolic-ref` still answers, so the "no `origin/HEAD`" test passes, the first search fails
   with `unable to resolve revision`, and the clone is dropped before the fetch. The log's
   second line says one clone was not read; seven were not. Each remote's default branch is
   `main` (asked with `git ls-remote --symref`), each is a distinct repository, and one of the
   six, named for 2022, holds on an `origin/main` level with its remote 43 call sites of seven
   functions, by the script's own two functions: `pull_by_str` 31, `folders` 4, `qa` 4, and
   one each of `amalg_cv`, `sort_metadat`, `sort_plan` and `time_prep`, plus two calls of a
   local copy. So on the default branches of the clones `pull_by_str` is 15, 475 where the log
   and `research/boundary.md` say 14, 444; `qa` 14, 40; `folders` 15, 82; `amalg_cv` 14, 19;
   and `sort_metadat`, `sort_plan` and `time_prep` are called in six repositories each, where
   `boundary.md`:85-86 and `findings.md`:61-62 say five. A second of the six also has matches,
   all mentions as last fetched, and is behind its remote. The 16 of 22 does not move. Reading
   exit status 1 as no match and anything higher as unread, counted and printed, closes it; so
   does resolving the ref before searching. (inside a round-3 fix: yes, the script is new)
   - **Rule:** code-check.md "A guard that fails toward pass"

2. **[severity: bug]** `planning/active/findings.md:63-65` — "The first count here ... differs
   from the log in a few cells: it counted a call of a repository's own copy of a function as
   a call of fpr's, and missed a function passed by name on a line of its own." Against
   `research/boundary.md` at `7cfbc57`, 11 of the table's 17 rows changed. One rose
   (`amalg_cv`, 9, 14 to 13, 18), which a missed pass by name explains. Ten fell, by 1 to 12
   sites, and a missed call cannot make a first count higher; nine of the ten have no local
   copy in the log's own columns (`pull_by_str`, `document_all`, `paths_to_copy`, `qa_df`,
   `qa_missing_all`, `remove_dupes`, `rename`, `folders`, `resize_batch`). In the search output
   the authoring session saved, the excess is the call sites in a second clone of an origin
   already read, to the site, for eight of them (12, 3, 4, 4, 1, 8, 5, 5): the first count
   merged clones for repositories and not for sites. The sentence names two causes and leaves
   out the one that moved most of the cells. (inside a round-3 fix: yes)
   - **Rule:** code-check.md "The probe is broken before the world is"

3. **[severity: fragile]** `data-raw/callers_count.py:44-59` — a name inside a quoted string
   counts as a call. One repository, a sibling package, is among the 11 the log gives for
   `rename` through two test descriptions that name `fpr::fpr_photo_rename()`; it calls the
   function nowhere. Counting only code that runs, `rename` is 10, 36, where the log and
   `research/boundary.md`:110 say 11, 38. One of `qa_df`'s 35 sites is in a fenced block of an
   `.Rmd` that is not an R chunk. No other row moves: of 901 call-shaped hits, these three.
   The docstring states the rule as it is, so the log follows its rule; the rule is what
   over-counts, and "callers" in `boundary.md`:97-98 says repositories calling fpr's export.
   (inside a round-3 fix: yes)
   - **Rule:** code-check.md "A fixture that cannot reach the failure mode"

4. **[severity: bug]** `planning/active/findings.md:167-168`, with
   `planning/active/progress.md:28` — "The same command on
   `data-raw/dependencies_rule_check.R` lists the changes to the check." `git log bfc8e0e..`
   on that file lists two commits. The check's first change after the first measuring run is
   the built base row, which lines 141 to 143 of the same file describe, and it is in
   `bfc8e0e` itself, the commit the range starts after. For the rule the pointer is right,
   because that commit did not touch the rule. This sentence has now been written three ways
   ("once", "three times", a `git log` range) and each has been wrong; `progress.md` calls it
   fixed. (inside a round-3 fix: yes)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

5. **[severity: bug]** `planning/active/findings.md:216-219` — "Each unproduced number either
   has a producer now ... or is gone (line counts ..., how long a run takes, how many clones
   and search hits there were)." Walking round 3's 14 rows: ten have a producer or are gone.
   "The top 250 lines of each NEWS file" (line 182) is unchanged and has none; "two
   repositories" from the code search (line 67) has none, which is known and accepted; and the
   earlier search's method is still stated twice with none (`research/boundary.md`:87-88, and
   line 59). A duration also remains where the same fix rewrote one:
   `data-raw/dependencies_fail_check.R`:8-9 went from "about four minutes" to "a few minutes".
   (inside a round-3 fix: yes)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

6. **[severity: fragile]** `data-raw/dependencies_fail_check.R:63`, with
   `data-raw/dependencies_tables.py:112` — the tree read's cell in column 8 is held to part 2
   reading exactly "compiled: not read". The table script joins that flag and the candidate's
   named needs with a comma inside the one part, so the entry is right only for an off-CRAN
   candidate with no named need. The survey has two off-CRAN candidates: `crate`, which the
   check uses and which has none, and `bag`, whose row would print `95; compiled: not read,
   GDAL` (printed here by the table script from the CSV of record with the tree marked
   unread), and `holds()` returns FALSE for that correct cell. Round 3's substring test
   accepted it. The check passes today; it would report a correct table as wrong if `crate`
   gained a named need or the off-CRAN candidate were swapped. (inside a round-3 fix: yes)
   - **Rule:** code-check.md "A fixture that cannot reach the failure mode"

7. **[severity: bug]** `research/dependencies.md:317-337`, with the headers of
   `data-raw/dependencies_measure.R:4`, `dependencies_rule.R:2`, `dependencies_rule_check.R:3`
   and `dependencies_fail_check.R:4` ("What differs from that copy is listed in
   research/dependencies.md") — round 3's fixes added three differences from the scripts as
   copied and the list gained no bullet. Against the copy round 3 saved: the forced-failure
   check now requires each read to fail once for every candidate it is made for, where the
   copy tests only for zero and prints the list's length; the rule check has a known answer
   for a row with nothing read; the mutation table has two entries for the conditions around
   the licence and separate-install clauses. None belongs to a listed bullet: the conditions
   they test are the same in the copy's rule. The copy has the two gaps and the over-claiming
   last line too, so "three of these are defects in the scripts as copied" (line 337) would
   count more once they are listed. (inside a round-3 fix: yes, the fix changed the scripts
   and left the list)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Checked and holding

- **The committed artifacts are current.** The callers log, the mutation log and the checksum
  log reproduce; the document's tables are what the table script writes; the fail-check log is
  the saved output of a run made after the script's last change, with blank lines removed.
- **Round 3's findings 4, 7 and 8** are closed in the code: the last line and a new assertion
  read the count that was forced; both conditions have a known answer and an entry; each half
  of a two-part cell is held on its own.
- **Public text.** The organisation's 76 private repository names as whole words, with
  "camera-trap" removed from each line first, and hosts, home paths and addresses as
  substrings: no hit in the 15 files changed since round 3 or in the two commit messages. The
  same search finds 24 names above the marker in `CLAUDE.md`, which is exempt, so it can find
  one. The callers log, its README and the script name no clone.
