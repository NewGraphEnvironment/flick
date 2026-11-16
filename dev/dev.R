# Package setup tracking (flick#1)
# Run these interactively — they are NOT idempotent

# 1. Package scaffold. DESCRIPTION, .Rbuildignore, .gitignore, .lintr, flick.Rproj and the
#    testthat files were written by hand from [private repo]'s, so they match the scaffold flick is
#    modelled on, rather than from usethis::create_package()'s defaults.
usethis::use_mit_license("New Graph Environment Ltd.")

# 2. Hex sticker: data-raw/make_hexsticker.R copied from [private repo]'s (its long logo URL line
#    carries `# nolint`). It downloads data-raw/nge-icon_white.png, which is committed.
source("data-raw/make_hexsticker.R")

# 3. CI: .github/workflows/R-CMD-check.yaml copied from [private repo]'s templates/.

# 4. Documentation site: _pkgdown.yml (bootstrap 5; url set because check_pkgdown() requires
#    it), and .github/workflows/pkgdown.yaml copied from [private repo]'s, with `deploy: false` and no
#    `contents: write`. The repo stays private, and Pages from a private repo is public.
#    Favicons are built once and committed, so no site build fetches them again.
pkgdown::build_favicons()

# 5. Citation: inst/CITATION copied from [private repo]'s; /citation-cff writes CITATION.cff, and
#    .github/workflows/update-citation-cff.yaml is copied from [private repo]'s.

# 6. Build
devtools::document()
devtools::test()
devtools::check()
