# Findings — Non-ASCII paths outside a UTF-8 locale (#17, #14, #15)

## Issue context

### #17

**If we do it:** flick reads and checks a non-ASCII path the same way in every locale, so a photo set indexed by a job with no `LANG` (a container, a cron job) gets the same rows as one indexed at a desk. **If we never do:** in a C or POSIX locale a symbolic link with a non-ASCII name is read as a file and `flk_check_duplicates()` reports it as a copy of its target, so deleting the "duplicate" leaves only a dangling link; a FIFO with such a name hangs the read; and a folder with such a name is reported as one that could not be opened.

## Problem

In a C or POSIX locale, R holds a non-ASCII name read from disk as bytes marked `unknown`, and several libraries flick calls convert such a string from native text, which there turns `é` (bytes `c3 a9`) into the text `<c3><a9>`. Measured on R 4.5.2 under `LC_ALL=C` (#13's code-check rounds 3 and 4):

- `fs::file_info()` of a non-ASCII link or folder gives type `NA`, which `index_is_link()` and `index_fill()` read as "not a link" and "not a FIFO" (`R/flk_index_read.R`).
- `fs::dir_info()` of a non-ASCII folder fails, and of a folder holding `é.jpg` lists the name as `<c3><a9>.jpg` with type `NA`, whatever the folder's mark. Marking the paths UTF-8 before fs fixes the first and not the second, so a fix cannot be marks alone.
- A path marked UTF-8 fails the other way: `normalizePath()` cannot translate it, so a healthy link is reported unfollowable; `basename()` in `flk_check_duplicates()` and `file.exists()` abort.
- ExifTool is handed `<c3><a9>.heic` and returns nothing for the file.
- `trimws()` in `check_text()` aborts on a column holding both marks; `unique()`, `%in%` and `split()` count one value held under two marks twice; `tolower()` folds `É` and `é` together only in a UTF-8 locale; cli's `{.path}` turns a classed error into a plain one; `grepl(contains)` with a UTF-8 pattern drops every file.

On Linux a file name whose bytes are not valid UTF-8 adds two more: `tolower()` in `flk_check_duplicates()` aborts, and `regexpr(perl = TRUE)` in `flk_index_link()` warns.

Most of this is on main before #13. #13 removed an unclassed abort that, by accident, stopped some of these inputs when the non-ASCII path sorted first.

## Proposed Solution

A design call, two ways:

1. List and stat without fs's conversion: base R's `list.files()`, `file.info()` and `Sys.readlink()` pass bytes through in any locale, so a listing built on them keeps the names; keep flick's own strings `unknown` and never translate them.
2. Refuse: in a C or POSIX locale, `flk_index_read()` aborts with a classed error on any non-ASCII path, and the checks do the same for non-ASCII text, naming the locale to set.

The first is the job done; the second is honest and small. Either way, test under `LC_ALL=C` in CI as well as UTF-8.

Relates to #13


## Plan

One plan and one PR for three issues that change the same code, `index_list()` and `index_fill()` in `R/flk_index_read.R`, one phase each, in this order:

1. **This issue:** how files are listed and inspected, which the other two build on.
2. **#14:** a socket or block device is labelled by the type of its resolved path, not by `dir.exists()`.
3. **#15:** each row keeps its resolved path, and `flk_check_duplicates()` joins on it.

## Decisions

Open, for the plan gate:

- **This issue:** keep the bytes (option 1: base R's `list.files()`, `file.info()` and `Sys.readlink()`, flick's strings left `unknown`) or refuse non-ASCII paths in a C or POSIX locale (option 2). Option 1 does the job; option 2 is small.
- **#15, which decides stored data:** a resolved path or a device and inode pair (which also joins hard links), and whether it is a column of crate's `photo_files`, as NewGraphEnvironment/crate#76 added `symlink`, or a column of flick's own.

### #14

**If we do it:** a socket or block device, given by path or reached through a link, is a row that says what it is. **If we never do:** it is reported as a directory that could not be opened, or as a link to a directory that was not followed, and has no row; nothing hangs.

## Problem

`flk_index_read()` decides what is a directory with `dir.exists()` (`index_list()`: the paths given, and links found while listing). R's `dir.exists()` tests the directory bit with a mask that sockets and block devices also carry, so it is TRUE for a Unix socket, a link to one, and a block device such as `/dev/disk0` (measured during #11's review). A link to one is warned as "a link to another directory, not followed", and a socket given by path is warned as "a directory that could not be opened". `index_list()`'s comment says a socket or device "is not read"; it is not read, but it is misreported.

