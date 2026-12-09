#!/usr/bin/env Rscript

# Static and fixture checks for the Pass-9 loaded experience. Kept under scripts
# so Shiny never auto-sources this executable test in production. This deliberately
# does not source global.R or start Shiny, so it runs in the lean producer gate.

fail <- function(...) stop(sprintf(...), call. = FALSE)
checks <- 0L
expect <- function(ok, message) {
  checks <<- checks + 1L
  if (!isTRUE(ok)) fail("Loaded-app contract check failed: %s", message)
}

root <- if (file.exists("ui.R")) "." else ".."
path <- function(...) file.path(root, ...)

r_files <- c("global.R", "ui.R", "server.R", "R/inv_helpers.R",
             "R/report_pdf.R", "R/sampling_notes.R", "R/annual_signals.R",
             "R/climate.R")
for (file in r_files) {
  parsed <- tryCatch(parse(file = path(file)), error = identity)
  expect(!inherits(parsed, "error"), sprintf("%s parses", file))
}

scan_files <- c(
  r_files, "README.md", "docs/index.html", "docs/DATA-TAKEAWAYS.md",
  "www/styles.css", "www/inverts.css", "www/app.js"
)
text <- vapply(scan_files, function(file) {
  paste(readLines(path(file), warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}, character(1))

prohibited_claims <- c(
  paste0("ch", "ao"), paste0("rare", "fi"), "clean[- ]water",
  paste0("pollution", "[- ]sensitive"), "health[ -]score"
)
claim_files <- c(
  "ui.R", "server.R", "R/report_pdf.R", "R/sampling_notes.R", "README.md",
  "docs/index.html",
  "docs/DATA-TAKEAWAYS.md", "www/styles.css", "www/inverts.css"
)
for (pattern in prohibited_claims) {
  hit <- claim_files[grepl(pattern, text[claim_files], ignore.case = TRUE,
                           perl = TRUE)]
  expect(!length(hit), sprintf("prohibited legacy claim /%s/ is absent", pattern))
}

loaded_r <- paste(text[c("global.R", "ui.R", "server.R", "R/inv_helpers.R",
                         "R/report_pdf.R", "R/sampling_notes.R")],
                  collapse = "\n")

# The producer intentionally uses a lean dependency set, so keep a reviewed
# app-local allowlist for the exact bsicons 0.1.2 vocabulary used by the UI.
# When bsicons is installed (the clean validator and production runtime), also
# render every literal through the public API. This catches a misspelled or
# nonexistent icon before any candidate data is materialized or published.
approved_bsicons_0_1_2 <- c(
  "123", "arrow-left-circle", "braces", "bug-fill", "calendar3",
  "camera-fill", "check2-square", "chevron-down", "circle-half", "clipboard-data",
  "clock-history", "cloud-sun", "compass", "diagram-3", "exclamation-octagon-fill",
  "eraser-fill", "eye", "file-earmark-pdf", "file-earmark-spreadsheet", "fingerprint",
  "flag", "geo-alt-fill", "globe-americas", "graph-up", "info-circle",
  "info-circle-fill", "journal-text", "layers", "layers-half", "list-check",
  "list-ul", "pie-chart", "pin-map-fill", "question-circle",
  "record-circle", "rulers", "search", "shield-check", "sliders", "table",
  "water"
)
icon_pattern <- '(?:bs_icon|card_head)\\(\\s*"[^"]+"'
icon_hits <- regmatches(
  loaded_r, gregexpr(icon_pattern, loaded_r, perl = TRUE)
)[[1L]]
direct_icon_names <- vapply(
  strsplit(icon_hits, '"', fixed = TRUE),
  function(parts) parts[[2L]],
  character(1)
)
hero_pattern <- 'hero\\([^,\\n]+,\\s*"[^"]+",\\s*"[^"]+"'
hero_hits <- regmatches(
  text[["server.R"]],
  gregexpr(hero_pattern, text[["server.R"]], perl = TRUE)
)[[1L]]
hero_icon_names <- vapply(
  strsplit(hero_hits, '"', fixed = TRUE),
  function(parts) parts[[4L]],
  character(1)
)
expect(length(hero_icon_names) == 5L,
       "all five dynamic hero icon arguments remain scalar literals")
literal_icon_names <- sort(unique(c(direct_icon_names, hero_icon_names)))
expect(length(literal_icon_names) > 0L,
       "literal Bootstrap icon calls are discoverable")
unexpected_icons <- setdiff(literal_icon_names, approved_bsicons_0_1_2)
expect(
  !length(unexpected_icons),
  sprintf(
    "every literal Bootstrap icon is in the reviewed bsicons 0.1.2 allowlist%s",
    if (length(unexpected_icons)) {
      paste0(": ", paste(unexpected_icons, collapse = ", "))
    } else ""
  )
)
manifest_contract <- jsonlite::fromJSON(
  path("manifest.json"), simplifyVector = FALSE
)$packages$bsicons
expect(
  identical(manifest_contract$Source, "CRAN") &&
    identical(
      manifest_contract$Repository,
      "https://packagemanager.posit.co/cran/__linux__/jammy/2026-07-15"
    ) &&
    identical(manifest_contract$description$Version, "0.1.2"),
  "the Connect manifest pins bsicons 0.1.2 to the dated Posit snapshot"
)
if (requireNamespace("bsicons", quietly = TRUE)) {
  expect(
    identical(as.character(utils::packageVersion("bsicons")), "0.1.2"),
    "the runtime icon contract uses pinned bsicons 0.1.2"
  )
  invalid_icons <- literal_icon_names[vapply(
    literal_icon_names,
    function(icon) inherits(try(bsicons::bs_icon(icon), silent = TRUE),
                             "try-error"),
    logical(1)
  )]
  expect(
    !length(invalid_icons),
    sprintf(
      "every literal Bootstrap icon renders through bsicons 0.1.2%s",
      if (length(invalid_icons)) {
        paste0(": ", paste(invalid_icons, collapse = ", "))
      } else ""
    )
  )
}

for (pattern in c("bundle\\$bouts", "bundle\\$samples", "bundle\\$taxa\\b",
                  "bundle\\$qc_samples")) {
  expect(!grepl(pattern, loaded_r, perl = TRUE),
         sprintf("legacy member access /%s/ is absent", pattern))
}

ui_text <- text[["ui.R"]]
global_text <- text[["global.R"]]
server_text <- text[["server.R"]]
app_js <- text[["www/app.js"]]
inverts_css <- text[["www/inverts.css"]]
for (copy in c(
  "NEON My Little Inverts · unofficial",
  "What lives below the surface?",
  paste("Explore the aquatic invertebrates NEON recorded in stream, river,",
        "and lake-bottom samples."),
  "Choose an aquatic site",
  paste0("Public NEON DP1.20120.001 · collection records, not verified zeros, ",
         "population counts, or water-quality scores.")
)) {
  expect(grepl(copy, ui_text, fixed = TRUE),
         sprintf("approved Living Poster copy is retained: %s", copy))
}
expect(grepl('selectizeInput("searchTaxon", "Taxon name"', ui_text,
             fixed = TRUE), "network taxon search has an associated label")
expect(grepl('tags$meta(name = "ddl-app-ready", content = APP_RELEASE_MARKER)',
             ui_text, fixed = TRUE) &&
         grepl('tags$meta(name = "ddl-release-instance", content = RELEASE_INSTANCE_ID)',
               ui_text, fixed = TRUE),
       "initial Shiny HTML exposes readiness and exact release identity")
expect(grepl('RELEASE_IDENTITY_PATH <- "release/production-identity.json"',
             global_text, fixed = TRUE) &&
         grepl("release_identity_material", global_text, fixed = TRUE) &&
         grepl("identity_file_contract", global_text, fixed = TRUE),
       "runtime validates the deterministic identity and bound release files")
for (file in c("R/inv_helpers.R", "README.md", "docs/DATA-TAKEAWAYS.md")) {
  expect(grepl("MACROALGAE", text[[file]], fixed = TRUE),
         sprintf("audited MACROALGAE special-ID handling is named in %s", file))
}
expect(!grepl("processed_zero_candidates", paste(text, collapse = "\n"),
              fixed = TRUE),
       "unknown-taxonomy copy contains no processed-zero-candidate terminology")
expect(grepl("Support flags can overlap", ui_text, fixed = TRUE) &&
         grepl("Support flags (may overlap)", text[["R/report_pdf.R"]],
               fixed = TRUE) &&
         grepl("inv_support_counts", text[["R/report_pdf.R"]], fixed = TRUE),
       "app and PDF distinguish primary status from overlapping support flags")
expect(grepl("inv_processing_count_counts(rv$opportunities)", server_text,
             fixed = TRUE) &&
         grepl("inv_processing_count_counts(bundle$opportunities)",
               text[["R/report_pdf.R"]], fixed = TRUE) &&
         !grepl('status[["processed_no_taxonomy"]]',
                paste(server_text, text[["R/report_pdf.R"]]), fixed = TRUE),
       paste(
         "Overview and PDF count processed-without-taxonomy from the exclusive",
         "processing outcome rather than primary status"
       ))
expect(grepl("source_qc_rows_retained", server_text, fixed = TRUE) &&
         grepl("metabarcode_field_rows", server_text, fixed = TRUE),
       "QC reconciliation renders retained rows and metabarcoding inventory")
expect(grepl("data[, INV_NETWORK_EXPORT_COLUMNS, drop = FALSE]", server_text,
             fixed = TRUE),
       "network table and CSV use the reviewed export-column contract")
for (retired in c("rodentConfetti", "invMascotSeen", "splash-guide",
                  "mascot-cheer")) {
  expect(!grepl(retired, paste(app_js, inverts_css), fixed = TRUE),
         sprintf("retired app animation code is absent: %s", retired))
}

for (id in c(
  "overviewStatusPlot", "overviewTimeline", "stratumAquaticType",
  "stratumHabitat", "stratumSampler", "stratumDensityPlot",
  "stratumCompositionPlot", "taxonStratum", "taxonSupportPlot",
  "taxonCountPlot", "networkX", "networkY", "networkPlot", "qcLayer",
  "opportunityTable", "metricContractTable", "provenanceTable"
)) {
  expect(grepl(sprintf('"%s"', id), ui_text, fixed = TRUE),
         sprintf("UI declares %s", id))
  expect(grepl(sprintf("output$%s", id), text[["server.R"]], fixed = TRUE) ||
           id %in% c("stratumAquaticType", "stratumHabitat", "stratumSampler",
                     "taxonStratum", "networkX", "networkY", "qcLayer"),
         sprintf("server binds %s", id))
}

environment <- new.env(parent = baseenv())
sys.source(path("R/inv_helpers.R"), envir = environment)

network_export_contract_ok <- function(columns) {
  !anyDuplicated(columns) &&
    !length(setdiff(names(environment$inv_comparison_choices), columns))
}
expect(
  network_export_contract_ok(environment$INV_NETWORK_EXPORT_COLUMNS),
  "every selectable network metric is present in the table/CSV export"
)
for (metric in c(
  "n_processing_unknown", "n_taxonomy_count_unavailable",
  "n_displayed_zero_percent_authoritative_estimate"
)) {
  expect(
    !network_export_contract_ok(setdiff(
      environment$INV_NETWORK_EXPORT_COLUMNS, metric
    )),
    sprintf("network export contract rejects omission of %s", metric)
  )
}

empty_frame <- function(columns) {
  out <- as.data.frame(stats::setNames(replicate(
    length(columns), character(), simplify = FALSE
  ), columns), stringsAsFactors = FALSE)
  out
}

opportunity <- empty_frame(environment$INV_OPPORTUNITY_COLUMNS)
opportunity[1L, ] <- NA
opportunity$opportunity_id <- "opportunity-1"
opportunity$siteID <- "TEST"
opportunity$samplingImpractical <- "location dry"
opportunity$record_status <- "unstratifiable"
opportunity$taxonomy_rows <- 0L
opportunity$has_per_sample <- FALSE
opportunity$sampling_practical <- FALSE
opportunity$primary_stratum <- FALSE
opportunity$grain_complete <- FALSE
opportunity$unstratifiable <- TRUE
opportunity$nonstandard_collection <- FALSE
opportunity$count_eligible <- FALSE
opportunity$density_eligible <- FALSE
opportunity$reported_zero_count <- FALSE
opportunity$processing_unknown <- FALSE
opportunity$taxonomy_count_unavailable <- FALSE
opportunity$displayed_zero_percent_authoritative_estimate <- FALSE
opportunity$processing_count_status <- NA_character_
opportunity$total_estimated_count <- NA_real_

site_summary <- data.frame(
  siteID = "TEST", collectDate_min = "2020-01-01",
  collectDate_max = "2020-01-01", n_events = 0, n_strata = 0,
  n_opportunities = 1, n_sampling_impractical = 1,
  n_nonstandard_collection = 0, n_unstratifiable = 1,
  n_processing_unknown = 0, n_processed_no_taxonomy = 0,
  n_taxonomy_count_unavailable = 0,
  n_displayed_zero_percent_authoritative_estimate = 0,
  n_count_samples = 0,
  n_density_samples = 0, n_taxa_recorded = 0,
  taxonomic_ranks = "", stringsAsFactors = FALSE
)

metric_names <- c(
  "mean_sample_density_m2", "mean_sample_taxa_observed",
  "mean_sample_pct_ept_of_all_estimated_count", "taxon_support_pct",
  "taxon_total_estimated_count"
)
metric_contract <- data.frame(
  metric = metric_names,
  table = c(rep("event_strata", 3L), rep("taxon_strata", 2L)),
  column = c(
    "mean_sample_density_m2", "mean_sample_taxa_observed",
    "mean_sample_pct_ept_of_all_estimated_count", "support_pct",
    "total_estimated_count"
  ),
  grain = c(rep(environment$INV_EXACT_GRAIN, 3L),
            rep(paste(environment$INV_EXACT_GRAIN, "x taxon"), 2L)),
  denominator = rep("fixture", length(metric_names)),
  boundary = rep("fixture", length(metric_names)),
  stringsAsFactors = FALSE
)

meta <- stats::setNames(vector("list", length(environment$INV_META_FIELDS)),
                        environment$INV_META_FIELDS)
meta$schema_version <- environment$INV_BUNDLE_SCHEMA_VERSION
meta$site <- "TEST"
meta$source_stamp <- "2020-01-01"
meta$built <- "2020-01-01"
meta$release <- "RELEASE-2026"
meta$collectDate_min <- "2020-01-01"
meta$collectDate_max <- "2020-01-01"
meta$aquaticSiteType <- "stream"
meta$aquatic_site_types <- "stream"
meta$lat <- 0
meta$lng <- 0
meta$elevation <- 0
meta$named_location_count <- 1
meta$n_events <- 0
meta$n_strata <- 0
meta$n_opportunities <- 1
meta$n_primary_opportunities <- 0
meta$n_count_samples <- 0
meta$n_composition_samples <- 0
meta$n_density_samples <- 0
meta$n_reported_zero_count <- 0
meta$n_unstratifiable <- 1
meta$n_processing_unknown <- 0
meta$n_taxonomy_count_unavailable <- 0
meta$n_displayed_zero_percent_authoritative_estimate <- 0
meta$n_taxa_recorded <- 0
meta$taxonomic_ranks <- ""
meta$comparison_boundary <- environment$INV_EXACT_GRAIN

source_provenance <- list(
  dpid = environment$INV_EXPECTED_DPID,
  release = environment$INV_EXPECTED_RELEASE,
  include_provisional = FALSE,
  publication_date_max = "2020-01-01",
  artifact_sha256 = paste(rep("a", 64L), collapse = ""),
  receipt_sha256 = paste(rep("b", 64L), collapse = "")
)
qc_contract <- list(
  schema_version = environment$INV_QC_AUDIT_SCHEMA_VERSION,
  retain_verbatim = TRUE,
  automatic_exclusion = FALSE,
  eligibility_effect = "none"
)
field_quality <- empty_frame(environment$INV_SOURCE_QUALITY_COLUMNS$field)
field_quality[1L, ] <- NA
field_quality$siteID <- "TEST"
field_quality$sampleID <- "sample-1"
field_quality$sampleCode <- "A"
per_sample_quality <- empty_frame(
  environment$INV_SOURCE_QUALITY_COLUMNS$per_sample
)
taxonomy_quality <- empty_frame(
  environment$INV_SOURCE_QUALITY_COLUMNS$taxonomy_processed
)
issue_log <- empty_frame(environment$INV_ISSUE_LOG_COLUMNS)
status_counts <- data.frame(
  record_status = environment$INV_RECORD_STATUS_LEVELS,
  n = rep(0L, length(environment$INV_RECORD_STATUS_LEVELS)),
  stringsAsFactors = FALSE
)
status_counts$n[status_counts$record_status == "unstratifiable"] <- 1L
source_rows <- data.frame(
  site = "TEST", collection_field_rows = 1L, metabarcode_field_rows = 0L,
  per_sample_rows = 0L, taxonomy_processed_rows = 0L, field_qc_rows = 1L,
  per_sample_qc_rows = 0L, taxonomy_qc_rows = 0L, issue_log_rows = 0L,
  stringsAsFactors = FALSE
)
reconciliation <- list(
  opportunity_rows = 1L, status_rows = 1L, primary_opportunities = 0L,
  count_eligible_samples = 0L, composition_eligible_samples = 0L,
  density_eligible_samples = 0L, reported_zero_count = 0L,
  unstratifiable = 1L, processing_unknown = 0L,
  taxonomy_count_unavailable = 0L,
  displayed_zero_percent_authoritative_estimate = 0L,
  practical_processing_count_opportunities = 0L,
  processing_count_status_counts = stats::setNames(
    rep(0L, length(environment$INV_PROCESSING_COUNT_STATUS_LEVELS)),
    environment$INV_PROCESSING_COUNT_STATUS_LEVELS
  ),
  taxonomy_rows_collapsed = 0L,
  opportunity_complete = TRUE, count_contains_density = TRUE,
  source_qc_rows_retained = c(
    field = 1L, per_sample = 0L, taxonomy_processed = 0L, issue_log = 0L
  ),
  qc_alters_metric_eligibility = FALSE
)

fixture <- list(
  schema_version = environment$INV_BUNDLE_SCHEMA_VERSION,
  opportunities = opportunity,
  event_strata = empty_frame(environment$INV_EVENT_COLUMNS),
  taxon_strata = empty_frame(environment$INV_TAXON_COLUMNS),
  site_summary = site_summary,
  meta = meta,
  metric_contract = metric_contract,
  qc = list(
    contract = qc_contract,
    status_counts = status_counts,
    source_rows = source_rows,
    source_quality = list(
      field = field_quality, per_sample = per_sample_quality,
      taxonomy_processed = taxonomy_quality
    ),
    issue_log = issue_log,
    reconciliation = reconciliation
  ),
  provenance = list(
    source = source_provenance,
    producer_schema_version = environment$INV_PRODUCER_SCHEMA_VERSION,
    science_version = "fixture", field_first = TRUE,
    exact_grain = environment$INV_EXACT_GRAIN,
    qc_contract = qc_contract,
    prohibited_inference = c(
      "site health or impairment", "population abundance",
      "raw-density cross-site ranking", "causality"
    )
  )
)

release_contract <- list(
  schema_version = environment$INV_RELEASE_CONTRACT_SCHEMA_VERSION,
  producer_schema_version = environment$INV_PRODUCER_SCHEMA_VERSION,
  bundle_schema_version = environment$INV_BUNDLE_SCHEMA_VERSION,
  science_version = "fixture",
  source = source_provenance,
  metric_contract = metric_contract,
  qc_contract = qc_contract,
  site_ids = "TEST",
  bundle_sha256 = c(TEST = paste(rep("c", 64L), collapse = "")),
  bundle_members = environment$INV_REQUIRED_BUNDLE_MEMBERS,
  support_index_only = TRUE,
  prohibited_cross_site_fields = c(
    "density_m2", "mean_sample_density_m2", "richness", "ept_richness",
    "pct_ept", "chao1", "rarefied_richness", "health_score"
  )
)

expect(isTRUE(environment$inv_validate_release_contract(
  release_contract, expected_sites = "TEST"
)), "exact reviewed release contract is accepted")
expect(isTRUE(environment$inv_validate_bundle(
  fixture, "TEST", release_contract
)), "exact Pass-9 bundle is accepted")

masked_processing_outcome <- fixture
masked_processing_outcome$opportunities$sampleID <- "sample-1"
masked_processing_outcome$opportunities$sampleCode <- "A"
masked_processing_outcome$opportunities$samplingImpractical <- "OK"
masked_processing_outcome$opportunities$has_per_sample <- TRUE
masked_processing_outcome$opportunities$sampling_practical <- TRUE
masked_processing_outcome$opportunities$processing_count_status <-
  "processed_no_taxonomy"
masked_processing_outcome$site_summary$n_sampling_impractical <- 0L
masked_processing_outcome$site_summary$n_processed_no_taxonomy <- 1L
masked_processing_outcome$qc$reconciliation[[
  "practical_processing_count_opportunities"
]] <- 1L
masked_processing_outcome$qc$reconciliation$processing_count_status_counts[
  "processed_no_taxonomy"
] <- 1L
expect(
  isTRUE(environment$inv_validate_bundle(
    masked_processing_outcome, "TEST", release_contract
  )) &&
    identical(
      unname(environment$inv_processing_count_counts(
        masked_processing_outcome$opportunities
      )[["processed_no_taxonomy"]]),
      1L
    ) &&
    identical(masked_processing_outcome$opportunities$record_status,
              "unstratifiable"),
  paste(
    "loaded app counts processed-without-taxonomy from the exclusive outcome",
    "when primary status is unstratifiable"
  )
)
stale_masked_summary <- masked_processing_outcome
stale_masked_summary$site_summary$n_processed_no_taxonomy <- 0L
expect(
  !isTRUE(environment$inv_validate_bundle(
    stale_masked_summary, "TEST", release_contract
  )),
  paste(
    "loaded app rejects a primary-status-derived processed-without-taxonomy",
    "summary that masks the exclusive outcome"
  )
)

# The dominant status is intentionally not a partition of overlapping support
# conditions. Missing exact-grain evidence precedes sampling impracticality.
overlap <- fixture
expect(isTRUE(environment$inv_validate_bundle(
  overlap, "TEST", release_contract
)), "unstratifiable status is accepted beside sampling-impractical support")
expect(identical(
  overlap$opportunities$record_status, "unstratifiable"
), "unstratifiable is the primary status under exact precedence")
expect(identical(
  unname(environment$inv_support_counts(overlap$opportunities)[c(
    "sampling_impractical", "unstratifiable"
  )]), c(1L, 1L)
), "support helper preserves overlapping marginal conditions")

# A usable zero may have area_unavailable as its dominant processing status.
zero_area <- fixture
zero_area$opportunities$sampleID <- "sample-1"
zero_area$opportunities$sampleCode <- "A"
zero_area$opportunities$eventID <- "event-1"
zero_area$opportunities$aquaticSiteType <- "stream"
zero_area$opportunities$habitatType <- "riffle"
zero_area$opportunities$samplerType <- "Surber"
zero_area$opportunities$samplingImpractical <- "OK"
zero_area$opportunities$sampling_practical <- TRUE
zero_area$opportunities$sampler_type_normalized <- "surber"
zero_area$opportunities$grain_complete <- TRUE
zero_area$opportunities$unstratifiable <- FALSE
zero_area$opportunities$primary_stratum <- TRUE
zero_area$opportunities$processing_count_status <-
  "taxonomy_count_available"
zero_area$opportunities$taxonomy_rows <- 1L
zero_area$opportunities$record_status <- "area_unavailable"
zero_area$opportunities$count_eligible <- TRUE
zero_area$opportunities$reported_zero_count <- TRUE
zero_area$opportunities$total_estimated_count <- 0
zero_area$site_summary$n_sampling_impractical <- 0L
zero_area$site_summary$n_unstratifiable <- 0L
zero_area$site_summary$n_count_samples <- 1L
zero_area$meta$n_primary_opportunities <- 1L
zero_area$meta$n_count_samples <- 1L
zero_area$meta$n_reported_zero_count <- 1L
zero_area$meta$n_unstratifiable <- 0L
zero_area$qc$status_counts$n[] <- 0L
zero_area$qc$status_counts$n[
  zero_area$qc$status_counts$record_status == "area_unavailable"
] <- 1L
zero_area$qc$reconciliation$primary_opportunities <- 1L
zero_area$qc$reconciliation$count_eligible_samples <- 1L
zero_area$qc$reconciliation$reported_zero_count <- 1L
zero_area$qc$reconciliation$unstratifiable <- 0L
zero_area$qc$reconciliation$practical_processing_count_opportunities <- 1L
zero_area$qc$reconciliation$processing_count_status_counts[] <- 0L
zero_area$qc$reconciliation$processing_count_status_counts[
  "taxonomy_count_available"
] <- 1L
zero_area$qc$reconciliation$taxonomy_rows_collapsed <- 1L
expect(isTRUE(environment$inv_validate_bundle(
  zero_area, "TEST", release_contract
)), "reported-zero support is accepted beside area-unavailable status")
expect(identical(
  unname(environment$inv_support_counts(zero_area$opportunities)[
    "reported_zero_count"
  ]), 1L
), "reported-zero total is boolean-derived rather than status-derived")

# Coordinated valid labels must not be able to replace the primitive row state.
# Each adversary also updates its dependent QC ledger, so a label-only
# reconciliation would accept it.
broken_precedence <- fixture
broken_precedence$opportunities$record_status <- "sampling_impractical"
broken_precedence$qc$status_counts$n[] <- 0L
broken_precedence$qc$status_counts$n[
  broken_precedence$qc$status_counts$record_status == "sampling_impractical"
] <- 1L
expect(!isTRUE(environment$inv_validate_bundle(
  broken_precedence, "TEST", release_contract
)), "coordinated status/QC tampering cannot bypass exact precedence")

broken_processing <- zero_area
broken_processing$opportunities$processing_count_status <-
  "taxonomy_count_unavailable"
broken_processing$qc$reconciliation$processing_count_status_counts[] <- 0L
broken_processing$qc$reconciliation$processing_count_status_counts[
  "taxonomy_count_unavailable"
] <- 1L
expect(!isTRUE(environment$inv_validate_bundle(
  broken_processing, "TEST", release_contract
)), "processing/count labels are rebuilt from primitive outcome evidence")

broken_count <- zero_area
broken_count$opportunities$count_eligible <- FALSE
broken_count$opportunities$reported_zero_count <- FALSE
broken_count$opportunities$record_status <- "count_unavailable"
broken_count$site_summary$n_count_samples <- 0L
broken_count$meta$n_count_samples <- 0L
broken_count$meta$n_reported_zero_count <- 0L
broken_count$qc$status_counts$n[] <- 0L
broken_count$qc$status_counts$n[
  broken_count$qc$status_counts$record_status == "count_unavailable"
] <- 1L
broken_count$qc$reconciliation$count_eligible_samples <- 0L
broken_count$qc$reconciliation$reported_zero_count <- 0L
expect(!isTRUE(environment$inv_validate_bundle(
  broken_count, "TEST", release_contract
)), "count eligibility is rebuilt from primitive taxonomy/count evidence")

zero_with_area <- zero_area
zero_with_area$opportunities$benthicArea_m2 <- 2
zero_with_area$opportunities$density_eligible <- TRUE
zero_with_area$opportunities$sample_density_m2 <- 0
zero_with_area$opportunities$record_status <- "reported_zero_count"
zero_with_area$site_summary$n_density_samples <- 1L
zero_with_area$meta$n_density_samples <- 1L
zero_with_area$qc$status_counts$n[] <- 0L
zero_with_area$qc$status_counts$n[
  zero_with_area$qc$status_counts$record_status == "reported_zero_count"
] <- 1L
zero_with_area$qc$reconciliation$density_eligible_samples <- 1L
expect(isTRUE(environment$inv_validate_bundle(
  zero_with_area, "TEST", release_contract
)), "valid-area reported zero follows the exact density/status projection")

broken_density <- zero_with_area
broken_density$opportunities$density_eligible <- FALSE
broken_density$opportunities$sample_density_m2 <- NA_real_
broken_density$opportunities$record_status <- "area_unavailable"
broken_density$site_summary$n_density_samples <- 0L
broken_density$meta$n_density_samples <- 0L
broken_density$qc$status_counts$n[] <- 0L
broken_density$qc$status_counts$n[
  broken_density$qc$status_counts$record_status == "area_unavailable"
] <- 1L
broken_density$qc$reconciliation$density_eligible_samples <- 0L
expect(!isTRUE(environment$inv_validate_bundle(
  broken_density, "TEST", release_contract
)), "density eligibility is rebuilt from the primitive area/count quotient")

broken_zero <- zero_with_area
broken_zero$opportunities$reported_zero_count <- FALSE
broken_zero$opportunities$record_status <- "quantified_community"
broken_zero$meta$n_reported_zero_count <- 0L
broken_zero$qc$status_counts$n[] <- 0L
broken_zero$qc$status_counts$n[
  broken_zero$qc$status_counts$record_status == "quantified_community"
] <- 1L
broken_zero$qc$reconciliation$reported_zero_count <- 0L
expect(!isTRUE(environment$inv_validate_bundle(
  broken_zero, "TEST", release_contract
)), "reported-zero support is rebuilt from the primitive count total")

broken <- fixture
broken$opportunities <- NULL
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)),
       "missing opportunity ledger is rejected")
