#!/usr/bin/env Rscript
# data/annual_signals.rds (contract neon-annual-signals-v1) must be what the
# committed bundles give. ci/test.sh rebuilds it into a temporary file with
# scripts/build_annual_signals.R and passes the path here. This checks the
# committed file against the contract, then compares the two by content:
# identical() on the dimensions, the column names, every column other than
# value, and all the attributes; value must be missing in the same rows and
# may otherwise differ by at most 1e-6 (R sums in long double on x86_64 Linux
# and in double on arm64 macOS, so a Mac build and the CI rebuild can differ in
# the last digits).
#   Rscript --vanilla scripts/check_annual_signals.R <rebuilt.rds>
source("R/sampling_notes.R")
source("R/annual_signals.R")

FIX <- "Fix: run Rscript --vanilla scripts/build_annual_signals.R and commit data/annual_signals.rds."
fail <- function(msg) {
  cat(sprintf("::error title=Yearly feed::%s %s\n", msg, FIX))
  quit(save = "no", status = 1L)
}

args <- commandArgs(trailingOnly = TRUE)
if (!length(args) || !file.exists(args[1])) fail("no rebuilt feed was passed in.")
if (!file.exists("data/annual_signals.rds")) fail("data/annual_signals.rds is missing.")
committed <- readRDS("data/annual_signals.rds")
rebuilt <- readRDS(args[1])

bad <- inv_annual_signals_problems(committed)
if (length(bad))
  fail(sprintf("data/annual_signals.rds breaks contract %s: %s.", INV_SIGNALS_CONTRACT,
               paste(bad, collapse = "; ")))

TOL <- 1e-6
by_name <- function(a) a[sort(names(a), method = "radix")]
diffs <- character(0)
if (!identical(dim(committed), dim(rebuilt)))
  diffs <- c(diffs, sprintf("dimensions %s vs %s", paste(dim(committed), collapse = "x"),
                            paste(dim(rebuilt), collapse = "x")))
if (!identical(names(committed), names(rebuilt))) diffs <- c(diffs, "column names")
if (!length(diffs)) {
  for (k in setdiff(names(committed), "value"))
    if (!identical(committed[[k]], rebuilt[[k]])) diffs <- c(diffs, sprintf("column %s", k))
  a <- committed$value; b <- rebuilt$value
  if (!is.double(a) || !is.double(b) || !identical(is.na(a), is.na(b))) {
    diffs <- c(diffs, "value is missing in different rows")
  } else {
    m <- if (any(!is.na(a))) max(abs(a - b), na.rm = TRUE) else 0
    if (m > TOL) diffs <- c(diffs, sprintf("value differs by up to %.3g (allowed %g)", m, TOL))
  }
}
if (!identical(by_name(attributes(committed)), by_name(attributes(rebuilt))))
  diffs <- c(diffs, "attributes")
if (length(diffs))
  fail(sprintf("data/annual_signals.rds is not what the committed bundles give (%s).",
               paste(diffs, collapse = "; ")))
cat(sprintf("Yearly feed ok: data/annual_signals.rds meets %s and matches a rebuild (%d rows, %d sites, %s, data through %s)\n",
            INV_SIGNALS_CONTRACT, nrow(committed), length(unique(committed$site)),
            attr(committed, "release"), attr(committed, "data_through")))
