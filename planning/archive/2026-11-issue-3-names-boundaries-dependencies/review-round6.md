# Review round 6: the commit that records two answers (`cca6bb5`)

Scope: `git diff 6206dc2..cca6bb5` (five files, 21 lines added, 22 removed) and its commit
message. Reviewed 2026-11-16, about 14:06 UTC, with the branch's remote ref at `cca6bb5`.

Of the checklist I read the index only (each rule's heading and first sentence), and of that
the `code-check.md` part in full: the fourteen mechanisms and the rules that stand alone. I
opened no checklist file in full; the diff is prose and bookkeeping, with no code.

## Findings

### 1. bug: the draft still says it was not filed

`planning/archive/2026-11-issue-3-names-boundaries-dependencies/draft_crate_issue.md:1`

```
<!-- A draft for the crate repository (public). Shown to the owner; not filed. -->
```

NewGraphEnvironment/crate#67 was created 2026-11-16T13:58:56Z with this file's text as its
body, so "not filed" is now false. The commit changed the archive README's sentence about
this file (line 14, "is the draft of the schema issue for crate") and dropped "not filed"
there, but left the file's own first line. It is the one place a reader lands when following
the README's pointer, or the pull request's note that crate#67 was filed "from
`draft_crate_issue.md`", and it tells them the opposite. The file is not one of the dated
records (reviews, `findings.md`, `progress.md`). Changing line 1 does not disturb the
comparison in "Checked and holding": the issue body is the draft from line 5 on.

**Rule:** code-check.md "Documentation Staleness"

### 2. fragile: the plan's own statement that the issue is not filed, 112 lines above the tick that says it is

`planning/archive/2026-11-issue-3-names-boundaries-dependencies/task_plan.md:79`

```
- Nothing is posted outside our repos. The crate issue is drafted and shown, not filed.
```

Present tense, in the list of what was decided at the gate. The commit edited this file at
lines 191 to 199 to record "Filed 2026-11-16 as NewGraphEnvironment/crate#67", so the file
now says both. Read as a statement of what the plan would do, line 79 is history and can
stand; read top to bottom as the state of things, it is wrong. It is borderline, and reported
because the file was treated as live bookkeeping by this commit. Lines 118 to 119 ("Shown in
the final report; not filed here") are a ticked task describing what that task did, and hold.

**Rule:** code-check.md "Documentation Staleness"

### 3. fragile: "never deletes a photo" is wider than the answer recorded everywhere else

`CLAUDE.md:138` to `139`, the commit message's body, and the pull request's note
("flick never deletes a photo").

```
wrong. flick reports the duplicates a check finds and never deletes a photo (owner,
2026-11-16).
```

Every other place the answer is recorded states it about duplicates: `research/boundary.md:161`
("flick does not delete them"), the archive README line 79, `task_plan.md:196` ("report
only"), #3's Decisions and #6 ("does not delete them, so this family has no function that
removes a photo"). `CLAUDE.md` puts the owner's name and date on a blanket rule. Nothing
contradicts it today: no job in the boundary's map deletes a file, and `organise` and `derive`
write copies. But #6 keeps "nothing is overwritten unless asked", and an overwrite on request
replaces a photo, so a session reading the blanket sentence as the owner's could take that
argument for barred. I could not read the owner's words, only the decision as it was put to
me ("reports the duplicates a check finds and does not delete them"). If the owner said it
this wide, this is not a finding and the narrower places are the incomplete ones. A commit
message cannot be reworded; `CLAUDE.md` and the pull request body can.

**Rule:** none

## Not a finding, but it follows from this file

Once this file is committed, two statements are one round behind: the archive README's
Measurement line ("a plan review and five code-check rounds (9, 6, 9, 7 and 3 findings), six
reviewer agents", and "The last fix was not read by a reviewer"), and the pull request's
Review note ("five review rounds"). Neither is in the diff reviewed here.

## Checked and holding

**(a) What the diff adds, against its source**

- NewGraphEnvironment/crate#67 exists, is an issue and not a pull request, is open, and is
  titled "Photo-table schema: one row per photo file". Created 2026-11-16T13:58:56Z, which
  is 2026-11-16 in UTC and in Vancouver; the commit is three minutes later. Its body has
  never been edited (no revisions listed).
- Its body against `draft_crate_issue.md` from line 4 on: the draft's blank line 4 is absent,
  and `Relates to #38` with a blank line is added at the end. Nothing else differs. crate#38
  is crate's open umbrella on canonical schemas, so the added line points at the right thing.
- crate's visibility reads `public`; so do fpr's and bag's.
- "It is not registered yet" (`research/boundary.md:18`): crate's registry on its default
  branch has 14 rows and none is a photo table.
- `CLAUDE.md` below the marker: `git show a1d3455:CLAUDE.md` from the marker line on and the
  file from its marker line on are byte-identical by `cmp` (3,912 lines each; the marker moved
  from line 94 to line 141 because of text above it). The same holds against `6206dc2`.
- `research/boundary.md:107` says "(below)" and the section it points to exists under the new
  heading. `research/README.md`'s row matches that heading.
- #4's body names NewGraphEnvironment/crate#67 under "Waits on", so the third tick in
  `task_plan.md` is earned.

**(b) Statements elsewhere**

- Tracked files other than the dated records, searched for the duplicates question being
  open, for flick deleting or moving duplicates, and for the crate issue being drafted, not
  filed, to file or without a number: the only hits are findings 1 and 2. `README.md`, `R/`,
  `tests/`, `data-raw/`, `research/dependencies.md` and `planning/README.md` say nothing
  either way. The first archive's "drafted and not yet filed" is about a different issue.
- `CLAUDE.md:60` (the tagline's "clean" is what `check` reports and `organise` or `derive`
  then acts on) does not claim duplicates are acted on, and still holds for names and
  metadata.
- Issue bodies, read from GitHub: #3 records the answer under Decisions and names crate#67
  in its boundary section; #4 names crate#67; #5 says "Nothing is deleted, moved or printed";
  #6 records the answer and has no open question; #7 and #8 say nothing on either point.
- The pull request body records both answers, and its one "left open" item is the CRAN
  fix-by question, which is still unticked in the plan. Its head is `cca6bb5`.

**(c) The archive's bookkeeping**

- Six items under "Owed at the end": three unticked, three ticked. Each unticked item's text
  is under "## Owed" in the archive README as a fixed string, the two-line one included. No
  ticked item's text is there. The README's Owed list has three bullets.

**(d) The caller count**

- Run in a detached worktree of `cca6bb5`, removed afterwards. It exits 0 and ends
  "research/boundary.md agrees with this count: 22 functions compared", with 16 of 22 having
  a caller. The log it rewrote in the copy was identical to the committed one.

**(e) Public text**

- The four files other than `CLAUDE.md`, as committed, and the commit message: no private
  repository's name (matched as whole words against the organisation's list of its 76 other
  private repositories, read at review time), no local path, no host, no address. The repository-wide
  count of such matches outside `CLAUDE.md` is the same before and after the commit, so the
  commit added none anywhere.
