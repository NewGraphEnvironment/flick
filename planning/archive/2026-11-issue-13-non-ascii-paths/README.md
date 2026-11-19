## Outcome

`flk_index_read()` and every check aborted with an unclassed error on a non-ASCII path marked
`unknown` (as `list.files()`, `read.csv()` and `basename()` give one), and on a folder given
with a trailing `/`. All three radix sorts on that route (two in `index_list()`, the paths in
`check_rows()`) now go through `sort_bytes()`, which orders by bytes and returns the strings
as given. The work went through three wrong turns, each caught by measurement: a scope widened
on a single-key probe (the Plan review showed `order()` checks only its first key), an
`enc2utf8()` fix that rewrote `é` as `<c3><a9>` in a C locale (code-check round 1), and a try
at making fs safe in the C locale (round 3), reverted when fs's own listing proved to mangle
names. The C locale is left to #17, with rounds 3 and 4's enumeration. What is known is in
`research/encoding.md`.

## Measurement

- Seven tests, each failing on the unfixed code with "Character encoding must be UTF-8,
  Latin-1 or bytes"; two C-locale tests failing on the `enc2utf8()` version. Suite 417 -> 442
  passes, 0 skips; `R CMD check` 0/0/0.
- A radix sort aborts only on the first non-missing element (of the first key): `c(u, "a")`
  aborts, `c("a", u)` does not. testthat's C collation put the non-ASCII name last, so the
  first draft of a test passed unfixed.

Closed by: PR (to be opened) on branch `13-a-non-ascii-path-not-marked-utf-8-aborts`