broken <- fixture
broken$bouts <- data.frame()
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)),
       "legacy bundle member is rejected")
broken <- fixture
broken$opportunities$density_eligible <- TRUE
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)),
       "density eligibility outside count eligibility is rejected")
broken <- fixture
broken$qc <- list()
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)), "bundle without QC evidence is rejected")
broken <- fixture
broken$qc$source_quality <- NULL
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)), "bundle without source-quality inventory is rejected")
broken <- fixture
broken$provenance$source <- list()
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)), "bundle without source identity is rejected")
broken <- fixture
broken$meta$release <- "RELEASE-1900"
broken$provenance$source$release <- "RELEASE-1900"
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)), "bundle from another release is rejected")
broken <- fixture
broken$metric_contract$boundary[[1L]] <- "tampered"
expect(!isTRUE(environment$inv_validate_bundle(
  broken, "TEST", release_contract
)), "bundle metrics must match the reviewed release contract")

fixture_path <- tempfile(fileext = ".rds")
on.exit(unlink(fixture_path), add = TRUE)
saveRDS(fixture, fixture_path, version = 3)
fixture_hash <- digest::digest(file = fixture_path, algo = "sha256")
expect(isTRUE(environment$inv_verify_file_sha256(fixture_path, fixture_hash)),
       "reviewed bundle file hash is accepted")
