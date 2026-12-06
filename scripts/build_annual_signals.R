#!/usr/bin/env Rscript
# ===========================================================================
# build_annual_signals.R: the yearly numbers behind the climate driver card,
# which are also the feed the NEON Cross-Product Response Atlas reads
# (data/annual_signals.rds, contract neon-annual-signals-v1).
#
# Reads the committed site bundles (data/sites/<SITE>.rds), each checked
# against its SHA-256 in data/release_contract.rds; nothing is fetched from
# NEON. Writes one row per site, calendar year and signal (inv_density at every
# site, inv_ept_share at wadeable streams), built by inv_annual_signals_feed()
# in R/annual_signals.R, which sets out the rules. The file carries no build
# date, so the same bundles give the same content. The script refuses to write
# a feed that breaks the contract, and scripts/check_annual_signals.R compares
# the committed file with a rebuild (ci/test.sh). The refresh validator runs
# this after a new bundle family is produced.
#
#   Rscript --vanilla scripts/build_annual_signals.R            # data/annual_signals.rds
#   Rscript --vanilla scripts/build_annual_signals.R <out.rds>  # anywhere else
# ===========================================================================

source("R/sampling_notes.R")
source("R/annual_signals.R")

args <- commandArgs(trailingOnly = TRUE)
OUT <- if (length(args) && nzchar(args[1])) args[1] else "data/annual_signals.rds"

contract <- readRDS("data/release_contract.rds")
sites <- as.character(contract$site_ids)
if (!length(sites)) stop("data/release_contract.rds lists no sites", call. = FALSE)
bundles <- stats::setNames(lapply(sites, function(site) {
  path <- file.path("data", "sites", paste0(site, ".rds"))
  if (!file.exists(path)) stop("missing site bundle: ", path, call. = FALSE)
  expected <- unname(as.character(contract$bundle_sha256[[site]]))
  if (!identical(digest::digest(file = path, algo = "sha256"), expected))
    stop("site bundle differs from data/release_contract.rds: ", path, call. = FALSE)
  readRDS(path)
}), sites)

feed <- inv_annual_signals_feed(bundles, contract$source$dpid, contract$source$release)
bad <- inv_annual_signals_problems(feed)
if (length(bad))
  stop("the yearly feed breaks contract ", INV_SIGNALS_CONTRACT, ": ",
       paste(bad, collapse = "; "), call. = FALSE)
saveRDS(feed, OUT, version = 3, compress = "xz")

# Every bout season comes from the collection dates. NEON's boutNumber never
# sets one; where a bundle carries it, say per site how many bouts it numbers
# differently from the date rule, so the person who reviews the refresh sees it
# before merging. This never fails the build.
source_of <- vapply(sites, function(site) {
  attr(inv_bout_seasons(bundles[[site]]$opportunities), "bout_source")
}, character(1))
for (s in sort(unique(source_of))) {
  cat(sprintf("Bout seasons, %s: %s\n", s, paste(sites[source_of == s], collapse = " ")))
}
compared <- 0L
for (site in sites) {
  dis <- inv_bout_number_disagreement(bundles[[site]]$opportunities)
  if (is.null(dis)) next
  compared <- compared + 1L
  cat(sprintf(paste0("NEON boutNumber at %s: %d of %d numbered bouts differ from the date rule ",
                     "(%d bouts in all); seasons still come from the dates.\n"),
              site, dis$differ, dis$numbered, dis$bouts))
}
if (!compared) cat("NEON boutNumber: no bundle carries a number, so there is nothing to compare.\n")
usable <- !feed$thin & is.finite(feed$value)
cat(sprintf(paste0("Wrote %s: %d rows, %d sites, years %d to %d; %d usable site-years ",
                   "(%d collection density, %d EPT share), %d thin, %d with no value; ",
                   "data through %s.\n"),
            OUT, nrow(feed), length(unique(feed$site)), min(feed$year), max(feed$year),
            sum(usable), sum(usable & feed$signal == "inv_density"),
            sum(usable & feed$signal == "inv_ept_share"), sum(feed$thin), sum(is.na(feed$value)),
            attr(feed, "data_through")))
