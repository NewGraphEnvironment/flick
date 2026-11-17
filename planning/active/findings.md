# Findings — `flk_check_*`: report missing views, duplicates and unreadable files (#5)

## Issue context

**If we do it:** one call says what is wrong with a set of photos (a site with no photos, a missing or repeated view, two files with the same bytes, a file that cannot be read), as rows a caller can act on. **If we never do:** each report keeps its own checks, with six views written into the code, and duplicates go on being judged by the second they were taken in.

## Problem

flick's only functions so far are the `index` family (#4); #3 set the names and families. The checks it covers are done today by four fpr functions, and `research/boundary.md` records what each assumes:

- `fpr_photo_qa()`, `fpr_photo_qa_df()` and `fpr_photo_qa_missing_all()` report which views each site has. The six views are written out twice in the code, a name must end `_<view>.`, a site with no folder returns nothing, a repeated view is detected by a column having turned into a list, and a site id is turned into a number, so a site named with letters becomes `NA`.
- `fpr_photo_remove_dupes()` calls two photos the same when they were taken in the same second by the same camera at the same ISO, so a burst loses frames, and two identical files with different times are not found.

## Proposed Solution

The `check` family, `flk_check_<detail>()`. Each function takes the rows the `index` family returns and returns rows: one per problem, saying what it is and which files it concerns. Nothing is deleted, moved or printed.

- **Views:** which of the views a caller names are missing or repeated for each site. The views are an argument with no default list.
- **Duplicates:** files that share a SHA-256, and separately files that share a name with different bytes (an original and its resized copy).
- **Unreadable files:** a file whose metadata or bytes could not be read is a row, never an omission.

Tests, each on fixture files, that the old code fails:

- a site id that is not a number is reported under its own name;
- a site with no photos is a row;
- two different photos taken in the same second are not duplicates, and two identical files with different names are;
- a repeated view is a row that says which files repeat it.

## Waits on

- The `index` family (#4), whose rows these functions read.

Relates to #3


## Errors Encountered

| Error | Resolution |
|-------|------------|