expect(!isTRUE(environment$inv_verify_file_sha256(
  fixture_path, paste(rep("0", 64L), collapse = "")
)), "bundle bytes outside the release hash are rejected")

site_index <- as.data.frame(stats::setNames(replicate(
  length(environment$INV_SITE_INDEX_COLUMNS), NA, simplify = FALSE
), environment$INV_SITE_INDEX_COLUMNS), stringsAsFactors = FALSE)
site_index$site <- "TEST"
site_index$aquaticSiteType <- "stream"
site_index$lat <- 0
site_index$lng <- 0
site_index$elevation <- 0
site_index$collectDate_min <- "2020-01-01"
site_index$collectDate_max <- "2020-01-01"
site_count_fields <- grep("^n_", names(site_index), value = TRUE)
site_index[site_count_fields] <- 0L
site_index$taxonomic_ranks <- ""
site_index$source_stamp <- source_provenance$publication_date_max
site_index$science_version <- "fixture"
expect(isTRUE(environment$inv_validate_site_index(
  site_index, release_contract
)),
       "effort/records-only site index is accepted")
broken_index <- site_index
broken_index$n_unstratifiable <- NULL
expect(!isTRUE(environment$inv_validate_site_index(
  broken_index, release_contract
)),
       "site index without n_unstratifiable is rejected")
