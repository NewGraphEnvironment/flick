# flick <img src="man/figures/logo.png" align="right" height="139" alt="flick hex sticker" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/NewGraphEnvironment/flick/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/NewGraphEnvironment/flick/actions/workflows/R-CMD-check.yaml)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

> Photos and their metadata, offline: organise, clean, check

Photos arrive from camera traps, phones and online camera-trap databases, each with its own
metadata in its own shape. flick has no functions yet.

## Installation

```r
pak::pak("NewGraphEnvironment/flick")
```

The repository is private until flick is proven reliable, abstract and robust, so installing
needs a GitHub token with access to it (`GITHUB_PAT`). flick is under active development, and
once it has functions they will change between releases (see [NEWS](https://github.com/NewGraphEnvironment/flick/blob/main/NEWS.md)). Pin a release for reproducible work:
`pak::pak("NewGraphEnvironment/flick@vX.Y.Z")`.

## Citation

```r
citation("flick")
```

The same entry is in [CITATION.cff](https://github.com/NewGraphEnvironment/flick/blob/main/CITATION.cff), which GitHub renders as "Cite this repository".

## License

MIT © New Graph Environment Ltd. See [LICENSE.md](https://github.com/NewGraphEnvironment/flick/blob/main/LICENSE.md).
