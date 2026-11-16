# Fixture read-backs

`data-raw/fixtures_make-photos.R` writes the photo fixtures in `inst/testdata/photos/` and,
in each run, ExifTool's numeric read-back of every one of them to this directory. The
read-back is the record of what each fixture holds, taken by a reader independent of flick:
flick's tests expect the values written here.

Naming: `yyyymmdd_fixtures_make-photos_readback.txt`, from 2026-11-16. Retained as
contemporaneous evidence of what the fixtures hold, not accumulated by accident.