broken_index <- site_index
broken_index$density_m2 <- 1
expect(!isTRUE(environment$inv_validate_site_index(
  broken_index, release_contract
)),
       "site index with raw density is rejected")
broken_index <- site_index
broken_index$chao1 <- 1
expect(!isTRUE(environment$inv_validate_site_index(
  broken_index, release_contract
)), "site index with an extra biological rank field is rejected")

search_index <- list(
  schema_version = environment$INV_PRODUCER_SCHEMA_VERSION,
  taxa = empty_frame(environment$INV_SEARCH_TAXON_COLUMNS),
  sites = site_index,
  metric_contract = metric_contract,
  source = source_provenance,
  built = source_provenance$publication_date_max,
  boundary = "Exact-stratum support rows only; no density ranking."
)
expect(isTRUE(environment$inv_validate_search_index(
  search_index, release_contract, site_index
)), "search index is bound to the reviewed release and site index")
broken_search <- search_index
broken_search$source$release <- "RELEASE-1900"
expect(!isTRUE(environment$inv_validate_search_index(
  broken_search, release_contract, site_index
)), "search index from another release is rejected")
broken_search <- search_index
broken_search$sites$n_opportunities <- 99L
expect(!isTRUE(environment$inv_validate_search_index(
  broken_search, release_contract, site_index
)), "search index with a different site table is rejected")

# 2026-10 audit: status colours are keyed by record_status, one per status.
status_meta <- environment$INV_STATUS_META
expect(identical(status_meta$record_status, environment$INV_RECORD_STATUS_LEVELS),
       "status metadata rows follow the record-status levels")
expect(length(status_meta$color) == nrow(status_meta),
       "every primary status has exactly one display colour")
expect(all(grepl("^#[0-9A-Fa-f]{6}$", status_meta$color)),
       "status colours are 7-character hex values")
expect(!anyDuplicated(toupper(status_meta$color)),
       "status colours are distinct")
expect(all(status_meta$qc_level %in% c("ok", "info", "warn", "high")),
       "every primary status has a known QC review tier")
expect(!grepl('"#d4a13a", "#c97654", "#3f9e6e", "#0e8f9c"', server_text,
              fixed = TRUE) &&
         grepl("INV_STATUS_META$color[", server_text, fixed = TRUE) &&
         grepl("stats::setNames(INV_STATUS_META$color, INV_STATUS_META$label)",
               server_text, fixed = TRUE),
       "status charts look up colours by status, not by position")

