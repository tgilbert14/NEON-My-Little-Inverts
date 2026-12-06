# NEON My Little Inverts

An unofficial R/Shiny explorer for NEON's **Macroinvertebrate collection**
(`DP1.20120.001`): the aquatic invertebrates the National Ecological
Observatory Network collected from stream, river, and lake bottoms at 34 sites.
Pick a site to see every field record NEON made there and what became of each
sample, compare collection events that used the same habitat and sampler, see
which taxa turned up in one sampling stratum, and compare sampling effort across
the network. Part of the Desert Data Labs NEON series.

[![Shiny](https://img.shields.io/badge/built%20with-Shiny-1f9bcf?logo=rstudio)](https://shiny.posit.co/)
[![R](https://img.shields.io/badge/R-4.5.2-276DC3?logo=r)](https://www.r-project.org/)
[![Data](https://img.shields.io/badge/data-NEON%20DP1.20120.001-1a7f37)](https://data.neonscience.org/data-products/DP1.20120.001)

**Live:** the [Posit Connect Cloud app](https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/)
and the [Pages cover](https://tgilbert14.github.io/NEON-My-Little-Inverts/).

![The app's first screen: the "What lives below the surface?" poster with a screenprint of a mayfly nymph, a caddisfly case, a snail and an amphipod, above the start of the site map](assets/hero-first-screen.jpg)

## Use it in a minute

The site picker starts on Sycamore Creek (SYCA), Arizona. The suite's usual
default, SRER, is a dry-land site with no aquatic sampling.

1. **Pick a site.** Scroll to the map and tap a dot (its colour is the water
   type), then press **Explore this site**. **About this site** opens a short
   site card instead, and the panel below the map picks a site by state and name.

   ![The national site map with the Sycamore Creek popup open, showing 193 field opportunities and 121 count-eligible samples, with Explore this site and About this site buttons](assets/walkthrough-01-site-map.jpg)

2. **Read the site's record.** The top band counts what NEON recorded here.
   The ledger gives every field record one status, including samples that could
   not be collected, and the timeline shows those statuses by year.

   ![The SYCA overview: five headline counts, the stratum caveat, the processing-status ledger bar chart and the opportunities-by-year chart](assets/walkthrough-02-overview.jpg)

3. **Compare like with like.** On **Event strata**, pick one water type,
   habitat, and sampler; each point is then one collection event sampled that
   way. Hover a point for its sample counts, or tap it to pin a card. Dashed
   lines and light bands mark dated changes in how NEON sampled and identified
   (October 2018, 2020, 2023), the line breaks where a bout was missed, and
   **How this site was sampled** under each chart opens the site's effort by
   year with each note and its source. The card at the top of the tab gives
   the site's climate setting and the weather driver stated for its yearly
   collection density or EPT share (a small switch picks which); **Why this
   driver, and the years behind it** opens the reason, the years and the
   weather source.

   ![Event strata for SYCA stream riffles sampled with a Surber sampler: denominator cards, mean density by event with standard-error bars, and the EPT share by event, each with the 2020 COVID band, the 2023 second-lab line and a break at every missed bout](assets/walkthrough-03-event-strata.jpg)

4. **Look inside one stratum.** On **Taxon records**, choose one event, water
   type, habitat, and sampler. The bars show the share of count-eligible
   samples each taxon turned up in and its mean collection density per square
   metre; the table below lists every taxon.

   ![Taxon records for one SYCA stratum: sample support and mean collection density per square metre for the top 24 of 25 taxa, each name with its identification rank](assets/walkthrough-04-taxon-records.jpg)

5. **Compare effort across the network.** **Network effort** plots any two
   effort or record counts for all 34 sites. It compares how much was sampled,
   not the condition of a site.

   ![The network effort scatter of field opportunities against count-eligible samples for 34 sites, coloured stream, river and lake](assets/walkthrough-05-network-effort.jpg)

6. **Check the flags and take the rows with you.** On **QC + provenance**, tap a
   flag to list its field rows, then download them, the full QC report, the
   complete opportunity ledger, or the codebook as CSV.

   ![The QC tab with the Stratum fields unavailable flag selected, its explanation, and the 60 matching field rows](assets/walkthrough-06-qc-flags.jpg)

## Highlights

- **Field-first ledger.** Every non-DNA field record stays in the app, including
  planned samples that could not be collected and samples whose lab outcome is
  unknown. Missing, unknown, and a reported laboratory zero stay separate.
- **Event strata.** Density and EPT composition by event, only after water
  type, habitat, and sampler are fixed. Density points resting on fewer than
  three samples are grey; diamonds mark points where NEON flagged a sample.
- **Taxon records.** Sample support and mean collection density per m² inside
  one exact stratum, with each name's identification rank and EPT membership.
- **Climate driver card.** On Event strata, each site's climate setting from
  Daymet weather at its own coordinates and the driver the suite's table states
  for it before any test, set against the site's yearly collection density or
  EPT share (shared layer version 2026-12-3). Of the 68 cards (34 sites, two
  numbers each), 58 state no weather driver and say what they wait for (NEON
  discharge, ice-off, water temperature, for example); 10 state one: WLOU's
  collection density is suggestive, 7 show no clear link yet, and SYCA's EPT
  share and TECR's collection density have 5 of the 6 years a test needs. No
  correlation is shown under six years. At nine sites the card adds that the
  weather is read at the sampling point: snow that falls higher in the
  catchment is not counted (BLDE, COMO, MCRA, REDB, TECR, WLOU), or the stream
  drains a far larger area (ARIK, BLUE, SYCA). The yearly numbers are also the
  feed the Cross-Product Response Atlas reads.
- **How each site was sampled.** Effort by year (bouts, samples planned, not
  taken, counted) and dated notes with sources: the October 2018 taxonomic
  standard, 2020 COVID-19 cancellations, the 2023 second lab, STREON-reach
  samples and sampler swaps. The same notes mark both stratum series and go into
  the PDF report and the event-strata CSV.
- **Network effort.** Opportunity, event, sample-eligibility, processing-status,
  and record counts for all 34 sites, with no biological ranking. A taxon search
  lists every exact stratum where a positive count of that name was recorded.
- **QC + provenance.** Clickable processing-status flags with per-flag and QC
  report CSVs; NEON's field, sorting, and taxonomy quality fields and the
  product issue log; the metric contract; and the source and build receipt. A
  flag never removes a row.
- **Take it with you.** Pin cards on the Overview and Event strata charts save
  as a PNG with the pins; every chart has a PNG camera; the main tables download
  as CSV; each site has a one-page PDF report and a summary CSV.
- **Works at phone width.** One-row tabs, wrapped chart labels, and tables that
  scroll inside their cards.

<img src="assets/phone-first-screen.jpg" width="300" alt="The app's first screen on a 375 px phone: a one-line top bar, the poster art, the title What lives below the surface?, and the Choose an aquatic site button">

## How the numbers work

Definitions are copied from the app's metric contract, codebook, and on-screen
notes. Every value keeps its exact grain:
`site × event × aquaticSiteType × habitatType × samplerType`.

| Number | Definition | Caveat |
| --- | --- | --- |
| Field opportunities | Each NEON field record is one row, including planned samples that could not be collected (DNA samples are left out). Each row has one main status. | A sample with no lab record, or with a lab record but no taxonomy, stays unknown. It is never counted as zero. |
| Count-eligible samples | Processed samples with usable expanded counts. | Count and density eligibility are separate contracts. |
| Density-eligible samples | Count-eligible samples with usable benthic area. | Missing area does not erase count or occurrence records. |
| Collection events | Distinct NEON collection events among records that sit in an exact quantitative stratum. | Records outside a stratum stay in the ledger. |
| Taxa recorded, first to last year | Positive-count accepted taxon identities over the years named on the tile. | Pooled over those years, all habitats and samplers, and mixed identification ranks; it grows with the number of samples and years, so it is not richness. A family can appear beside its own genera. |
| Mean sample density (per m²) | Arithmetic mean of sample densities among density-eligible samples in one exact stratum. | Descriptive collection density; not a population estimate. Error bars are one sample standard error when at least two samples have a usable density; they are not population uncertainty. |
| EPT share | Mean sample EPT expanded-count share; all positive counts, including unknown order, remain in the denominator. | Descriptive only, never a water-quality score. |
| Assigned to an order | Mean share of positive expanded counts whose order is recorded. | A classification-support diagnostic for the EPT and order summaries. |
| Taxon support | Positive-count samples divided by count-eligible samples for one taxon in one exact stratum; eligible samples without the taxon are zero-filled. | Processed samples with no taxonomy are unknown and excluded, not verified absences. |
| Taxon collection density (per m²) | Mean individuals per m² over the samples with a usable area in one exact stratum, a sample without the taxon counted as zero. | Collection density, not a population estimate. The summed expanded count is in the taxon CSV only, as `sum_expanded_count_over_n_count_eligible_samples`, because a sum grows with the number of samples. |
| Yearly collection density (climate card) | In one water type, habitat and sampler per site, each bout's mean collection density (log10) minus the site's mean for that bout season, averaged over the year's bouts. | Within one site only; not population density. A year with under 2 bouts or 4 samples, or a sampler change, is thin and left out of tests. |
| Yearly EPT share (climate card) | The same, for each bout's mean EPT share, in percentage points; wadeable streams only. | Descriptive, not a condition score; within one site only. |
| Reported zero | A usable expanded laboratory count reported as zero. | Not a field-verified absence. |
| Unavailable | Unavailable or inapplicable under the stated denominator. | Never silently converted to zero. |

Cross-site views show sampling effort and record counts only. Taxa recorded
pools all years, habitats, and samplers, mixes identification levels, and is not
adjusted for how much each site was sampled, so it is not a richness comparison
between sites.

## Data

- **Product.** NEON Macroinvertebrate collection,
  [`DP1.20120.001`](https://data.neonscience.org/data-products/DP1.20120.001),
  pinned to `RELEASE-2026`
  ([doi:10.48443/hp56-s582](https://doi.org/10.48443/hp56-s582)), basic
  package, provisional data excluded. 34 aquatic sites, 7,198 field
  opportunities, collected 2014-07-01 to 2024-11-26.
- **Last refreshed.** The 34 site bundles were built from a full `RELEASE-2026`
  fetch on 2026-08-04 (`data/source_receipt.json`). While the release pin holds,
  the monthly run rebuilds only the derived indexes from these bundles, so the
  data changes when the pin moves to a new release.
- **What is kept out.** `.DNA` field rows are inventoried separately as
  metabarcoding material. `GRAB`, `BRYOZOAN`, and `MACROALGAE` special-ID
  records stay auditable as nonstandard collections but are excluded from the
  quantitative strata.
- **QC fields kept as evidence.** Field `dataQF`; per-sample `dataQF`,
  `qcSortDate`, `qcSortingEfficacy`, `qcIterationCount`, `qcPercentSimilarity`,
  `qcEnumerationDifference`, `qcTaxonomicDifference` and `qcSortedBy`; taxonomy
  `qcChecked` and `dataQF`. They are shown and retained, never used to drop a
  row. `qcSortedBy` (NEON's pseudonymous sorter ID) stays in the bundle but is
  not shown.
- **Cite the data as:** NEON (National Ecological Observatory Network).
  Macroinvertebrate collection (DP1.20120.001), RELEASE-2026.
  https://doi.org/10.48443/hp56-s582. Dataset accessed from
  https://data.neonscience.org on 2026-08-04.

The full estimand and edge-case rules are in
[docs/SCIENCE-CONTRACT.md](docs/SCIENCE-CONTRACT.md). Data are CC BY 4.0. Not
affiliated with NEON, Battelle, or the NSF.

## Run it locally

Run from the repository root with R 4.5.2 (the version the deploy manifest
pins). The app reads only the committed bundles; it needs no NEON token.

```sh
Rscript -e 'cat(R.version.string, "\n")'
Rscript -e 'pkgs <- c("shiny", "bslib", "bsicons", "dplyr", "tidyr", "stringr", "tibble", "plotly", "leaflet", "DT", "shinyjs", "shinycssloaders", "RColorBrewer", "htmltools", "digest", "jsonlite"); install.packages(setdiff(pkgs, rownames(installed.packages())), repos = "https://cloud.r-project.org")'
Rscript -e 'shiny::runApp(".", port = 7414, launch.browser = FALSE)'
```

Then open <http://127.0.0.1:7414/>. Before you push, run the same checks CI
runs (the app's own tests are listed in `ci/test.sh`):

```sh
bash ci/local.sh
```

[`ci/README.md`](ci/README.md) explains each step.

A full NEON fetch (`scripts/fetch_inv_all.R`) needs a `NEON_TOKEN`; see
`.env.example`.

## How it refreshes and deploys

- **Refresh.** `.github/workflows/refresh-data.yml` runs every Saturday at
  13:17 UTC (06:17 in Arizona) and proceeds in the first week of the month.
  Scheduled runs rebuild the derived files from the committed bundles. A full
  NEON download is manual (`workflow_dispatch` with `skip_download=false`) and
  uses the `NEON_TOKEN` secret. Every run also checks NEON for a newer release
  and for issue-log entries newer than the committed fetch.
- **Review branch, not main.** A producer job builds the candidate, a separate
  validator checks the source, science contract, 34-site roster, app source and
  manifest, and only then does a restricted publisher push
  `automation/invert-data-refresh`, and only from a run on `main`. It opens or
  updates one `data-refresh` issue, warns if it replaces a candidate still
  waiting for review, and never pushes `main` or opens its own PR.
- **Pull requests.** Every pull request has to pass one workflow, `check`
  (`.github/workflows/check.yml`, explained in [`ci/README.md`](ci/README.md)).
  It runs the tests in `ci/test.sh`, starts the app, and checks
  `manifest.json`: file checksums against the files, and package names,
  versions and sources against what it installs from the dated snapshot.
- **Deploy.** Posit Connect Cloud watches `main`, so a person's reviewed merge
  is the deploy. The `live` workflow then waits until Pages and Connect both
  serve the merged release identity and checks the live pages in a browser; a
  failure opens or updates a production-outage issue.
- **Release identity.** `release/production-identity.json` and
  `docs/release.json` bind the data, the published files, every root
  `docs/*.md` except the handoff, and the manifest's package records. `check`
  recomputes the identity from the committed files and fails if the committed
  copies differ. After a change, `node ci/manifest.mjs fix` (R with jsonlite
  and digest) rewrites both identity files and the manifest checksums; commit
  them with the change.

### Data pipeline

```text
scripts/fetch_inv_all.R            exact RELEASE-2026 fetch -> raw RDS + evidence + source receipt
scripts/build_inv_data.R           verified source -> science contract -> 34 site bundles + indexes
scripts/build_cross_site.R         network index from the hashed site bundles (no fetch)
scripts/build_search_index.R       taxon search index from the hashed site bundles (no fetch)
scripts/build_annual_signals.R     yearly feed for the climate card and the Atlas (no fetch)
scripts/check_annual_signals.R     committed yearly feed equals a rebuild (content, within 1e-6)
scripts/verify_refresh_candidate.R independent candidate, roster, schema and headline-oracle gate
scripts/check_derived_drift.R      committed indexes equal a rebuild from the bundles (content, not bytes)
scripts/write_release_identity.R   Pages and Connect release identity (write and verify modes)
scripts/regen_release_identity.R   local identity rewrite; `node ci/manifest.mjs fix` runs it
scripts/post_deploy_smoke.sh       waits for both hosts to serve the exact validated identity
scripts/post_deploy_browser.mjs    live browser check of the cover and the Connect app
```

## Release-bump procedure (RELEASE-2027 and later)

NEON publishes a new release each January. The app stays on its pinned release
until a person moves it; the weekly run goes red when a newer release appears.

1. Change the release tag, DOI and citation object everywhere they are pinned:
   `scripts/inv_source_contract.R` (`INV_RELEASE`, `INV_CITATION_OBJECT`),
   `scripts/fetch_inv_all.R`, `scripts/build_inv_data.R`,
   `scripts/inv_producer.R`, `scripts/inv_science_contract.R`,
   `scripts/inv_release_verifier.R`, `scripts/write_release_identity.R`
   (`RELEASE`, `DOI`, `CITATION_OBJECT`, `PRODUCTION_RELATIONS`),
   `scripts/post_deploy_smoke.sh`, `global.R` (`NEON_RELEASE`, `NEON_DOI`),
   `R/inv_helpers.R`, `scripts/check_loaded_app_contract.R`,
   `.github/workflows/refresh-data.yml`, the cover's footer in
   `docs/index.html`, `AGENTS.md`, this README, and the fixtures in
   `scripts/test_inv_source_contract.R`, `scripts/test_inv_science_contract.R`,
   `scripts/test_post_deploy_smoke.sh` and `scripts/test_release_identity.R`.
2. Dispatch **Propose immutable NEON invert refresh** with `skip_download=false`
   from a branch that carries step 1. Read the source receipt and relation
   counts it reports, update the pinned relations, and re-baseline the frozen
   headline oracle in `scripts/inv_headline_oracles.R` from the new validated
   bundles only after the source, science and verifier gates pass.
3. Update `docs/SCIENCE-CONTRACT.md` and `docs/EXPERT-REVIEW.md` if NEON changed
   a field, a sampling protocol or the issue log in a way that touches the
   estimand, then `docs/DATA-TAKEAWAYS.md` from the receipt-bound release.
   Re-verify that every Insecta row still has an order before keeping the
   "Assigned to an order" note that no unassigned count can be EPT.
4. Open one reviewed PR whose head passes `check`, including the
   exact-identity check. The merge is the deploy; then confirm the `live`
   workflow proves the new release identity on Pages and Connect.

## Repo layout

```text
global.R, ui.R, server.R   the Shiny app: data loading and theme, layout, every output
R/                         contract helpers (inv_helpers.R), PDF report, site names and types,
                           the shared climate layer (climate.R) and the yearly feed (annual_signals.R)
www/                       stylesheets, app.js, pincards.js, poster art, vendored html-to-image
data/                      34 site bundles, network and search indexes, release contract, source receipt,
                           the yearly feed, and the climate layer's weather file, driver table and settings
data-sample/demo.rds       small demo bundle
release/                   production-identity.json (validator output)
manifest.json              Connect Cloud manifest (validator output; terra 1.8-50, no neonUtilities)
docs/                      Pages cover (index.html), release.json, science contract, project status, handoff
scripts/                   fetch, producer, validator, identity and manifest writers, tests, gates
assets/                    README screenshots (not deployed)
.github/workflows/         check.yml (every pull request), live.yml (after each merge), refresh-data.yml
ci/                        what the check and live workflows run (see ci/README.md)
```

The pin-card PNG export uses html-to-image (MIT), vendored byte for byte from
NEON-Breeding-Birds@67b3b39 into `www/vendor/html-to-image/` with its licence, so
the app loads no remote script.

## The rest of the suite

| App | NEON product | Links |
| --- | --- | --- |
| Small Mammal Tracker | `DP1.10072.001` | [app](https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/) |
| Plant Diversity Explorer | `DP1.10058.001` | [app](https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Plant-Diversity/) |
| Breeding Bird Explorer | `DP1.10003.001` | [app](https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Breeding-Birds/) |
| Plant Phenology Explorer | `DP1.10055.001` | [app](https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/) |
| Vegetation Structure Explorer | `DP1.10098.001` | [app](https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/) |
| Ground Beetle Tracker | `DP1.10022.001` | [app](https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/) |
| Water Chemistry Analyte Viewer | `DP1.20093.001` | [app](https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/) |
| Mosquito Pulse | `DP1.10043.001` | [app](https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Mosquito-Pulse/) |
| NEON Cross-Product Response Atlas | cross-product | [app](https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/) · [cover](https://tgilbert14.github.io/NEON-Driver-Cascade/) |
| NEON Site Explorer and Living X-Ray | static site | [site](https://tgilbert14.github.io/NEON-Site-Explorer/) |

Built by Desert Data Labs in Tucson, Arizona. Questions or feedback:
desertdatalabs@gmail.com.

## License

The code in this repository is released under the [MIT License](LICENSE): use it, change it and share it, and keep the copyright and license notice with any copy. Copyright (c) 2026 Desert Data Labs LLC.

The NEON data shown here is not covered by that license. It belongs to the National Ecological Observatory Network and is used under [NEON's data policy](https://www.neonscience.org/data-samples/data-policies-citation), which asks that you cite the data product and release you use.
