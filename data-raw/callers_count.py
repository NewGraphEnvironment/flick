"""Count who calls each of fpr's photo functions, across the clones in one directory (#3).

    python3 data-raw/callers_count.py <directory of clones> <fpr checkout>

For every git clone one level under the directory it reads the default branch as last fetched,
after fetching each clone that has a hit, and searches tracked files outside `docs/` and
`renv/` (html, json and lock files left out) for the names of the `fpr_photo_*` functions fpr
exports. The default branch is `origin/HEAD`; where that is missing or names a branch that is
gone, the remote is asked which branch is its default. A clone whose default branch cannot be
found is counted as not read, and a search that fails stops the run with an error after the
log is written: neither is taken for "no caller". fpr itself is left out, and two clones of
one origin count once.

A hit is a call when it is in an `.R` file or inside an R chunk of an `.Rmd` or `.qmd` file, on
a line that is not a comment, outside a quoted string and outside backticks, and either
followed by `(` (called directly) or standing as an argument: before `,` or `)`, and either
written `fpr::name` or after `(` or `,` (passed by name, as in
`purrr::map(fpr::fpr_photo_qa)`). Any other hit is a mention.

Older repositories define their own copy of some of these functions (`name <- function`). In a
repository that does, a call written without `fpr::` is a call of the local copy, and is
counted apart: it is the same job, and not a caller of fpr's export.

It writes counts only, to data-raw/logs/callers_count/: no repository is named, since most are
not public. A year is the four digits in a calling repository's name, where it has them.
research/boundary.md quotes this log.
"""
import collections
import datetime
import pathlib
import re
import subprocess
import sys

if len(sys.argv) != 3:
    sys.exit(__doc__)
clones, fpr = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
exports = re.findall(r"^export\((fpr_photo_[A-Za-z0-9_.]+)\)", (fpr / "NAMESPACE").read_text(), re.M)
if not exports:
    sys.exit("no fpr_photo_* export found in the fpr checkout's NAMESPACE")
CODE = (".R", ".r", ".Rmd", ".rmd", ".qmd")
CHUNKED = (".Rmd", ".rmd", ".qmd")
SKIP = [":(exclude)docs", ":(exclude)renv", ":(exclude)*.html", ":(exclude)*.json", ":(exclude)*.lock"]


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def default_ref(repo):
    """The remote-tracking ref of the default branch, or nothing when it cannot be found."""
    def there(ref):
        return git(repo, "rev-parse", "-q", "--verify", ref + "^{commit}").returncode == 0
    head = git(repo, "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD").stdout.strip()
    if head and there(head):
        return head
    asked = git(repo, "ls-remote", "--symref", "origin", "HEAD").stdout
    named = re.search(r"^ref: refs/heads/(\S+)\s+HEAD$", asked, re.M)
    if named and there("origin/" + named.group(1)):
        return "origin/" + named.group(1)
    return ""


def chunk_lines(repo, ref, path):
    """The line numbers of an .Rmd or .qmd file that are inside an R chunk."""
    shown = git(repo, "show", f"{ref}:{path}")
    if shown.returncode != 0:
        raise RuntimeError(f"git show failed for a file with a hit: {shown.stderr.strip()[:80]}")
    inside, lines = False, set()
    for number, line in enumerate(shown.stdout.splitlines(), 1):
        fence = line.lstrip().startswith("```")
        if fence and not inside and re.match(r"\s*```+\s*\{[rR]\b", line):
            inside = True
        elif fence and inside:
            inside = False
        elif inside:
            lines.add(number)
    return lines


def kind(path, text, start, end):
    """direct, by name, or mention."""
    if not path.endswith(CODE) or text.lstrip().startswith("#"):
        return "mention"
    before = text[:start]
    # Inside a quoted string, as in a test's description: an odd number of quotes before it.
    if before.count('"') % 2 or before.count("'") % 2:
        return "mention"
    prefixed = before.endswith("fpr::")
    if prefixed:
        before = before[:-5]
    if before.endswith("`"):
        return "mention"
    after = text[end:].lstrip()
    if after.startswith("("):
        return "direct"
    if after[:1] in (",", ")") and (prefixed or before.rstrip()[-1:] in ("(", ",")):
        return "by name"
    return "mention"


def defined_here(text, start, end):
    """`name <- function` or `name = function`, not in a comment: a local copy."""
    return (not text.lstrip().startswith("#") and text[:start].strip() == ""
            and re.match(r"\s*(<-|=)\s*function\b", text[end:]) is not None)