# QC flags display, retain, and explain; they never filter a view.
for (id in c("qcFlagChips", "qcStatusNote", "qcStatusTable", "qcStatusCsv",
             "qcReportCsv")) {
  expect(grepl(sprintf('"%s"', id), ui_text, fixed = TRUE) &&
           grepl(sprintf("output$%s", id), server_text, fixed = TRUE),
         sprintf("UI declares and server binds %s", id))
}
expect(grepl("input$qcStatusPick", server_text, fixed = TRUE) &&
         grepl("%in% INV_RECORD_STATUS_LEVELS", server_text, fixed = TRUE) &&
         grepl("Shiny.setInputValue(\"qcStatusPick\"", app_js, fixed = TRUE),
       "QC chip picks go through one delegated handler and a validated input")
expect(grepl('setdiff(names(rows), "qcSortedBy")', server_text, fixed = TRUE),
       "the displayed per-sample QC table omits the technician hash")

# Pin cards and the vendored image tool are loaded locally, never remotely.
expect(grepl('asset_url("vendor/html-to-image/html-to-image.js")', ui_text,
             fixed = TRUE) &&
         grepl('asset_url("pincards.js")', ui_text, fixed = TRUE) &&
         file.exists(path("www/vendor/html-to-image/html-to-image.js")) &&
         file.exists(path("www/vendor/html-to-image/LICENSE")),
       "pin cards and the vendored html-to-image script are loaded locally")
for (pin in c("statusPin", "timelinePin", "densityPin", "compositionPin")) {
  expect(grepl(sprintf('id = "%s"', pin), ui_text, fixed = TRUE),
         sprintf("pinnable chart box %s is present", pin))
}
pincards_js <- paste(readLines(path("www/pincards.js"), warn = FALSE,
                               encoding = "UTF-8"), collapse = "\n")
expect(!grepl("smtSaveScatter|smtSaveClimate|smtSaveQcCard|qcCardRequest",
              pincards_js),
       "pincards.js carries no exports for inputs this app does not have")

# Copy voice: no em dash in visible app strings.
em_dash_hits <- function(file) {
  lines <- readLines(path(file), warn = FALSE, encoding = "UTF-8")
  code <- lines[!grepl("^\\s*(#|//|/?\\*)", lines)]
  sum(grepl("\u2014|&mdash;|&#8212;|&#x2014;", code, perl = TRUE))
}
for (file in c("server.R", "R/inv_helpers.R", "R/report_pdf.R",
               "R/sampling_notes.R", "www/pincards.js", "www/dialog-focus.js")) {
  expect(em_dash_hits(file) == 0L,
         sprintf("%s has no em dash on a non-comment line", file))
}

# ---- 2026-12 effort pass: sampling notes and effort-aware numbers ----------
# R/sampling_notes.R is the one source for the dated notes. Every note obeys
# the copy limits on every committed site, every measured number quoted in
# SAMPLING_NOTES is recomputed here from data/sites/*.rds, and each changed
# estimator has a regression on a real site where old and new values differ.
sys.source(path("R/sampling_notes.R"), envir = environment)
site_files <- sort(list.files(path("data", "sites"), pattern = "[.]rds$",
                              full.names = TRUE))
bundles <- stats::setNames(lapply(site_files, readRDS),
                           sub("[.]rds$", "", basename(site_files)))
expect(length(bundles) == 34L, "the effort checks read all 34 committed sites")
expect(identical(names(environment$SAMPLING_NOTES),
                 environment$INV_SAMPLING_NOTE_COLUMNS),
       "SAMPLING_NOTES has the shared column contract")
all_notes <- do.call(rbind, lapply(names(bundles), function(site) {
  environment$sampling_notes_for(site, bundles[[site]])
}))
expect(nrow(all_notes) >= 3L * 34L,
       "every site gets at least the three network-wide notes")
expect(all(nchar(all_notes$label) <= 40L),
       "every sampling-note label is at most 40 characters")
expect(all(lengths(strsplit(all_notes$text, "[[:space:]]+")) <= 30L),
       "every sampling note is at most 30 words")
expect(all(grepl("[.]$", all_notes$text)) &&
         !any(grepl("[.] [A-Z]", all_notes$text)),
       "every sampling note is one sentence")
expect(all(all_notes$kind %in% environment$INV_SAMPLING_NOTE_KINDS) &&
         all(nzchar(all_notes$source_label)) &&
         all(grepl("^https://", all_notes$source_url)),
       "every sampling note has a known kind and a NEON or bundle source")
expect(!any(grepl("—", c(all_notes$label, all_notes$text))),
       "sampling notes carry no em dash")

event_year <- function(opportunities) substr(as.character(opportunities$eventID), 6L, 9L)
all_opportunities <- do.call(rbind, lapply(bundles, function(b) {
  b$opportunities[, c("siteID", "eventID", "collectDate", "samplingImpractical",
                      "sampling_practical", "count_eligible", "sampleID")]
}))
bout_size <- table(all_opportunities$eventID)
bout_year <- substr(names(bout_size), 6L, 9L)
expect(all(tapply(as.integer(bout_size), bout_year, stats::median) == 8),
       "design note: the median bout has 8 samples in every year of the release")
logistics_year <- substr(as.character(all_opportunities$collectDate), 1L, 4L)[
  tolower(trimws(all_opportunities$samplingImpractical)) %in% "logistical"
]
logistics_by_year <- table(logistics_year)
expect(identical(names(which.max(logistics_by_year)), "2020") &&
         max(logistics_by_year) > 4 * max(logistics_by_year[names(logistics_by_year) != "2020"]),
       "COVID note: logistical cancellations cluster in 2020")
blde <- bundles$BLDE$opportunities
blde_2022 <- blde[event_year(blde) == "2022", , drop = FALSE]
expect(length(unique(blde_2022$eventID)) == 3L && nrow(blde_2022) == 24L &&
         !any(blde_2022$sampling_practical %in% TRUE) &&
         !any(blde_2022$count_eligible %in% TRUE),
       "flood note: BLDE's three 2022 bouts took no samples")
rank_rows <- do.call(rbind, lapply(bundles, function(b) {
  t <- b$taxon_strata
  data.frame(site = t$siteID, year = as.integer(substr(t$eventID, 6L, 9L)),
             species = t$taxonRank %in% c("species", "subspecies"),
             stringsAsFactors = FALSE)
}))
before_lab <- tapply(rank_rows$species[rank_rows$year %in% 2018:2022],
                     rank_rows$site[rank_rows$year %in% 2018:2022], mean)
after_lab <- tapply(rank_rows$species[rank_rows$year %in% 2023:2024],
                    rank_rows$site[rank_rows$year %in% 2023:2024], mean)
paired <- intersect(names(before_lab), names(after_lab))
expect(length(paired) == 34L &&
         sum(after_lab[paired] < before_lab[paired]) == 27L,
       "second-lab note: the species-level share fell at 27 of 34 sites")

# D1: the taxon chart plots mean density per m², not the summed count. At
# MCRA (step pool, Surber) Baetis bicaudatus cx. summed 14 over 3 samples in
# April 2021 and 116 over 8 in June 2023: an 8.3-fold rise in the old bar,
# 3.1-fold in density.
mcra_taxa <- bundles$MCRA$taxon_strata
baetis_bar <- function(event) {
  key <- sprintf("MCRA␞MCRA.%s␞stream␞stepPool␞surber", event)
  rows <- environment$inv_taxon_density_rows(
    mcra_taxa[mcra_taxa$stratum_key == key, , drop = FALSE]
  )
  rows[grepl("^Baetis bicaudatus", rows$scientificName), , drop = FALSE]
}
baetis_2021 <- baetis_bar("20210414")
baetis_2023 <- baetis_bar("20230606")
expect(nrow(baetis_2021) == 1L && nrow(baetis_2023) == 1L &&
         baetis_2021$total_estimated_count == 14 &&
         baetis_2023$total_estimated_count == 116 &&
         abs(baetis_2021$mean_sample_density_m2 - 50.18) < 0.01 &&
         abs(baetis_2023$mean_sample_density_m2 - 155.91) < 0.01,
       "taxon density bars: MCRA Baetis plots 50.2 and 155.9 per m², not 14 and 116")
baetis_csv <- environment$inv_taxa_csv(baetis_2023)
expect(identical(names(baetis_csv), environment$INV_TAXA_CSV_COLUMNS) &&
         baetis_csv$sum_expanded_count_over_n_count_eligible_samples == 116 &&
         !"total_estimated_count" %in% names(baetis_csv),
       "taxon CSV keeps the raw sum only under its denominator-bearing name")
