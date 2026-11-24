# Research

What is known about flick's design, kept current. Each file is one topic, revised in place;
`git log --follow` is its history. The story of the work that found it is in
`planning/archive/`, and the measurements are in `data-raw/logs/`.

| file | what it covers |
|---|---|
| [`boundary.md`](boundary.md) | Where flick stops: its one subject, each tool's relation to it, what it would contradict, where each of fpr's 22 photo functions goes and what it got wrong, crate's two photo tables and the two columns flick adds, that duplicates are reported, not deleted, that organise copies and never moves or deletes, and that checks read rows, never the disk |
| [`dependencies.md`](dependencies.md) | Every package flick could build on, measured, with a use, wrap or build verdict |
| [`exiftool.md`](exiftool.md) | What ExifTool and exiftoolr do with the paths, options and values flick passes them, measured, and what flick does about each |
| [`encoding.md`](encoding.md) | What R and fs do with a non-ASCII path by its encoding mark and the locale, measured: when a radix sort aborts, why flick sorts by bytes, and how flick reads a path the same in a C or POSIX locale (base R on bytes, fs only for types, ExifTool through an ASCII link, case folded under a UTF-8 locale) |
| [`dependencies.csv`](dependencies.csv) | The measurements behind `dependencies.md`, one row per candidate, written by `data-raw/dependencies_measure.R`. `data-raw/dependencies_tables.py` rewrites the document's tables from it, and `data-raw/dependencies_rule.R` is the rule that fills its `rule_out` and `rule_untested` columns |

Naming: `<topic>.md`, revised in place, from 2026-11-16.
