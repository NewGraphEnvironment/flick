# Code-check round 5 (branch review, 2026-11-16 UTC)

Reviewed at `c584532`: the fixes made after round 4 (`git diff 848bf2f..HEAD`, 11 files, round
4's own file left out of the statement count). Every command that wrote a file ran in a
detached worktree of `HEAD`, removed afterwards; the checkout was clean before and after.
Nothing was installed and nothing was timed. `dependencies_measure.R` and
`dependencies_fail_check.R` were not run. The callers script was run eight times in the copy
(once as committed, seven times against a mutated document); each run fetched the clones that
have a hit, as the script does. Everything else done to the clones was a read.

Three findings, all inside round 4's fixes. One is a check that can say "agrees" having
compared nothing; two are sentences round 4's fixes wrote. No count is wrong: the log, the
table and two recounts of my own agree for all 22 functions. None moves a verdict.

## Checklist read

- `code-check-python.md`: in full (8 headings).
- `code-check.md`: the prose of all 14 headings under Mechanisms (table rows skipped). The
  other 24 headings: index line only.
- `code-check-shell.md`: 10 of 71 in full: "`git diff a..b` compares TIPS", "git pathspec
  excludes: use the long form", "Paths", "Git plumbing calls whose default answers a different
  question", "A verification command can be shadowed by a shell function or alias", "`grep -c`
  prints the count AND exits 1 when it is zero", "A failed `git fetch` leaves the comparison
  you make next reading stale refs", "A fetch can fail and still deliver the commit", "A
  default `GIT_SSH_COMMAND` outranks the machine's own ssh choice", "A failed `cd` lets every
  later command run in the directory you were already in". 61 not read.
- `code-check-r.md`: none in full (0 of 121); the R change is one helper and one argument,
  read against the index lines for `strsplit()`, `identical()` and `system2()`.
- `code-check-spatial.md`: none (0 of 94): the diff holds no spatial code.

## Job 1

### (a) `data-raw/callers_count.py`

**It reproduces, and the check runs.** Run in the copy against the same directory of clones and
the same fpr checkout (`b2806d6`): exit 0, the log byte-identical to the committed one, and the
last line "research/boundary.md agrees with this count".

**The counts, recounted two ways.**

- *With R's own parser.* For each of the 160 `.R`, `.Rmd` and `.qmd` files with a hit, I took
  the file at the ref the script read, blanked every line outside an R chunk using knitr's own
  chunk patterns, parsed it, and classed each token: a `SYMBOL_FUNCTION_CALL` is a direct
  call, a `SYMBOL` standing as an argument of a call is passed by name, a name in a `COMMENT`
  or a `STR_CONST` is a mention, and a name assigned a function is a local copy. 158 files
  parsed; the two that did not (one syntax error, one unevaluated chunk holding prose) hold 22
  hits, read by eye. All 22 functions agree with the log in all five count columns: repos
  calling, called directly, passed by name, repos calling a local copy, calls of a local copy.
  The local copies per repository are the same set by both methods.
- *With a plain search that shares no code with the script* (own walk of the clones, own
  choice of ref with no network, `name(` on lines that are not comments, definitions or after
  a backtick): `time_prep` 6, 6; `qa_missing_all` 8, 8; `resize_batch` 10, 42; `rotate` 1, 1.
  The log's rows. It also reads 175 distinct origins.

**Each piece, read as code and probed.**

| piece | probe | result |
|---|---|---|
| `default_ref()`, no `origin/HEAD` | scratch clone made with `init`, `remote add`, `fetch` | asks the remote, returns `origin/feature/x` (a ref with a slash) |
| `default_ref()`, symref names a ref that is gone | today's clones | 4 of the 175 origins; each is read on the branch its remote names |
| `default_ref()`, remote's default never fetched | scratch clone | `''`: counted "not read" |
| `default_ref()`, remote unreachable (no network) | scratch clone | `''`: counted "not read". The four clones above would join it offline; none has a hit |
| first and second `git grep`, exit 1 | today's clones | 144 with no match, 3 with a match only in files left out; neither counted as a hit |
| a search that errors | scratch clone whose ref resolves and whose tree object is removed (`git grep` exits 128) | counted, log written with "1 whose search failed", exit 1 with "the counts above are short" |
| row parsing, ref with a slash | scratch clone | `row[len(head) + 1:]` cuts it right |
| `chunk_lines()` | 11 fence shapes on constructed text | right for `{r, eval=FALSE}`, `{r setup}`, `{R}`, an indented fence, four backticks; `{python}`, `{rcpp}` and a plain ```` ```r ```` block are not chunks |
| quoted-string test | 11 constructed lines | a name in a test description is a mention; a call after a balanced string is a call |
| the document check | seven mutations of the table, and an empty directory of clones | see the table below |

**The document check, mutated** (each run in the copy, the document restored after):

| mutation of `research/boundary.md` | exit | what it said |
|---|---|---|
| `qa_df` 9, 34 to 9, 35 | 1 | names `qa_df`, both values |
| grouped row 6, 6 to 5, 5 | 1 | names `sort_metadat`, `time_prep`, `sort_plan` |
| the row of three zeros to 1, 1 | 1 | names all three |
| grouped row also says `` `sort_plan` 0 `` | 1 | names `sort_plan` |
| grouped row loses `` (`interval_idx` 0) `` | 1 | names `interval_idx` |
| none, with an empty directory of clones | 1 | names all 16 functions that have a caller |
| the row for `rotate` deleted | **0** | "agrees with this count" |
| every name written in full (`` `fpr_photo_qa` ``) and every count set to 99, 99 | **0** | "agrees with this count" |

The last two are finding 1. Today the check reads 17 rows holding 22 functions, each once.
From another directory the run dies at the log write (`FileNotFoundError`) before the check;
from a directory that has the log folder and no `research/boundary.md` it exits 0 and prints
neither line.

**Can count wrongly, and does not on today's clones.** Same bar as the accepted limit on
quoted strings; listed so the limits are known, not as findings.

- *A path git quotes, or one holding a colon.* `git grep` prints a path with a non-ASCII
  character C-quoted (`"\303\251.R"`), which no longer ends in `.R`; a colon in a path cuts the
  row early. Every call in such a file becomes a mention, with no error (scratch clone: both).
  Of today's 1,447 hits, none is in such a path. `-z`, or `-c core.quotePath=false` with a
  split from the right, closes it.
- *Line numbers in `chunk_lines()`.* `str.splitlines()` also breaks at a form feed, a lone
  carriage return, U+0085, U+2028 and four more, and `git grep -n` counts newlines only. A
  U+2028 in prose above a chunk moves the script's numbering by one, and a call on the chunk's
  first or last line falls outside (constructed text). Of today's 106 chunked files with a
  hit, none has a line count that differs between the two. `split("\n")` closes it.
- *`origin/HEAD` that names a branch still in the clone and no longer the remote's default.*
  3 of the 175 origins (asked with `git ls-remote --symref`). The script reads the old branch,
  as its docstring says. The real default branch of each is in its clone and holds no match
  as last fetched.
- *An unclosed chunk followed by another header* drops the second chunk's lines; a chunk
  inside a block quote is not seen; a call in a trailing comment with no apostrophe before it
  counts; a longer name that ends in an export's name would match. The parser recount would
  differ if any of these touched an export's count, and it does not: none of the three longer
  names in today's hits ends in an export's name.
- *Two clones of one origin, the first unreadable:* the origin is marked seen before its ref
  is looked for, so the second clone is not tried. It is counted "not read", so it is not
  silent. None today.
- *`chunk_lines()` raising, or a byte that is not UTF-8 in a shown file:* not caught. The run
  dies with a traceback before the log is written, and the earlier log stays.

### (b) `data-raw/dependencies_fail_check.R`

`holds()` on eleven constructed cells, offline (the three functions lifted by text, nothing
run):

- Right cells pass: `35; compiled: not read` (the committed run's case), `35; compiled: not
  read, Perl` against `35; Perl` and against `35; compiled, Perl`, and a cell with a third
  part. Under the old exact test the second is FALSE, which was round 4's finding 6.
- Wrong cells fail: unchanged; part 1 changed too; the whole cell "not read"; "compiled, Perl".
- With `starts` two wrong cells pass: the named need dropped with the read (`35; compiled:
  not read` against `35; compiled, Perl`) and one that appeared. Not a finding: the words
  after the flag are `needs_named`, which `rule_columns()` computes from four columns that are
  all in `rule_inputs`, and the same loop compares every `rule_inputs` column with the
  untouched run. A changed need would stop the check there.
- No committed run reaches a part with words after the flag: the one off-CRAN candidate has
  none. The log is unchanged because the answer for that candidate is the same either way.

### (c) The four script headers

"The main differences from that copy are in research/dependencies.md." Holds: the section is
there and opens with those words.

### Offline checks, in the copy

`dependencies_rule_check.R`: passes, 87 of 87, "recomputed 30 rows ... all match".
`dependencies_rule_mutate.py`: 103 of 103. `devtools::test()`: `FAIL 0 | WARN 0 | SKIP 0 |
PASS 6`. The copy was clean after each.

## Job 2 (table and counts)

Every added or changed line of prose in the diff. Times of day skipped.

### data-raw/callers_count.py (docstring) and its log

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :5-8 | reads the default branch as last fetched, after fetching each clone that has a hit; docs/, renv/, html, json and lock files left out | HOLDS | read :43, :132-139 |
| :8-10 | default branch is `origin/HEAD`; where missing or naming a branch that is gone, the remote is asked | HOLDS | scratch clone with none; 4 of today's origins |
| :10-11 | a clone whose default branch cannot be found is counted as not read | HOLDS | two scratch clones return `''`; :127-129 |
| :11-12 | a search that fails stops the run with an error after the log is written | HOLDS | scratch clone, `git grep` exit 128: log written, exit 1 |
| :12 | neither is taken for "no caller" | HOLDS | the two probes above |
| :12-13 | fpr left out; two clones of one origin count once | HOLDS | read; 8 clones passed over today |
| :15-19 | the rule for a call | HOLDS | read :81-99, :151-155; the parser recount agrees |
| log :2 | 175 origins, 28 with a hit, 1 not read, 0 failed | HOLDS | reproduced; the one has no remote |

### data-raw/dependencies_fail_check.R and the headers

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :4, and three more headers | the main differences from that copy are in research/dependencies.md | HOLDS | the section at `research/dependencies.md`:317 |
| :8-9 | runs the measuring script thirteen times on three candidates, into temporary directories | HOLDS | read: 1 + 10 + 2 calls of `measure()`, three packages each, `tempfile()` |
| :53-54 | what else a package needs is listed after "compiled: not read" in the same part | HOLDS | `dependencies_tables.py`:112; the offline probe |

### research/boundary.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :82 | fpr exports 22 `fpr_photo_*` functions | HOLDS | fpr's `NAMESPACE` at `b2806d6`; log :1 |
| :82-83 | counts on the default branch of every repository cloned on the machine | HOLDS | within the script's stated scope: one clone has no remote and is reported |
| :83-84 | the script stops if the table below disagrees with them | CONTRADICTED in two cases | five mutations stop it; a deleted row and a reformatted table do not (finding 1) |
| :84 | Sixteen have a caller | HOLDS | log :26 |
| :85 | the 12 the issue names, and four more (`rotate`, `sort_metadat`, `sort_plan`, `time_prep`) | HOLDS | #3's body lists eight and four; the log's sixteen less those twelve |
| :86 | the log shows them only in repositories named for 2021 to 2023 | HOLDS | log years: 2023; 2021, 2022 three times. Per repository: all 1 + 6 + 6 + 6 calling repositories carry a year, each 2021 to 2023 |
| :86-88 | the issue's count was taken by searching for `name(` | NO PRODUCER | unchanged by this round; as round 4 recorded |
| :88-89 | the log lists the functions only ever passed that way | HOLDS | log :28, five names, each with 0 called directly |
| :91-93 | the log counts calls of a local copy apart | HOLDS | log columns 7 and 8 |
| :100-116 | 17 rows, 22 functions | HOLDS | each cell against the committed log, outside the script |

### research/dependencies.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :320-321 | the list is a summary | HOLDS | it says so |
| :321 | the scripts' history in this repository is the record | CONTRADICTED | the scripts' first commit already holds the list's first bullet; `findings.md`:84-86 says the copy is not here (finding 2) |

### planning/active/findings.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :58 | 16 of 22; the log names the six with none | HOLDS | log :26-27 |
| :60-62 | four left out as unused are called in repositories named for 2021 to 2023; the log has the counts | HOLDS | as `boundary.md`:86 |
| :63 | the first count was taken by an unsaved one-off search | NO PRODUCER | by its nature; not a finding |
| :64 | the two differ in most rows | HOLDS | the table at its first commit against `HEAD`: 12 of 17 rows |
| :163-164 | the rule changed once after the first measurement in a way that touches a clause: `Perl5` counts as Perl (round 1) | HOLDS | `git diff bfc8e0e..HEAD` on the rule file: one line outside comments, the Perl pattern, in the round-1 fix |
| :164-165 | the rule check recomputes the stored columns on every run and they match | HOLDS | ran it |
| :165 | no `rule_out` cell moved | HOLDS | the CSV at `bfc8e0e` against `HEAD`: 0 of 37 rows differ in `rule_out`, `rule_untested` or `needs_named` |
| :212-213 | the callers of each fpr function have a producer now | HOLDS | the script and its log |
| :213-214 | line counts, how long a run takes, and how many clones and search hits are gone from the write-up | HOLDS for the documents | no duration or clone count in `research/` or the planning files; see Job 3 for two script headers |
| :215 | round 4 found four of the rewordings wrong again | HOLDS | round 4's file: findings 2, 4, 5 and 7 |
| :226-227 | seven findings, all inside round 3's fixes; none moves a verdict | HOLDS | round 4's file: seven, each marked yes |
| :229-230 | clones whose `origin/HEAD` named a missing branch were counted as read and never searched | HOLDS | round 4's finding 1 |
| :230-231 | it now asks the remote, reports a clone it cannot read, and stops on a failed search | HOLDS | the probes in Job 1 |
| :232-233 | no longer counts a name in a quoted string, or outside an R chunk | HOLDS | 2 hits in test descriptions and 25 outside a chunk are mentions |
| :233 | the reviewer's recount and the corrected script agree | HOLDS | round 4's findings 1 and 3 give 15, 475; 14, 40; 15, 82; 14, 19; six each; 10, 36; one fewer for `qa_df`. The log's rows |
| :234-235 | it stops when a callers cell differs from its count | HOLDS for a cell it reads | finding 1 for the rest |
| :235-236 | it did, on nine functions | HOLDS | old log against new: nine functions' repositories or sites moved; seven table rows |
| :237 | four sentences round 3's fixes wrote were wrong again | HOLDS | round 4's file |
| :237 | each is now shorter and says less | CONTRADICTED for one of four | words before and after: 68 to 38, 64 to 44, 69 to 61, and the lead-in to the list of differences 28 to 46, with two claims added (finding 3) |
| :238 | the paragraph above the callers table no longer repeats numbers the log holds | CONTRADICTED | it keeps "Sixteen" (log :26) and "2021 to 2023" (the log's years column); it dropped three others (finding 3) |
| :238-239 | the list of what differs says it is a summary | HOLDS | `research/dependencies.md`:320-321 |
| :240-241 | the cell test now asks that the cell begin with the words, so a candidate that needs more passes | HOLDS | offline probe; no run has such a candidate |

### planning/active/progress.md

| file:line | statement | verdict | how checked |
|---|---|---|---|
| :26-29 | four rounds: 9; 6, five inside round 1's fixes; 9, two inside round 2's; 7, all inside round 3's | HOLDS | the four files: 9, 6, 9 and 7 tagged findings; "Five sit inside" in round 2's; two and seven marked yes |
| :30 | five review agents so far | HOLDS | one plan review and four round files |

### Counts

- Every callers cell equals the committed log: 17 rows, 22 functions, 0 differ (compared
  outside the script).
- "Sixteen have a caller": log :26. The four beyond the issue's twelve: the log's sixteen less
  the eight and four #3 names.
- "Only in repositories named for 2021 to 2023": the log's years column shows it, and cannot
  show a calling repository with no year in its name. I looked: of the 1 + 6 + 6 + 6 calling repositories, every one has a year.
- "The log lists the functions that are only ever passed that way": log :28, which the script
  fills with every function that has a caller and no direct call.
- "The script stops if the table below disagrees": finding 1.

## Job 3

Searched every tracked file but `planning/active/review-*.md`, and `CLAUDE.md` above the
marker, for:

- the old cells and counts: `444`, `13, 36`, `9, 35`, `11, 38`, `14, 78`, `5, 5 each`,
  `13, 18`, `five each`, `in five`, `five repositor`, `27 with a hit`, `three such`,
  `of its 18`, `a few cells`, `2021 or 2022`. None left (the three hits for `444` are an
  icon, an image and an unrelated figure in the survey's CSV).
- statements about the script and its log: `callers_count`, `caller`, `origin/HEAD`,
  `passed by name`, `only ever`, `local copy`, `own cop`, `named for 20`, `one level under`,
  `quoted string`, `chunk`, `search that fails`. Every hit is in the script, its log, the
  log's README, `research/boundary.md` or `findings.md`, and each is in Job 2 or still true.
- `data-raw/logs/callers_count/README.md`: nothing false. It lists the log's columns without
  the two for local copies, which it also did before this round.
- `planning/active/task_plan.md`, `draft_crate_issue.md`, `research/README.md`, `README.md`,
  `NEWS.md`, `CLAUDE.md` above the marker: no caller count beyond "16 of 22, not 12"
  (`progress.md`:16), which holds.
- Issue bodies #3 to #8, fetched now. Only #3 speaks of callers: 22 exports, 16 with a
  caller, twelve in current work as eight and four by name, four more called only in
  repositories named for 2021 to 2023, six with no caller and local copies of one of them.
  Each holds against the new log (`change_ext` is the one with local copies: 3 repositories,
  5 calls). #3 carries no per-function count, so none could go stale. #4 to #8 name functions
  and no count.

Found, and outside this round's diff: two script headers still state how long a run takes,
with no log behind them (`data-raw/dependencies_rule_check.R`:1, "in a second or two";
`data-raw/dependencies_rule_mutate.py`:12, "about a minute"). Round 4's fix removed the third
of the three (`dependencies_fail_check.R`). `findings.md`:213-214 says durations are gone
"from the write-up", which is true of the documents and not of these two headers.

**Public text.** The organisation's 75 private repository names as whole words (the list
read from GitHub now; it holds all twelve named in the brief), and hosts, home paths and
addresses as substrings, over the 11 files changed since round 4, round 4's file among them,
and the one commit message. No hit but the English phrase "Camera-trap" twice. The same
search finds 21 lines above the marker in `CLAUDE.md`, so it can find one.

## Findings

1. **[severity: fragile]** `data-raw/callers_count.py:203-220`, with
   `research/boundary.md:83-84` and `planning/active/findings.md:234-235` — the document check
   walks the document's rows and never asks whether it found every function, or any. It takes
   a row only when the first cell holds a short name in backticks that, prefixed, is an
   export; a row that does not fit is passed over, and with nothing compared it prints
   "research/boundary.md agrees with this count" and exits 0. Run in the copy: with the row
   for `rotate` deleted it agrees; with all 17 rows rewritten to full names and every count
   set to 99, 99 it agrees. Where the file is not at that path from the working directory the
   check is skipped with no line at all. So "the script stops if the table below disagrees"
   holds for a cell the check reads, and nothing says how many it read. Walking the exports
   instead, requiring each exactly once, and printing the number compared ("22 functions in
   17 rows") closes it. (inside a round-4 fix: yes)
   - **Rule:** code-check.md "A guard that fails toward pass" ; code-check.md "One fact derived twice"

2. **[severity: bug]** `research/dependencies.md:320-321` — "the list is a summary, and the
   scripts' history in this repository is the record". The history starts after the
   adapting did. The commit that first adds the scripts already holds the list's first bullet
   (`cran_deadline` on 20 lines of four files, and its message describes the amended CRAN
   clause), and the scripts as copied are in no commit: `planning/active/findings.md`:84-86
   says "the copy they would be measured against is not in this repository". So the history
   records what changed here since that first commit, and cannot show what differed from the
   copy at it. Round 4's finding 4 was a pointer to `git log` that left out a change; this is
   the same pointer, written by the fix for finding 7. Saying the list is a summary and
   stopping there is true. (inside a round-4 fix: yes)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

3. **[severity: bug]** `planning/active/findings.md:237-239` — "Each is now shorter and says
   less: the paragraph above the callers table no longer repeats numbers the log holds".
   Two parts do not hold. Of the four sentences, three are shorter (68 to 38 words, 64 to 44,
   69 to 61); the fourth, the lead-in to the list of differences, went from 28 to 46 words
   and gained two claims, one of which is finding 2. And the paragraph still carries two
   facts copied from the log by hand: "Sixteen have a caller" (log line 26) and that the four
   further functions are called only in repositories named for 2021 to 2023 (the log's years
   column). Both are true today; the check that now holds the table does not read the
   paragraph, so they are held by nobody. It dropped three others (five repositories each, 16
   of 18 sites, three calls of a copy). (inside a round-4 fix: yes)
   - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

## Checked and holding

- **The counts.** The log reproduces byte for byte, the table equals the log in every cell,
  and a parser-based recount and a plain search agree with both.
- **Round 4's findings 1, 3 and 6 are closed in the code.** A failed search is counted and
  stops the run; a dangling `origin/HEAD` is resolved through the remote; a name in a quoted
  string or outside an R chunk is a mention; the cell test passes a right cell with words
  after the flag.
- **Round 4's findings 2, 4 and 5 are closed in the prose.** The first count's sentence names
  no cause and its one number ("most rows") holds; the rule's one clause change is the one the
  diff shows; nothing claims every unproduced number is gone.
- **The committed fail-check log** is unchanged, and by reading the change cannot move it: the
  one cell the new argument touches reads the same under both tests for that candidate.