expect(grepl("x = ~mean_sample_density_m2", server_text, fixed = TRUE) &&
         !grepl("x = ~total_estimated_count", server_text, fixed = TRUE),
       "the taxon chart's x axis is mean density")

# D2: the hero tile names the years taxa recorded pools.
expect(identical(environment$inv_taxa_recorded_years(
  bundles$SYCA$taxon_strata, bundles$SYCA$event_strata), "2017 to 2024") &&
    identical(environment$inv_taxa_recorded_years(
      bundles$ARIK$taxon_strata, bundles$ARIK$event_strata), "2014 to 2024"),
  "taxa recorded spans: SYCA 2017 to 2024, ARIK 2014 to 2024")
post_deploy_browser <- paste(readLines(path("scripts/post_deploy_browser.mjs"),
                                       warn = FALSE), collapse = "\n")
expect(grepl('label: "taxa recorded, 2017 to 2024", value: "245"',
             post_deploy_browser, fixed = TRUE),
       "the post-deploy probe expects SYCA's dated taxa-recorded tile")

# D3: the stratum series break at missed bouts and carry the dated marks.
bigc <- bundles$BIGC
bigc_riffle <- bigc$event_strata[
  bigc$event_strata$habitatType == "riffle" &
    bigc$event_strata$samplerType == "surber" &
    is.finite(as.numeric(bigc$event_strata$mean_sample_density_m2)), , drop = FALSE
]
bigc_breaks <- environment$inv_series_break_dates(
  bigc_riffle$collectDate_min, bigc_riffle$eventID,
  environment$inv_site_events(bigc$opportunities)
)
expect(sum(format(bigc_breaks, "%Y") == "2020") == 3L,
       "BIGC riffle series breaks at its three missed 2020 bouts, so 2019 never joins 2021")
bigc_series <- environment$inv_insert_series_breaks(
  data.frame(plot_date = as.Date(bigc_riffle$collectDate_min),
             value = as.numeric(bigc_riffle$mean_sample_density_m2)),
  bigc_breaks
)
gap_rows <- which(is.na(bigc_series$value))
expect(length(gap_rows) == length(bigc_breaks) &&
         all(diff(as.numeric(bigc_series$plot_date)) >= 0),
       "series breaks are empty rows in date order")
bigc_dates <- as.Date(bigc_riffle$collectDate_min)
bigc_marks <- environment$inv_effort_marks(
  environment$sampling_notes_for("BIGC", bigc),
  c(min(bigc_dates) - 45, max(bigc_dates) + 45), range(bigc_dates),
  width_px = 600
)
mark_text <- vapply(bigc_marks$annotations, `[[`, character(1), "text")
expect(setequal(mark_text, c("Standard ID targets from October 2018",
                             "2020: COVID, fewer visits",
                             "2023: second lab, fewer species IDs")) &&
         sum(vapply(bigc_marks$shapes, `[[`, character(1), "type") == "rect") == 1L,
       "BIGC series carry the October 2018 and 2023 lines and the 2020 band")
mark_hover <- vapply(bigc_marks$annotations, `[[`, character(1), "hovertext")
mark_hover_lines <- unlist(strsplit(mark_hover, "<br>", fixed = TRUE))
expect(all(grepl("Source: ", mark_hover, fixed = TRUE)) &&
         all(nchar(mark_hover_lines) <= 56L) &&
         length(mark_hover_lines) > length(mark_hover),
       "each mark's hover gives its sentence and source in short lines that stay inside the chart")

# D4 and D5: notes measured from the bundle.
cupe_notes <- environment$sampling_notes_for("CUPE", bundles$CUPE)
expect("May 2015: 8 STREON-reach samples" %in% cupe_notes$label &&
         any(grepl("8 extra samples from the STREON reach, the downstream 500 m (16 in total)",
                   cupe_notes$text, fixed = TRUE)),
       "CUPE May 2015 carries its 8 STREON-reach samples of 16")
expect(identical(
  environment$inv_sampler_swap_sentence(bigc$event_strata, "stream", "run"),
  paste("NEON sampled this run with Surber (2018 to 2019), Hess (2021 to 2023)",
        "and modified kicknet (2024); each sampler is its own series, so compare",
        "a sampler only with itself.")
), "BIGC run names its three samplers and their years")
swap_matches_samplers <- vapply(bundles, function(b) {
  st <- b$event_strata
  st <- st[!is.na(as.Date(substr(st$collectDate_min, 1L, 10L))), , drop = FALSE]
  groups <- unique(st[c("aquaticSiteType", "habitatType")])
  all(vapply(seq_len(nrow(groups)), function(i) {
    in_group <- st$aquaticSiteType == groups$aquaticSiteType[[i]] &
      st$habitatType == groups$habitatType[[i]]
    several <- length(unique(st$samplerType[in_group])) > 1L
    sentence <- environment$inv_sampler_swap_sentence(
      st, groups$aquaticSiteType[[i]], groups$habitatType[[i]]
    )
    identical(several, !is.null(sentence))
  }, logical(1)))
}, logical(1))
expect(all(swap_matches_samplers),
       "a sampler-swap sentence appears exactly where a habitat had several samplers")
bigc_effort <- environment$sampling_effort_by_year(bigc$opportunities)
expect(identical(unlist(bigc_effort[bigc_effort$Year == "2020", -1L],
                        use.names = FALSE), c(3L, 24L, 24L, 0L)),
       "effort table: BIGC 2020 had 3 bouts, 24 planned samples, none taken")
syca <- bundles$SYCA
syca_effort <- environment$sampling_effort_by_year(syca$opportunities)
expect(identical(unlist(syca_effort[syca_effort$Year == "2022", -1L],
                        use.names = FALSE), c(3L, 24L, 0L, 24L)),
       "effort table leaves out SYCA's May 2022 special grab: 3 bouts, 24 planned samples")
syca_riffle <- syca$event_strata[
  syca$event_strata$habitatType == "riffle" &
    syca$event_strata$samplerType == "surber" &
    is.finite(as.numeric(syca$event_strata$mean_sample_density_m2)), , drop = FALSE
]
syca_breaks <- environment$inv_series_break_dates(
  syca_riffle$collectDate_min, syca_riffle$eventID,
  environment$inv_site_events(syca$opportunities)
)
expect(as.Date("2019-04-02") %in% syca_breaks &&
         !as.Date("2022-05-24") %in% syca_breaks,
       "SYCA riffle breaks at its uncounted April 2019 bout, not at the May 2022 special grab")
expect(length(environment$inv_mean_identified_by_stratum(
  bundles$SYCA$opportunities)) == 0L,
  "bundles without n_individuals_identified show no identified column")

# The climate driver card on the Event strata tab (R/climate.R is the shared
# layer; R/annual_signals.R builds and reads the yearly feed).
expect(grepl('climate_load("data/climate_aquatic.rds")', text[["global.R"]], fixed = TRUE) &&
         grepl('read_app_rds("data/annual_signals.rds")', text[["global.R"]], fixed = TRUE) &&
         grepl("inv_annual_signals_problems(CLIM_FEED)", text[["global.R"]], fixed = TRUE),
       "global.R loads the aquatic weather file and a yearly feed that meets its contract")
expect(grepl('uiOutput("climateDriver")', text[["ui.R"]], fixed = TRUE) &&
         grepl('"climResponse"', text[["ui.R"]], fixed = TRUE),
       "the Event strata tab carries the climate card and its switch")
expect(grepl("survey_month = month", text[["server.R"]], fixed = TRUE),
       "the card passes each site's usual bout month to the layer")
expect(grepl("ln$note", text[["server.R"]], fixed = TRUE) &&
         grepl("ln$pixel_caveat", text[["server.R"]], fixed = TRUE),
       "the card shows the layer's survey note and pixel caveat when it returns them")
expect(grepl("label_positions(", text[["server.R"]], fixed = TRUE) &&
         !grepl("output_climScatter", text[["server.R"]], fixed = TRUE),
       "the card's scatter places year labels with label_positions() and never reads its width")

# Layer 2026-12-4: the card's page text keeps each statistic on one line. Every
# card line, the detail's setting line and its "in context" sentence pass
# through climate_nbsp() where they become HTML, so a phone cannot break "r =",
# "p =" or a degree value from its number. The "Why this driver" line is table
# text with no statistic and takes no call. Read from server.R's parse tree.
nbsp_exprs <- parse(path("server.R"), keep.source = FALSE)
nbsp_fn <- function(e) if (is.call(e)) paste(deparse(e[[1]]), collapse = "") else ""
nbsp_text <- function(e) paste(deparse(e, width.cutoff = 500L), collapse = " ")
nbsp_find <- function(e, pred) {
  hits <- list()
  visit <- function(x) {
    if (is.call(x)) {
      if (pred(x)) hits[[length(hits) + 1L]] <<- x
      for (i in seq_along(x)[-1]) if (!identical(x[[i]], quote(expr = ))) visit(x[[i]])
    } else if (is.expression(x) || is.list(x) || is.pairlist(x)) {
      for (i in seq_along(x)) if (!identical(x[[i]], quote(expr = ))) visit(x[[i]])
    }
  }
  visit(e)
  hits
}
nbsp_unnamed <- function(call) {
  a <- as.list(call)[-1]
  nm <- names(a)
  if (is.null(nm)) a else a[!nzchar(nm)]
}
nbsp_card <- nbsp_find(nbsp_exprs, function(e) nbsp_fn(e) %in% c("<-", "=") &&
                         identical(nbsp_text(e[[2]]), "output$climateDriver"))
