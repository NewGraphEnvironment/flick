# Plan review (2026-11-16)

A read-only reviewer read the plan against the issue, the sibling package's six survey scripts
and flick's scaffold. Spawned 03:31Z, reported 03:44Z. It could not write files, so its findings
are recorded here with what each changed. Private neighbours are described in words, as
everywhere in this directory. Each finding below was checked before it was acted on.

## Blockers

| id | finding | checked | what changed |
|---|---|---|---|
| B1 | The rule's two checks read the measured CSV, so they cannot run before the first measuring run | read: the known-answer check opens `research/dependencies.csv` first | The rule and the candidate list were committed before measuring; both checks run after the first run. A rule defect found then is fixed, the survey measured again, and the write-up says whether any `rule_out` cell moved |
| B2 | As copied, the rule passes exifr and exiftoolr on the separate-install clause: both state `Perl`, and the rule had no word for it | probe: CRAN's database gives `SystemRequirements: Perl` for both | `Perl` joined the rule's install words before any measuring run, with four known answers and two mutation entries |

## Gaps

| id | finding | what changed |
|---|---|---|
| G1 | The deadline clause had no "unread" outcome end to end | Already in the first rule commit: two columns, `rule_inputs`, eleven known answers, five mutants. Added: the field counts as read only when some package carries a deadline; the log prints how many do; a change in the check's part 2 that puts an error beside an unread deadline on every clean row; the tables show the date, or say it was not read |
| G2 | A required item matching neither word list passes in silence (`OpenSSL`, `libjpeg`) | The rule check gained a part 5 that lists every such item with the candidates that state or bring it; `research/dependencies.md` classes each |
| G3 | SHA-256 was not carried into Phase 3: the plan named `tools::md5sum()` | The base R row is `tools::sha256sum()`, with its R floor. The role is judged on giving the same hex string crate's receipts hold |
| G4 | "Build our own" rows carry nothing | Each gets a written scope in `research/dependencies.md`: what flick needs, what base R covers, what it does not |
| G5 | fpr's imports had no role, and the table script skips a role it has no table for | Two roles added (`rows`, `checks and messages`); the table script stops when the CSV's roles and its tables differ |
| G6 | "No public source" tested what the reader's token can open, not what is public | The rule reads `visibility`: off CRAN, a repo that is not public is no public source, and an unread visibility is untested. Four known answers, three mutants. The table script stops on a row whose repo is not public |
| G7 | The issue asks what flick would contradict, and the walk only finds repetition. The store package records MD5 for its snapshot files, and passes a source's own checksum through for photos | Added to `research/boundary.md` and to Phase 5's umbrella edit: a listing's `checksum` must say which algorithm it is, or be SHA-256 |
| G8 | Commit messages and the PR body were outside the public-standard check | Added to Validation |
| G9 | The index issue waits on a crate issue that has no number yet | Its body says the schema issue is drafted, and is edited once it is filed |
| G10 | Recording every changed line would quote the sibling package's name | `findings.md` records file and description, not the old text |

## Ordering

| id | finding | what changed |
|---|---|---|
| O1 | The forced-failure check calls the table script, which needs a verdict for every row | The table script was written with every verdict `undecided` before the first run |
| O2 | The NEWS read comes before the verdicts it depends on | Moved to Phase 4 |
| O3 | The candidate list was not closed before measuring | Closed at 37 rows in the rule commit, with the search method in `findings.md`. The forced-failure check's three rows are confirmed by kind from the first CSV |
| O4 | A second run on the same day overwrites the first | The second run writes to a scratch directory and the two CSVs are compared |
| O5 | Issue bodies edited before the merge | They name the research files by path, with no link to the default branch; #3 is edited once |

## Assumptions

| id | finding | what changed |
|---|---|---|
| A1 | "Changing only what names the package" underestimated the copy | True. `findings.md` and `research/dependencies.md` list what differs |
| A2 | A deadline is not the same as an error that persists: today 116 packages carry one, 68 of them with an ERROR or FAILURE and 48 with neither; 555 have an ERROR or FAILURE and no deadline | The write-up says "CRAN has asked for a fix by a date". The clause stays as approved at the gate (an error together with a deadline); whether a deadline alone should bar is put to the owner in the final report |
| A3 | The known-answer check needs a candidate on CRAN that names no repository | To be seen in the first CSV; `jpeg` and `png` are the likely ones |
| A4 | One of our own packages must pass every clause, or the check has no base row | To be seen in the first CSV |
| A5 | The same-owner check needs one owner with at least two candidates | `fs`, `rlang` and `cli` share one |
| A6 | pkgdown passing five empty sections is true of the version read (2.2.0) | CI's build is the check on any other version |

## Scope

- **S1:** the candidate search had no stop. It is one search of CRAN titles and descriptions
  per role, recorded in `findings.md`, and the list is closed.
- **S2:** keep the copied words for JAGS, Stan and Python: removing them means removing about
  25 known answers and 18 mutants in step, for nothing. Kept.

## Acceptance

| id | finding | what changed |
|---|---|---|
| Ac1 | "`check_pkgdown()` clean" passes with a misspelt selector too | A test holds the selectors in `_pkgdown.yml` to `flk_families`; shown to fail on `flk_sheets_` |
| Ac2 | "The rule's commit is older than the first log" cannot be shown from a log dated to the day | The commit that first adds `research/dependencies.csv` descends from the rule commits, and any later change to the rule is listed with whether a `rule_out` cell moved |
| Ac3 | "The checks pass with the changed clause" passes with nothing added | The required cases and mutants are named in Validation |
| Ac4 | "Each body re-read" is an action, not a result | Each fetched body returns nothing under the private-name pattern |
| Ac5 | The private-name grep matches "camera-trap" and reads tracked files only | It runs after `git add`, over the files the branch changed, with "camera-trap" excluded by a lookbehind |
| Ac6 | "Every field that does not depend on the clock" is open-ended | No column is exempt: every difference between the two runs is reported |
| Ac7 | A hand check may never see a deadline | The log's count of packages with a deadline is the evidence the field was read |

## Not taken

- **Making an unmatched requirement "untested"** (the stricter form of G2): it needs a long list
  of what CRAN's binaries carry. The listing in part 5 is read by a person instead.
- **Building the known-answer check's base rows as literals** (the alternative under B1): the
  checks run after the first measurement, which costs nothing.
