# Code-check round 4 (#17), branch against origin/main (merge-base f9b50dc), HEAD 4ae3480

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of every H3 under `## Mechanisms` (table rows skipped). The output was cut partway through "Serialization loses meaning silently", so "One fact derived twice" and the rest of "Serialization" were not read. 24 headings under "Rules that stand alone", Security and Spreadsheets not read.
- code-check-r.md: read by index line only. No section read in full. The index lines that apply are "`paste()` with a zero-length argument returns length ONE, not zero", "Cross-function consistency for label/string normalization" and "`sort()` and `order()` collate by `LC_COLLATE`…". 120 not read.
- code-check-shell.md, code-check-spatial.md: none read (no shell or spatial code in the diff).

Probes ran in a detached worktree of 4ae3480 under `$TMPDIR` (since removed). Tools: R 4.5.2 on macOS, with `pkgload::load_all()`. Each probe script ran twice, as a new session each time:
- once under `LC_ALL=en_US.UTF-8 Rscript`;
- once under `LC_ALL=C Rscript`.

Every test string was built inside the session that used it, from `rawToChar()` or `iconv()`.

## Findings

- **[fragile]** R/exif_time.R:69 — `out <- paste(make, model)`. The round-3 fix folded case so that "a camera's name in the rows does not depend on [the locale]". But `paste()` still depends on the locale when the two halves carry different marks.
  - **The trigger:** the JPEG reader's `ascii()` (jpeg_exif.R:146-147) returns a field that is valid UTF-8 as `rawToChar()` gives it, marked "unknown". It returns a Latin-1 field through `iconv(…, "latin1", "UTF-8")`, marked "UTF-8".
  - **What goes wrong:** when one half of a row is "unknown" non-ASCII and the other is UTF-8-marked non-ASCII, `paste()` translates the "unknown" half to UTF-8. In a C locale that translation writes the escape text instead of the bytes.
  - **Probed:** make = `Mak\xc3\xa9` ("unknown") and model = `Mod` + Latin-1 `\xe9` converted:
    - `en_US.UTF-8` gives `4d 61 6b c3 a9 20 4d 6f 64 c3 a9`;
    - `C` gives `4d 61 6b 3c 63 33 3e 3c 61 39 3e 20 …`, that is `Mak<c3><a9> Modé`.

    So the stored `camera` value differs by locale, and in C it names nothing.
  - **Scope:** the case is narrow (one row needs both halves non-ASCII, under different marks), and the line predates the branch. It is reported because it is the line right after the fix, and the fix's own stated goal fails on it.
  - **Fix:** `text_native()` make and model (after `trimws()`) before the comparison and the `paste()`. All three uses then see bytes marked "unknown".
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

- **[fragile]** R/flk_index_read.R:337 — `paste(p, collapse = "; ")` joins a row's problem texts. Two of them quote outside text:
  - exif_time.R:33 quotes `x[bad]` (the raw time);
  - exif_time.R:48 and flk_index_read.R:326-328 quote the raw offset.

  For a JPEG those come from the same reader with the same mixed marks, so the join has the same defect.
  - **Probed:** an unreadable time `20\xc3\xa9` ("unknown") and an unreadable offset `+` + Latin-1 `\xe9` (converted to UTF-8). In `C` the `problem` reads `"…not a date (20<c3><a9>); the UTC offset is not readable (+<U+00E9>)"`. In UTF-8 it reads `(20é) … (+é)`.
  - **Impact:** text only, and the line predates the branch. But it is a column of the rows that changes with the locale, and the branch says those rows should not.
  - **Fix:** `text_native(p)` before the join.
  - **Rule:** code-check.md "A fix lands in one of two callers that share a harness"

## The fixes in 4ae3480

- **exiftool_read.R:41** (`useBytes = TRUE`): correct. Probed with `/tmp/f\xff.png` (as the new test does) and with `~/f\xff.png`. Neither warns, and both keep their bytes after `path.expand()` in both locales.
  - The new test would go red on the old line in a UTF-8 session: a warning, and the path joined to the working directory.
- **flk_index_link.R:131** (`path_show()` of the PCRE message): correct. In a C locale `path_show()` escapes every non-ASCII character. In a UTF-8 locale it escapes only text that is not valid UTF-8, so a translated R message in valid UTF-8 is still shown as written.
- **exif_time.R:68** (`fold_case()`): correct for the comparison. `fold_case()` handles NA, and returns text marked "unknown" on both sides of `startsWith()`. The defect is one line later (finding 1).
  - The new test reddens under the old `tolower()` in a C locale on Linux and macOS alike: C's per-byte `tolower()` leaves `\xc3\x89`.

## The enumeration (review-enumeration.md)

**Not complete.** The candidate set comes from a text grep, and its list of names leaves out `paste`/`paste0`. `paste()` is mark-sensitive: when any element is UTF-8-marked and non-ASCII, it translates every other element to UTF-8.

The two findings above are exactly the `paste()` calls that list misses. Re-derived from R/ (every `paste`, `paste0`, `sprintf` and `file.path` call, 33 lines), every other one sees:
- only flick's own ASCII text; or
- text that is all `text_native()` (`check_rows`, flk_check_duplicates.R:136-168, flk_check_views.R sprintf details, `join()`); or
- one string at a time (exiftool_read.R:130, exif_time.R:33, :48 per element).

Two more corrections to the table, neither hiding a defect:

- **The grep pattern cannot match `%in%`.** It is written as `%in%\(`, and no call is spelled that way. The `%in%` uses (36, re-derived) are covered only because the table's rows are line ranges. Each is on `text_native()`/`check_text()` text or on ASCII tokens (fs type words, media types, GPS references, column names).
- **Row "exif_time.R:63-67: fixed".** The function's text use runs to :73, and :69 is finding 1.

Rows confirmed on re-derivation by probe:
- `startsWith()`, `endsWith()`, `basename()` and `path_ext_bytes()` keep the bytes of a name that is not valid UTF-8, with no warning, in both locales;
- a radix `order()` with an "unknown" non-ASCII value in a later key is not refused (check.R:43);
- the 16 cli calls match the table, and `chk::` messages never show the value.