## Proposed Solution

Take "is a directory" from the type of the fully resolved path (`normalizePath()`, then an lstat of the result), which `index_fill()` already computes for #11, not from `dir.exists()`; never from `fs::is_dir()`, which follows links with a loop that does not end on a link to a link in fs 2.1.0. Then a socket or block device is a row whose `problem` names it, as a FIFO is. A test needs a socket made on the fly (skipped where it cannot be).

Relates to #11



Planned with #17, after it: one PR for #17, #14 and #15 in that order (see #17, "Plan").


### #15

**If we do it:** `flk_check_duplicates()` can tell one file reached by two paths from two copies in every case the index can see, not only when the last part of a path is a link. **If we never do:** a file reached through a linked folder, through `..`, or written once relative and once absolute still reads as two copies, and the documentation's caution before deleting is the only guard.

## Problem

#11 records `symlink`, the target a link at the end of a path names. It cannot mark a file reached through a folder that is a link, and the rows' text cannot join `x/..` (which leads elsewhere when `x` is a link) or one file written as a relative and as an absolute path. `flk_check_duplicates()` documents these as cases where two paths with the same bytes may be one file.

## Proposed Solution

Record each file's fully resolved path (`normalizePath()`, realpath) when the index lists it, as #11 already computes to decide what a path leads to, and join on it in `flk_check_duplicates()`. Trade-offs for the plan gate:

- It is an absolute path naming the indexing machine's folders, so it is stale once folders move, and it means something only among rows indexed on one machine at one time.
- It would be a column of crate's `photo_files` (NewGraphEnvironment/crate#76 added `symlink`), or flick's own extra column.
- A device and inode pair answers the same question with the same limits, and also joins hard links.

Decided at #11's gate (owner, 2026-11-18): later, as this issue.

Relates to #11



Planned with #17, after it: one PR for #17, #14 and #15 in that order (see #17, "Plan").


## C-locale probe (2026-11-19, Phase 1)

R 4.5.2, fs 2.1.0, cli 3.6.6, exiftoolr 0.2.10, macOS. A folder `dé/é.jpg`, a link `lé.jpg`
to it and a FIFO `pé.jpg`; every call run under `LC_ALL=C Rscript` and after
`Sys.setlocale("LC_CTYPE", "C")` in a UTF-8 session (same answers in both). Verdicts are in
`research/encoding.md`, "In a C or POSIX locale". The probe script is below, as run.

Design that follows:
- names from `list.files()` (bytes kept); type and can-it-open from fs on a copy marked UTF-8;
  base R (`normalizePath()`, `Sys.readlink()`, `file.exists()`) on the `unknown` original.
- ExifTool: in a locale that is not UTF-8, a non-ASCII path is handed over through an ASCII
  symbolic link in a temporary folder; where the link cannot be made, the row says why.
- cli messages show `encodeString()` of a path; the condition carries the paths themselves.
- comparisons on a copy marked `bytes`; case folded on a copy marked UTF-8 where valid,
  ASCII only otherwise.
- No upstream issue for exiftoolr: its `enc2utf8()` follows R's contract for `unknown`.
- Tests switch `LC_CTYPE` in process.

