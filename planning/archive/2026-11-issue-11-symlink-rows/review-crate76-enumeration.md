# crate#76: enumeration of every claim after round 4 (2026-11-18)

Mechanism (round 3): claims written from one producer listing one tree with a leaf link to a
sibling row; rounds 1-4 each found a sentence that held only in that picture, and round 4's
was again a reader *procedure*. Remedy: the text says what the column means and what it
cannot prove, and prescribes no dedup procedure. Every claim sentence in the staged text,
judged against any mix of producers and listings:

| # | where | claim | verdict |
|---|---|---|---|
| 1 | YAML description | a link to a file is a second path with no bytes of its own | true (OS semantics) |
| 2 | YAML description | a producer that looks for links records it in `symlink` | true: a contract on producers that look |
| 3 | YAML description | a folder that is a link is never marked | true: only the last component is asked |
| 4 | YAML description | rows sharing a checksum can be one file, marked or not | true: a possibility, with linked folders, `..`, unmarked links |
| 5 | notes | target as the link holds it, unresolved, relative to the link's folder | true (readlink semantics) |
| 6 | notes | checksum, size, metadata are the target's | true as a contract; flick reads with `file.size()`/`digest()`, which follow |
| 7 | notes | a row with `symlink` is not a copy | true: it holds no bytes |
| 8 | notes | only a link at the last component is marked | true |
| 9 | notes | the target text need not name another row | true: absolute vs relative, linked folders, chains, targets outside the listing |
| 10 | notes | which rows are one file is not in this table; it takes the disk | true: follows from 3, 4, 9 |
| 11 | 'null' | not known to be a link | true for every cause (not a link, not looked, value lost) |
| 12 | note Decision | restates 5, 7, 8, 11 | true |
| 13 | note Trigger | an indexer listed a link as a file, row identical to its target's | true: flick before #11 |
| 14 | note Rationale | a leaf link is one way two rows are one file, visible to the producer when it lists | true |
| 15 | note Rationale | a resolved target would be absolute, naming the producer's machine, wrong once moved | true |
| 16 | note Rationale | a value can be lost into a table predating the column; meaning is per row | true |
| 17 | note Alternatives | leaving links out loses a photo whose target is outside the listing | true |
| 18 | note Consequences | the table does not say which rows are one file, for three stated reasons | true |
| 19 | note Consequences | a reader removing copies decides from the disk, not this column alone | true: advice that holds in every case above |
| 20 | note Consequences | marking a linked folder means asking every folder on a path | true |

Nothing sits above its source of truth (the OS's link semantics and what a producer can
see when it lists). Loop ended by this enumeration; 4 reviewer rounds.
