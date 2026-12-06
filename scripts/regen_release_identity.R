#!/usr/bin/env Rscript
# Rewrite the release identity (release/production-identity.json and its Pages
# copy docs/release.json) from the files in this checkout. Needs R with
# jsonlite and digest; nothing is installed or downloaded.
#
# You do not run this yourself: `node ci/manifest.mjs fix` runs it first (the
# PRE_FIX line in ci/app.conf), then updates manifest.json's file checksums,
# including the identity file's own.
#
# Why the steps: scripts/write_release_identity.R in write mode needs a
# manifest whose file list is the published files WITHOUT the identity file,
# with checksums that match the files. So this script
#   1. writes that manifest over manifest.json for a moment, keeping the
#      committed package records exactly as they are,
#   2. runs the identity writer in write mode,
#   3. puts the committed manifest.json back, byte for byte, even on failure.
# The identity binds the manifest's package records, not its checksums, so the
# checksum update that `fix` makes afterwards does not change the identity.
# A second run writes the same bytes.

suppressPackageStartupMessages(library(jsonlite))
if (!requireNamespace("digest", quietly = TRUE)) {
  stop("The identity writer needs the R package digest.", call. = FALSE)
}
if (!file.exists("scripts/write_release_identity.R")) {
  stop("Run from the repository root.", call. = FALSE)
}
source("scripts/release_path_safety.R", local = TRUE)

identity_file <- "release/production-identity.json"
# Same list as scripts/write_manifest.R and write_release_identity.R; the
# writer stops if they disagree.
published <- c(
  "global.R", "ui.R", "server.R",
  "R/annual_signals.R", "R/climate.R", "R/inv_helpers.R", "R/report_pdf.R",
  "R/sampling_notes.R", "R/site_metadata.R",
  inv_list_release_files(".", "www"),
  inv_list_release_files(".", "data"),
  inv_list_release_files(".", "data-sample")
)
published <- setdiff(sort(unique(published), method = "radix"), identity_file)

committed <- readBin("manifest.json", "raw", file.info("manifest.json")$size)
manifest <- jsonlite::fromJSON(rawToChar(committed), simplifyVector = FALSE)
manifest$files <- stats::setNames(
  lapply(unname(tools::md5sum(published)), function(sum) list(checksum = sum)),
  published
)

status <- tryCatch({
  jsonlite::write_json(manifest, "manifest.json", auto_unbox = TRUE,
                       pretty = TRUE, null = "null", digits = NA)
  system2(
    file.path(R.home("bin"), "Rscript"),
    c("--vanilla", "scripts/write_release_identity.R"),
    env = c("INV_RELEASE_IDENTITY_MODE=write", "INV_WRITE_PAGES_RELEASE=1")
  )
}, finally = writeBin(committed, "manifest.json"))
if (!identical(status, 0L)) {
  stop("scripts/write_release_identity.R failed; manifest.json is restored.",
       call. = FALSE)
}
cat("Release identity written. Next: manifest.json checksums (ci/manifest.mjs fix does this).\n")