scanned, unread, seen, with_hit, failed = 0, 0, set(), 0, 0
direct = collections.Counter()
by_name = collections.Counter()
calling = collections.defaultdict(set)
naming = collections.defaultdict(set)
years = collections.defaultdict(set)
other = collections.Counter()
local_sites = collections.Counter()
local_repos = collections.defaultdict(set)
for repo in sorted(p for p in clones.iterdir() if (p / ".git").exists()):
    origin = git(repo, "remote", "get-url", "origin").stdout.strip().lower().removesuffix(".git")
    if not origin:
        unread += 1
        continue
    name = origin.rsplit("/", 1)[-1]
    if name == "fpr" or origin in seen:
        continue
    seen.add(origin)
    head = default_ref(repo)
    if not head:
        unread += 1
        continue
    scanned += 1
    # git grep answers 0 for a hit and 1 for none; anything else is a search that did not run.
    first = git(repo, "grep", "-q", "-I", "fpr_photo_", head, "--")
    if first.returncode == 1:
        continue
    if first.returncode != 0:
        failed += 1
        continue
    git(repo, "fetch", "-q", "origin")
    found = git(repo, "grep", "-n", "-I", "-E", "fpr_photo_[A-Za-z0-9_.]+", head, "--", ".", *SKIP)
    if found.returncode == 1:
        continue
    if found.returncode != 0:
        failed += 1
        continue
    with_hit += 1
    year = re.findall(r"(?<![0-9])(20[0-9]{2})(?![0-9])", name)
    hits, chunks = [], {}
    for row in found.stdout.splitlines():
        # `<ref>:<path>:<line>:<text>`: the ref is known, so it is cut off, not split on.
        path, number, text = row[len(head) + 1:].split(":", 2)
        if path.endswith(CHUNKED):
            if path not in chunks:
                try:
                    chunks[path] = chunk_lines(repo, head, path)
                except RuntimeError:
                    # A file that cannot be read back is a failed search: counted, and the run
                    # ends in an error after the log is written. Its hits are left out.
                    chunks[path] = None
                    failed += 1
            if chunks[path] is None:
                continue
            if int(number) not in chunks[path]:
                path += " (outside a chunk)"  # no longer ends in a code extension: a mention
        hits += [(path, text, m) for m in re.finditer(r"fpr_photo_[A-Za-z0-9_.]+", text)]
    copies = {m.group(0) for path, text, m in hits
              if path.endswith(CODE) and defined_here(text, m.start(), m.end())}
    for path, text, m in hits:
            fn = m.group(0)
            if fn not in exports:
                other[fn] += 1
                continue
            how = kind(path, text, m.start(), m.end())
            if how != "mention" and fn in copies and not text[:m.start()].endswith("fpr::"):
                local_sites[fn] += 1
                local_repos[fn].add(origin)
            elif how == "mention":
                naming[fn].add(origin)
            else:
                (direct if how == "direct" else by_name)[fn] += 1
                calling[fn].add(origin)
                years[fn].update(year)

out = pathlib.Path("data-raw/logs/callers_count")
log = out / f"{datetime.datetime.now(datetime.timezone.utc):%Y%m%d}_callers_count_fpr-photo.txt"
lines = [
    f"callers_count: {len(exports)} fpr_photo_* exports, as of "
    f"{datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d}",
    f"clones read: {scanned} distinct origins other than fpr; {with_hit} with a hit; "
    f"{unread} with no origin or no default branch found, not read; {failed} whose search failed",
    "function\trepos calling\tcalled directly\tpassed by name\trepos that only mention it\tyears"
    "\trepos calling a local copy\tcalls of a local copy",
]
for fn in exports:
    lines.append("\t".join([
        fn, str(len(calling[fn])), str(direct[fn]), str(by_name[fn]),
        str(len(naming[fn] - calling[fn] - local_repos[fn])), ", ".join(sorted(years[fn])) or "-",
        str(len(local_repos[fn])), str(local_sites[fn]),
    ]))
called = [fn for fn in exports if calling[fn]]
lines.append(f"with a caller: {len(called)} of {len(exports)}")
lines.append("with no caller: " + (", ".join(fn for fn in exports if not calling[fn]) or "none"))
lines.append("passed by name only: " + (", ".join(fn for fn in called if not direct[fn]) or "none"))
lines.append(f"names matched that are not fpr exports: {len(other)}")
log.write_text("\n".join(lines) + "\n")
print("\n".join(lines))
if failed:
    sys.exit(f"{failed} search(es) failed: the counts above are short")

# research/boundary.md quotes these counts in the second cell of its table of functions, as
# `repos, call sites` or `0`. Held here, so the document cannot drift from the log: every export
# must be named in exactly one row, and that row must give this count.
doc = pathlib.Path("research/boundary.md")
if not doc.exists():
    sys.exit("research/boundary.md is not here, so its callers column was not checked: "
             "run from the repository root")
said = collections.defaultdict(list)
for row in doc.read_text().splitlines():
    cells = [c.strip() for c in row.split("|")]
    if len(cells) < 4:
        continue
    for short in re.findall(r"`([a-z0-9_]+)`", cells[1]):
        if "fpr_photo_" + short in exports:
            alone = cells[2] == "0" or f"`{short}` 0" in cells[2]
            said["fpr_photo_" + short].append("0" if alone else cells[2].split(" each")[0])
wrong = []
for fn in exports:
    want = f"{len(calling[fn])}, {direct[fn] + by_name[fn]}" if calling[fn] else "0"
    if len(said[fn]) != 1:
        wrong.append(f"{fn}: named in {len(said[fn])} rows of the table, not one")
    elif said[fn][0] != want:
        wrong.append(f"{fn}: the document says '{said[fn][0]}', the count is '{want}'")
if wrong:
    sys.exit("research/boundary.md is out of step with this count:\n  " + "\n  ".join(wrong))
print(f"research/boundary.md agrees with this count: {len(exports)} functions compared")