nbsp_divs <- if (length(nbsp_card) == 1L) nbsp_find(nbsp_card[[1]], function(e)
  nbsp_fn(e) == "div" && grepl("ec-clim-line", nbsp_text(e$class %||% ""), fixed = TRUE)) else list()
nbsp_lines <- if (length(nbsp_card) == 1L) nbsp_find(nbsp_card[[1]], function(e)
  nbsp_fn(e) == "line" && grepl("^ln\\$", nbsp_text(e[[3]] %||% ""))) else list()
expect(length(nbsp_card) == 1L && length(nbsp_divs) == 1L &&
         all(vapply(nbsp_divs, function(d) {
           u <- nbsp_unnamed(d); length(u) == 1L && nbsp_fn(u[[1]]) == "climate_nbsp"
         }, logical(1))) && length(nbsp_lines) == 5L,
       "the card's line() helper prints climate_nbsp(x), and all five card lines go through it")
nbsp_detail <- nbsp_find(nbsp_exprs, function(e) nbsp_fn(e) == "observeEvent" &&
                           identical(nbsp_text(e[[2]]), "input$climDetail"))
nbsp_ctx <- if (length(nbsp_detail) == 1L) nbsp_find(nbsp_detail[[1]], function(e)
  nbsp_fn(e) == "tags$p" && identical(e$class, "clim-context")) else list()
expect(length(nbsp_ctx) == 1L && length(nbsp_unnamed(nbsp_ctx[[1]])) == 1L &&
         nbsp_fn(nbsp_unnamed(nbsp_ctx[[1]])[[1]]) == "climate_nbsp",
       "the detail's \"in context\" sentence passes through climate_nbsp()")
nbsp_set <- if (length(nbsp_detail) == 1L) nbsp_find(nbsp_detail[[1]], function(e)
  nbsp_fn(e) == "tags$b" && grepl("ln$setting", nbsp_text(e), fixed = TRUE)) else list()
expect(length(nbsp_set) == 1L && identical(nbsp_text(nbsp_unnamed(nbsp_set[[1]])[[1]]), "climate_nbsp(ln$setting)"),
       "the detail's setting line is tags$b(climate_nbsp(ln$setting))")
nbsp_why <- if (length(nbsp_detail) == 1L) nbsp_find(nbsp_detail[[1]], function(e)
  nbsp_fn(e) == "tags$p" && grepl("Why this driver", nbsp_text(e), fixed = TRUE)) else list()
expect(length(nbsp_why) == 1L &&
         !length(nbsp_find(nbsp_why[[1]], function(e) nbsp_fn(e) == "climate_nbsp")),
       "the \"Why this driver\" line is table text and takes no climate_nbsp() call")

# Chart widths are steadied (Small Mammal pull request 111): no chart reads its
# width from session$clientData; one observer per chart keeps a width until it
# moves by 24 px, and every id a chart asks for is one that is watched.
server_code <- sub("#.*$", "", strsplit(text[["server.R"]], "\n", fixed = TRUE)[[1]])
client_reads <- grep("clientData", server_code, value = TRUE)
ids_in <- function(pattern) {
  found <- unlist(regmatches(server_code, gregexpr(pattern, server_code)))
  unique(sub('.*"([A-Za-z]+)".*', "\\1", found))
}
width_list <- regmatches(text[["server.R"]],
                         regexpr('CHART_WIDTH_IDS <- c\\([^)]*\\)', text[["server.R"]]))
watched <- if (length(width_list)) {
  gsub('"', "", regmatches(width_list, gregexpr('"[A-Za-z]+"', width_list))[[1]], fixed = TRUE)
} else character()
asked <- unique(c(ids_in('chart_width\\("[A-Za-z]+"\\)'),
                  ids_in('series_axis\\([^,]+, "[A-Za-z]+"'),
                  ids_in('taxon_chart_shape\\("[A-Za-z]+"\\)')))
expect(length(client_reads) == 2L &&
         any(grepl("session$clientData[[input_name]]", client_reads, fixed = TRUE)) &&
         any(grepl("session$clientData$url_search", client_reads, fixed = TRUE)) &&
         grepl("abs(x - cur) >= 24", text[["server.R"]], fixed = TRUE),
       "the only clientData reads are the steadied width observer and the URL query")
expect(length(watched) == 5L && length(asked) == 5L && setequal(asked, watched),
       sprintf("every chart that asks for its width is watched (asked: %s)", paste(asked, collapse = ", ")))

# A tab chosen at "ready" stays chosen (2026-12-05). A load ends with
# nav_select("tabs", landing), which reaches the browser with the rest of that
# flush, while a custom message goes out at once: sent straight after it, the
# loadDone hid the overlay before the switch landed, and a tab chosen then was
# switched back. So in any block that switches tabs, a later loadDone or
# countUp goes out from session$onFlushed(). Refused loads switch no tab and
# send loadDone at once. The browser check is scripts/check_tab_after_load.mjs.
on_session <- function(f, fn) {
  is.call(f) && identical(f[[1]], as.name("$")) &&
    identical(f[[2]], as.name("session")) && identical(f[[3]], as.name(fn))
}
ready_sends <- function(e, flushed = FALSE) {
  if (!is.call(e)) return(NULL)
  out <- NULL
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 2L &&
      is.character(e[[2]]) && e[[2]] %in% c("loadDone", "countUp")) {
    out <- data.frame(msg = e[[2]], flushed = flushed)
  }
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, ready_sends(e[[i]], inner))
  }
  out
}
tab_switch <- function(s) {
  is.call(s) && identical(s[[1]], as.name("nav_select")) && length(s) >= 3L &&
    identical(s[[2]], "tabs")
}
switch_blocks <- list()
find_switch_blocks <- function(e) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1]], as.name("{"))) {
    stmts <- as.list(e)[-1L]
    k <- which(vapply(stmts, tab_switch, logical(1)))
    if (length(k)) {
      after <- do.call(rbind, lapply(stmts[seq_along(stmts) > min(k)], ready_sends))
      switch_blocks[[length(switch_blocks) + 1L]] <<-
        if (is.null(after)) data.frame(msg = character(), flushed = logical()) else after
    }
  }
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) find_switch_blocks(e[[i]])
  }
}
server_exprs <- parse(path("server.R"), keep.source = FALSE)
for (ex in server_exprs) find_switch_blocks(ex)
all_sends <- do.call(rbind, lapply(server_exprs, ready_sends))
expect(length(switch_blocks) >= 1L &&
         all(vapply(switch_blocks, function(s) all(s$flushed), logical(1))) &&
         any(vapply(switch_blocks, function(s) {
           all(c("loadDone", "countUp") %in% s$msg[s$flushed])
         }, logical(1))),
       "after nav_select(\"tabs\", ...) a load sends its countUp and loadDone from session$onFlushed(), not at once")
expect(!is.null(all_sends) && any(all_sends$msg == "countUp") &&
         all(all_sends$flushed[all_sends$msg == "countUp"]),
       "server.R sends countUp only from session$onFlushed()")
js_lines <- strsplit(text[["www/app.js"]], "\n", fixed = TRUE)[[1]]
js_code <- js_lines[!grepl("^\\s*(//|/?\\*)", js_lines)]
done_calls <- grep("smtLoadDone(", js_code, fixed = TRUE, value = TRUE)
count_body <- regmatches(text[["www/app.js"]],
                         regexpr("function animateCount\\(el\\) \\{[\\s\\S]*?\\n\\}",
                                 text[["www/app.js"]], perl = TRUE))
js_nc <- paste(js_code, collapse = "\n")
done_handler <- regmatches(js_nc, regexpr(
  'invAddH\\("loadDone", function \\(msg\\) \\{[\\s\\S]*?\\n    \\}\\);', js_nc, perl = TRUE))

