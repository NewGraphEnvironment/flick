# dependencies_measure logs

Written by `data-raw/dependencies_measure.R`, which measures every candidate dependency in
`data-raw/dependencies_candidates.csv` and writes `research/dependencies.csv` (#3).

Each log is one run: the candidates in order, every read that failed and why, the commits
counted as organisation-wide sweeps by day, and the last-push days of any organisation with
three or more candidates. They are kept as the record of what each survey could and could not
read on its day. A re-run on the same day overwrites that day's log.
They are kept as evidence of a measurement, not left behind by accident.

`yyyymmdd_dependencies_fail_check_three-candidates.txt` is the output of
`data-raw/dependencies_fail_check.R`: each read in the measuring script that fills a column, made
to fail on every one of three candidates the read is made for, with the row the script then
wrote and what the rule and the tables made of it. Its last line gives the counts.

`yyyymmdd_dependencies_rule_mutate_rule.txt` is the output of `data-raw/dependencies_rule_mutate.py`:
how many defects, restored one at a time in a copy of the rule, its check noticed.

`yyyymmdd_dependencies_checksums_sha256.txt` is the output of
`data-raw/dependencies_checksums.R`: whether base R, digest, openssl, secretbase and cli give
the same SHA-256 for a file.

Naming: `yyyymmdd_dependencies_measure_candidates.txt`,
`yyyymmdd_dependencies_fail_check_three-candidates.txt`,
`yyyymmdd_dependencies_rule_mutate_rule.txt` and `yyyymmdd_dependencies_checksums_sha256.txt`,
from 2026-11-16.
