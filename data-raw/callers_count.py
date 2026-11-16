"""Count who calls each of fpr's photo functions, across the clones in one directory (#3).

    python3 data-raw/callers_count.py <directory of clones> <fpr checkout>

For every git clone one level under the directory it reads the default branch as last fetched
(`origin/HEAD`), after fetching each clone that has a hit, and searches tracked files outside
`docs/` and `renv/` (html, json and lock files left out) for the names of the `fpr_photo_*`
functions fpr exports. fpr itself is left out, and two clones of one origin count once.

A hit is a call when it is in an `.R`, `.Rmd` or `.qmd` file, on a line that is not a comment,
not in backticks, and either followed by `(` (called directly) or standing as an argument:
before `,` or `)`, and either written `fpr::name` or after `(` or `,` (passed by name, as in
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
SKIP = [":(exclude)docs", ":(exclude)renv", ":(exclude)*.html", ":(exclude)*.json", ":(exclude)*.lock"]


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def kind(path, text, start, end):
    """direct, by name, or mention."""
    if not path.endswith(CODE) or text.lstrip().startswith("#"):
        return "mention"
    before = text[:start]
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


scanned, unread, seen, with_hit = 0, 0, set(), 0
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
    head = git(repo, "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD").stdout.strip()
    if not origin or not head:
        unread += 1
        continue
    name = origin.rsplit("/", 1)[-1]
    if name == "fpr" or origin in seen:
        continue
    seen.add(origin)
    scanned += 1
    if git(repo, "grep", "-q", "-I", "fpr_photo_", head, "--").returncode != 0:
        continue
    git(repo, "fetch", "-q", "origin")
    found = git(repo, "grep", "-n", "-I", "-E", "fpr_photo_[A-Za-z0-9_.]+", head, "--", ".", *SKIP)
    if found.returncode != 0:
        continue
    with_hit += 1
    year = re.findall(r"(?<![0-9])(20[0-9]{2})(?![0-9])", name)
    hits = []
    for row in found.stdout.splitlines():
        _, path, _, text = row.split(":", 3)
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
    f"{unread} clones with no origin or no origin/HEAD, not read",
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