# Focus after a load (2026-12-06): Mosquito's hero-band focus with Water
# Chemistry's guard. The server marks the load that opened a site with
# loadDone list(ok = TRUE), sent from session$onFlushed() after the flush that
# renders the hero; every refused load sends list(), so it moves no focus. On
# ok the browser stops any scroll still running and focuses #heroStats
# .hero-band (tabindex -1) without scrolling while the band's top is on screen,
# unless the person is already on a visible control outside the splash and the
# map popup. The browser measurement is in
# docs/BUILD-TEST-HANDOFF.md (2026-12-06).
done_payloads <- function(e, flushed = FALSE) {
  if (!is.call(e)) return(NULL)
  out <- NULL
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 3L &&
      identical(e[[2]], "loadDone")) {
    out <- data.frame(payload = paste(deparse(e[[3]]), collapse = " "), flushed = flushed)
  }
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, done_payloads(e[[i]], inner))
  }
  out
}
payloads <- do.call(rbind, lapply(server_exprs, done_payloads))
ok_sends <- if (is.null(payloads)) NULL else payloads[payloads$payload == "list(ok = TRUE)", , drop = FALSE]
expect(!is.null(payloads) && nrow(ok_sends) == 1L && all(ok_sends$flushed) &&
         all(payloads$payload[payloads$payload != "list(ok = TRUE)"] == "list()"),
       "server.R: one loadDone carries ok = TRUE, sent from session$onFlushed() after a load; every other loadDone sends list()")
expect(length(done_handler) == 1L &&
         grepl("if \\(msg && msg\\.ok\\) \\{\\n        if \\(smtHeroFocusOff\\) smtHeroFocusOff\\(\\);\\n        if \\(!smtFocusHeroBand\\(\\)\\) smtFocusHeroOnNextRender\\(\\);\\n      \\}",
               done_handler, perl = TRUE) &&
         lengths(regmatches(js_nc, gregexpr("smtFocusHeroBand(", js_nc, fixed = TRUE))) == 2L,
       "www/app.js: the loadDone handler focuses the hero band only when the server says ok, and nothing else calls smtFocusHeroBand()")
focus_fn <- regmatches(js_nc, regexpr("function smtFocusHeroBand\\(\\) \\{[\\s\\S]*?\\n\\}", js_nc, perl = TRUE))
at <- function(s, x) regexpr(x, s, fixed = TRUE)[[1]]
guard_terms <- c("a !== document.body", "a !== document.documentElement", "a !== band",
                 "document.contains(a)", "a.getClientRects().length > 0",
                 'a.closest("#splash")', 'a.closest(".leaflet-popup")')
stop_scroll <- 'window.scrollTo({ top: window.scrollY, left: window.scrollX, behavior: "instant" });'
expect(length(focus_fn) == 1L &&
         at(focus_fn, 'document.querySelector("#heroStats .hero-band")') > 0L &&
         all(vapply(guard_terms, function(x) at(focus_fn, x) > 0L, logical(1))) &&
         at(focus_fn, "if (inUse) return true;") > 0L &&
         at(focus_fn, stop_scroll) > 0L &&
         at(focus_fn, "if (inUse) return true;") < at(focus_fn, stop_scroll) &&
         at(focus_fn, stop_scroll) < at(focus_fn, "var top = band.getBoundingClientRect().top;") &&
         at(focus_fn, "var top = band.getBoundingClientRect().top;") < at(focus_fn, 'band.setAttribute("tabindex", "-1");') &&
         at(focus_fn, 'band.setAttribute("tabindex", "-1");') < at(focus_fn, "band.focus({ preventScroll: true })") &&
         at(focus_fn, "if (top < 0 || top >= window.innerHeight) window.scrollTo(0, 0);") >
           at(focus_fn, "band.focus({ preventScroll: true })"),
       "www/app.js: smtFocusHeroBand() leaves a person on a visible control outside the splash and the map popup, then stops any running scroll and focuses the band (tabindex -1) without scrolling while its top is on screen")
expect(grepl("#heroStats .hero-band:focus-visible { outline: 3px solid #0e8f9c; outline-offset: 5px; }",
             inverts_css, fixed = TRUE) &&
         grepl("#heroStats .hero-band:focus:not(:focus-visible) { outline: none; }",
               inverts_css, fixed = TRUE),
       "www/inverts.css: the focused hero band shows the picker's focus ring to keyboard users and none to pointer users")
expect(length(done_calls) == 2L &&
         sum(grepl("^function smtLoadDone\\(", done_calls)) == 1L &&
         length(done_handler) == 1L &&
         grepl("^invAddH\\(\"loadDone\", function \\(msg\\) \\{\\n      smtLoadDone\\(\\);\\n",
               done_handler, perl = TRUE) &&
         length(count_body) == 1L && !grepl("smtLoadDone", count_body, fixed = TRUE),
       "www/app.js: only the loadDone handler calls smtLoadDone(); the hero count-up only counts")
# After a ?site= load, "change site" showed the picker with zoom buttons only:
# Leaflet keeps a render that arrived while the map was hidden until the
# widget's own resize() runs. kickMaps calls it for the picker.
kick_at <- regexpr('invAddH("kickMaps"', text[["www/app.js"]], fixed = TRUE)
resize_at <- regexpr('HTMLWidgets.find("#nationalPicker");\n          if (w && w.resize && el.clientWidth > 0) w.resize(el.clientWidth, el.clientHeight);',
                     text[["www/app.js"]], fixed = TRUE)
expect(kick_at > 0L && resize_at > kick_at,
       "kickMaps calls the picker widget's own resize() once the picker has a width")

# The overlay's safety net (2026-12-06). When no loadDone comes, smtLoadStart()
# writes a note at 90 s and lifts the overlay 5 s later. The 5 s lift was an
# unstored setTimeout inside the 90 s callback, so a late loadDone and a new
# start inside those 5 s let the earlier load's lift close the new load's
# overlay; and nothing put the note back, so after one slow load every later
# load opened with the 90 s note. Each step is now stored in smtSafetyTimer,
# which smtLoadDone() and the next smtLoadStart() clear first, and each start
# puts the page's own note back before it sets the timer (as in Small Mammal's
# scripts/test_ready_signal.R). Both checks fail on main bb6ced2; the browser
# version is the safety-net part of scripts/check_tab_after_load.mjs.
js_src <- gsub("/\\*.*?\\*/", "", text[["www/app.js"]], perl = TRUE)   # block comments out
js_src <- gsub("(^|[^:\"'\\\\])//[^\n]*", "\\1", js_src, perl = TRUE)  # line comments out
body_of <- function(src, name) {
  at <- regexpr(sprintf("function %s(", name), src, fixed = TRUE)
  if (at < 0) return("")
  chars <- strsplit(substring(src, at), "")[[1]]
  open <- match("{", chars)
  if (is.na(open)) return("")
  depth <- 0L
  for (i in seq.int(open, length(chars))) {
    if (chars[i] == "{") depth <- depth + 1L
    if (chars[i] == "}") {
      depth <- depth - 1L
      if (depth == 0L) return(paste(chars[(open + 1L):(i - 1L)], collapse = ""))
    }
  }
  ""
}
count_of <- function(x, re) sum(gregexpr(re, x, perl = TRUE)[[1]] > 0)
load_start <- body_of(js_src, "smtLoadStart")
load_done <- body_of(js_src, "smtLoadDone")
n_set <- count_of(load_start, "\\bsetTimeout\\s*\\(")
n_kept <- count_of(load_start, "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(")
lift_re <- "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(\\s*smtLoadDone\\s*,\\s*5000\\s*\\)"
clear_at <- regexpr("clearTimeout(smtSafetyTimer)", load_start, fixed = TRUE)
set_at <- regexpr("smtSafetyTimer = setTimeout(", load_start, fixed = TRUE)
expect(n_set >= 2L && n_kept == n_set &&
         count_of(js_src, "\\bsetTimeout\\s*\\(\\s*smtLoadDone\\b") == 1L && count_of(load_start, lift_re) == 1L &&
         grepl("^\\s*clearTimeout\\(smtSafetyTimer\\);", load_done) && clear_at > 0 && set_at > clear_at,
       sprintf(paste("www/app.js: every timer smtLoadStart() sets is stored in smtSafetyTimer (%d of %d), the one",
                     "timed lift is smtSafetyTimer = setTimeout(smtLoadDone, 5000), and smtLoadDone() and",
                     "smtLoadStart() clear smtSafetyTimer first"), n_kept, n_set))
note_keep <- regexpr("if (!note.dataset.base) note.dataset.base = note.textContent;", load_start, fixed = TRUE)
note_back <- regexpr("note.textContent = note.dataset.base;", load_start, fixed = TRUE)
expect(grepl('var note = document.querySelector(".load-note");', load_start, fixed = TRUE) &&
         note_keep > 0 && note_back > note_keep && set_at > note_back,
       "www/app.js: smtLoadStart() puts the overlay's first note back before it sets the safety timer")

cat(sprintf("Loaded-app contract checks passed (%d checks).\n", checks))
