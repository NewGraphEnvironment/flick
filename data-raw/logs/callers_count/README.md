# callers_count logs

Written by `data-raw/callers_count.py`, which counts the callers of each `fpr_photo_*`
function fpr exports, on the default branch of every clone in one directory (#3).

Each log is one run: how many clones were read, then one row per function with the
repositories that call it, the sites where it is called directly and where it is passed by
name, the repositories that only mention it, and the years in the calling repositories' names.
No repository is named. A count is of the clones on the machine that ran it, as last fetched,
and is not a count of every repository that exists.

They are kept as evidence of a measurement, not left behind by accident: `research/boundary.md`
quotes them.

Naming: `yyyymmdd_callers_count_fpr-photo.txt`, from 2026-11-16.