```r
args <- commandArgs(TRUE)
root <- args[1]; mode <- args[2]
if (mode == "inproc") invisible(Sys.setlocale("LC_CTYPE", "C"))
cat("mode", mode, "l10n UTF-8:", l10n_info()[["UTF-8"]], "ctype:", Sys.getlocale("LC_CTYPE"), "\n")
u8 <- function(x) { y <- x; Encoding(y) <- ifelse(Encoding(y) == "unknown", "UTF-8", Encoding(y)); y }
hx <- function(x) paste(vapply(x, function(s) paste(charToRaw(s), collapse=" "), ""), collapse=" | ")
e <- rawToChar(as.raw(c(0xc3, 0xa9)))   # unknown-marked é bytes
dir <- file.path(root, paste0("d", e))
fl <- file.path(dir, paste0(e, ".jpg"))
ln <- file.path(root, paste0("l", e, ".jpg"))
fifo <- file.path(root, paste0("p", e, ".jpg"))
say <- function(lab, expr) { r <- tryCatch(expr, error = function(err) paste("ERROR:", conditionMessage(err)), warning = function(w) paste("WARN:", conditionMessage(w))); cat(sprintf("%-42s %s\n", lab, paste(format(r), collapse = " ; "))) }
lf <- list.files(dir, full.names = TRUE)
say("list.files bytes", hx(lf)); say("list.files enc", Encoding(lf))
say("list.files root", hx(list.files(root)))
say("Sys.readlink(ln)", hx(Sys.readlink(ln)))
say("Sys.readlink(fl) (not link)", Sys.readlink(fl))
say("Sys.readlink(u8 ln)", hx(Sys.readlink(u8(ln))))
say("normalizePath(ln)", hx(normalizePath(ln)))
say("normalizePath(u8 ln)", normalizePath(u8(ln)))
say("file.exists(fl)", file.exists(fl)); say("file.exists(u8 fl)", file.exists(u8(fl)))
say("dir.exists(dir)", dir.exists(dir))
say("file.size(fl)", file.size(fl))
say("digest(fl)", substr(digest::digest(fl, algo="sha256", file=TRUE), 1, 12))
say("readBin(fl)", length(readBin(fl, "raw", 10)))
say("fs::file_info(ln)$type", as.character(fs::file_info(ln, fail=FALSE)$type))
say("fs::file_info(u8 ln)$type", as.character(fs::file_info(u8(ln), fail=FALSE)$type))
say("fs::file_info(u8 fifo)$type", as.character(fs::file_info(u8(fifo), fail=FALSE)$type))
say("fs::file_info(u8 dir)$type", as.character(fs::file_info(u8(dir), fail=FALSE)$type))
say("fs::file_info(u8 c(fl,ln,fifo))", as.character(fs::file_info(u8(c(fl,ln,fifo)), fail=FALSE)$type))
say("fs::dir_info(dir)", { i <- fs::dir_info(dir); paste(hx(as.character(i$path)), as.character(i$type)) })
say("fs::dir_info(u8 dir)", { i <- fs::dir_info(u8(dir)); paste(hx(as.character(i$path)), as.character(i$type)) })
say("fs::dir_ls(u8 dir)", hx(as.character(fs::dir_ls(u8(dir)))))
say("basename(u8 fl)", hx(basename(u8(fl))))
say("basename(fl)", hx(basename(fl)))
say("tolower(u8 'É')", hx(tolower(u8(rawToChar(as.raw(c(0xc3,0x89)))))))
say("tolower(unknown 'É')", hx(tolower(rawToChar(as.raw(c(0xc3,0x89))))))
say("grepl u8 pat fixed", grepl("é", basename(lf), fixed = TRUE))
say("grepl u8 pat fixed useBytes", grepl("é", basename(lf), fixed = TRUE, useBytes = TRUE))
say("trimws mixed", hx(trimws(c(e, u8(e)))))
say("unique mixed", length(unique(c(e, u8(e)))))
say("cli path abort class", tryCatch(cli::cli_abort("x {.path {fl}}", class = "myc"), error = function(err) paste(class(err)[1], conditionMessage(err))))
say("cli path abort class u8", tryCatch(cli::cli_abort("x {.path {u8(fl)}}", class = "myc"), error = function(err) paste(class(err)[1], conditionMessage(err))))
say("path.expand(fl)", hx(path.expand(fl)))
```

## macOS realpath and hard links (2026-11-19, Phase 2)

A FIFO made at one name and hard-linked to a second: `normalizePath()` of the second name on
macOS returned the second name's folder joined to the first name's basename, a path that does
not exist (`fs::file_info()` type `NA`). macOS's realpath answers from the inode, which a hard
link shares. The test helper now renames instead. For #15 (Phase 5): a resolved path of a
hard-linked file on macOS can name another link, or nothing; a row whose resolved path does not
exist must not be joined on it.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `system2()` in a session started with `LC_ALL=C`: "unable to translate ... to UTF-8" for a non-ASCII argument | Test helper makes the FIFO under an ASCII name and renames it |
| FIFO by hard link read as a file | macOS realpath of a hard link names another path; helper uses rename and a symlink |
