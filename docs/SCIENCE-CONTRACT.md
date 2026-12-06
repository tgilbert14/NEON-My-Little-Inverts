# My Little Inverts: scientific contract

## Purpose and estimand

My Little Inverts describes the released record of NEON aquatic
macroinvertebrate collection and laboratory processing. Its population of
opportunities is the non-metabarcoding portion of `inv_fieldData`; its biological
summaries are properties of collected and processed records. The app does not
estimate site populations, ecological condition, habitat quality, or absence.

The contract version for Pass 9 is `2.1.0`.

## Source authority

The only accepted source request is:

| Field | Required value |
| --- | --- |
| Product | `DP1.20120.001` |
| Product name | Macroinvertebrate collection |
| Release | `RELEASE-2026` |
| Provisional data | `false` |
| Package | `basic` |
| Site and time | all released sites and dates |
| DOI | `10.48443/hp56-s582` |

The fetch must retain the complete returned object family, embedded release
citation, table classes, field classes, schema metadata, and raw row inventories.
The immutable raw RDS SHA-256 and a validated source receipt bind all derived
files to that exact source. Fetch evidence alone carries
`publication_authorized=false` and cannot enter publication.

`variables_20120` may arrive as `data.table/data.frame`. Persisting a
`data.table` includes the process-local `.internal.selfref` external pointer, so
canonicalization may remove that attribute and only that attribute. Column
projection must use read-only `[[` extraction into a base-data-frame view; no
source object may be coerced or changed by reference.

## Opportunity ledger

1. Each non-`.DNA` `inv_fieldData` row becomes exactly one opportunity.
2. An opportunity remains present if collection was impractical, its exact
   comparison grain is incomplete, a per-sample record is absent, taxonomy is
   absent, or count is unavailable.
3. The `.DNA` family is retained in source/QC inventories but quarantined from
   this morphology-based collection estimand.
4. Every canonical per-sample processing record reconciles to exactly one
   practical field opportunity. A practical opportunity may legitimately lack a
   per-sample child; any taxonomy child must still reconcile to that field parent.
   One known auxiliary photo-identification per-sample row is retained in raw
   evidence and quarantined from science.
5. Every opportunity keeps primitive source evidence alongside derived booleans
   and status. Validators recompute the derived fields from those primitives.

### Mutually exclusive record status

Every opportunity has exactly one `record_status` under deterministic
precedence:

- `unstratifiable`
- `sampling_impractical`
- `nonstandard_collection`
- `processing_unknown`
- `processed_no_taxonomy`
- `count_unavailable`
- `area_unavailable`
- `density_unavailable`
- `reported_zero_count`
- `quantified_community`

The status is a display partition, not the only evidence. Sampling practicality,
nonstandard collection, grain completeness, count availability, area
availability, and reported-zero state also remain independent support flags.
Their totals may overlap the mutually exclusive partition.

For practical opportunities, `processing_count_status` independently partitions
the laboratory outcome into `processing_unknown`, `processed_no_taxonomy`,
`taxonomy_count_unavailable`, or `taxonomy_count_available`. This prevents an
unstratifiable collection flag from hiding what happened in processing.

## Comparison grain and eligibility

The quantitative comparison grain is exactly:

```text
site × event × aquaticSiteType × habitatType × samplerType
```

An opportunity enters a primary stratum only when those fields are recorded and
the collection is not one of the special-ID `GRAB`, `BRYOZOAN`, or `MACROALGAE`
records. Those records remain auditable as nonstandard collections.

Eligibility is metric-specific:

- **Count eligible:** exact grain complete and a finite, nonnegative published
  expanded-count result is available.
- **Composition eligible:** count eligible with a positive total expanded count.
  Reported-zero samples remain in the count denominator but do not manufacture a
  composition.
- **Density eligible:** count eligible plus a finite positive published benthic
  area. Sample density is the expanded-count total divided by that area.
- **Occurrence support:** a taxon is present only from a positive valid expanded
  count. Zero support is filled only across count-eligible processed samples in
  the same exact stratum.

Count and density eligibility must never be coupled. Missing area cannot erase a
count, and missing taxonomy/count cannot become an observed zero.

## Taxonomy reconciliation

- The basic package omits expanded-package slide identity. The source contract
  proves that raw taxonomy `uid` is nonblank and unique for all rows, retains the
  omitted-field metadata, and uses `uid` only as the audited row identity.
- All raw taxonomy rows remain in the source authority. Rows are collapsed only
  after exact sample reconciliation and only under the documented taxon identity.
- Rows without `acceptedTaxonID` and without a count remain explicit unresolved
  taxonomy/count outcomes. They never create a zero or an invented taxon.
- Identification rank remains attached to every derived taxon. A mixed-rank
  “taxa recorded” total is descriptive support, not species richness. Wherever
  it is shown (hero tile, PDF report, narrative, site summary CSV) it carries the
  years it spans, as in “taxa recorded, 2017 to 2024”, and one click away the
  sentence that it is pooled over those years, all habitats and samplers, and
  mixed identification ranks, and grows with the number of samples and years.
- EPT means a positive taxon record classified to Ephemeroptera, Plecoptera, or
  Trichoptera. Unknown-order positive counts remain in the composition
  denominator, and order-classification support is shown beside EPT share.
- A published taxonomy `subsamplePercent` displayed as zero is not rewritten.
  For the one receipt-bound affected sample, the finite published
  `estimatedTotalCount` is the authoritative count and the anomaly remains an
  explicit support flag.

## QC and issue evidence

The release retains, verbatim where available:

- field `dataQF`;
- per-sample `dataQF`, sorting-QC dates and values, sorter identity, PDE, and PTD;
- taxonomy `qcChecked` and `dataQF`; and
- the complete issue log plus deterministic site/date scope annotations.

These are contextual review evidence. They do not automatically exclude a row or
change metric eligibility. Any future exclusion rule requires a new science
contract version, denominator impact report, adversarial tests, and expert review.

## Cross-site and public-claim limits

The network view may compare only effort and record-support fields: opportunities,
events, exact strata, eligible samples, processing outcomes, QC support, and
mixed-rank taxon-record counts. It must not present density, expanded-count totals,
richness, EPT share, or another biological value as a raw site ranking.

Public labels and exports must keep the denominator and grain adjacent to every
metric. Required caveats are:

- expanded laboratory counts are not population abundance;
- collection density is not population density;
- taxa recorded is not estimated richness;
- EPT share is descriptive, not a condition score; and
- not detected is not absent.

Inside one exact stratum the taxon chart shows each taxon's mean collection
density per square metre (`mean_sample_density_m2`: the mean over the stratum's
samples with a usable area, a sample without the taxon counted as zero). The
summed expanded count is no longer charted; it stays in the taxon CSV only, as
`sum_expanded_count_over_n_count_eligible_samples`, because a sum grows with the
number of samples taken.

## Sampling effort and resolution notes

Field effort is close to fixed in this product: each bout takes 8 samples, 5 in
the main habitat and 3 in the second, and the median bout has 8 in every year of
`RELEASE-2026`. What changes over time is where and with what those samples were
taken, and how finely they were identified. `R/sampling_notes.R` is the one
source for these notes. The two stratum series, the “How this site was sampled”
dialog (effort by year plus the dated notes), the PDF report, the event-strata
CSV (`sampling_notes`, `streon_reach_samples`) and the notes CSV all read
`sampling_notes_for()`.

- **Dated changes from NEON documentation.** October 2018: labs identify to
  NEON's standard taxonomic targets (user guide section 5.5; issue 16338 dates it
  January 2018). March to December 2020: COVID-19 cancellations (issue 17916),
  shown at a site only when its bundle has a sample marked impractical for
  logistics in that window (16 of 34 sites). June to October 2022: the
  Yellowstone flood closed BLDE (issue 68017). 2023: a second taxonomy lab
  (issue 102404); the species-rank share of identifications fell at 27 of 34
  sites. A change that persists is a dashed line and a gap is a light band on
  both stratum series; a line is drawn only where the series has points on both
  sides of it, and its hover gives the sentence and the source.
- **Missed bouts.** A stratum series breaks at every site bout between two
  plotted events that has no point of its own, and in any calendar year with no
  bout, so a line never joins across a gap. An event made only of special-ID
  collections (GRAB, BRYOZOAN, MACROALGAE) is not a bout: SYCA's May 2022 grab
  does not break the riffle series. The effort-by-year table leaves those
  collections out too (8 grab rows in this release).
- **STREON reach, measured from the sampleID prefix.** Samples whose ID starts
  `STCU`, `STKG`, `STMA` or `STWA` were taken in the STREON reach, the downstream
  500 m (user guide section 3.6). NEON says they count like any other sample, so
  they stay in every denominator; the dialog names each bout that has them and
  the stratum hover says how many of a point's samples came from that reach. In
  this release: CUPE May 2015, KING July 2015 and WALK July 2015 (8 of 16 each),
  and MAYF November 2014 (3 of 11).
- **Sampler swaps, measured from the event strata.** Where one water type and
  habitat at a site was sampled with more than one sampler across years (21 of
  34 sites), the Event strata tab names each sampler and its years; each sampler
  stays its own series.
- **Laboratory effort, written from the next refresh.** The producer adds two
  opportunity columns: `n_individuals_identified`, the sum of `individualCount`
  over the sample's processed taxonomy rows (NA when any of those counts is
  missing, negative or not a whole number), and `subsample_percent`, the
  `inv_persample` `subsamplePercent` when it lies in (0, 100]. Both are NA unless
  the sample is count-eligible. Taxa per sample rises with the number of animals
  identified, so the event-strata table shows the mean beside it once the columns
  exist; no rarefaction is made. This is an additive change inside schema
  `2.1.0`: bundles built before it stay valid, the release verifier accepts the
  base opportunity columns alone or followed by exactly these two, and when they
  are present it recomputes both from the raw taxonomy and per-sample tables.
  `n_individuals_identified` sums every processed taxonomy row for the sample,
  so it can include large or rare animals picked outside the subsample. It is
  not yet a fixed-count base: no 300-animal floor or rarefaction is built on it
  until that is checked against real tables.
- **NEON's bout number, carried when published.** `inv_fieldData` `boutNumber`
  is not a required source column: no one has confirmed that every release
  publishes it, and a missing column never stops a fetch. When the field table
  has it, the producer writes it on every opportunity as published (a whole
  number from 1, else NA); when it does not, the column is NA. This is an
  additive change inside schema `2.1.0`: bundles built before it stay valid; the
  release verifier accepts the base opportunity columns, the base followed by
  the two laboratory-effort columns, or those followed by `boutNumber`, checks
  its domain, and replays it from the raw field table (NA where the raw table
  has no such column). It never sets a season: the yearly number below takes
  every bout's season from its date. The committed `RELEASE-2026` bundles do
  not carry it.

## The yearly number behind the climate driver card

The Event strata tab has one climate driver card per site (the suite's shared
layer, `R/climate.R`). The card needs one number per site and calendar year, a
grain this app did not have before. It is defined here and built only by
`scripts/build_annual_signals.R` from the committed bundles into
`data/annual_signals.rds` (rules in `R/annual_signals.R`). The same file is the
feed the NEON Cross-Product Response Atlas reads (contract
`neon-annual-signals-v1`).

What the yearly number is:

- **One stratum per site.** The water type, habitat and sampler with the most
  usable years; coverage chooses it, the values never do (SYCA: run, core
  sampler; COMO: riffle, Surber sampler). Only primary-stratum samples count,
  and samples from the STREON reach are left out so every year comes from the
  same reach. Every per-event view keeps them.
- **Two signals.** `inv_density` is each bout's mean collection density over
  the stratum's density-eligible samples, on a log10 scale. `inv_ept_share` is
  each bout's mean EPT share over its positive-total count-eligible samples, in
  percentage points, built for wadeable streams only.
- **Set against the site's usual for each bout season.** Each bout's value
  minus the site's mean for that bout season (the first, second or third bout
  of the year), averaged over the year's bouts, so a year that missed a bout is
  not read as a change. Every bout's season comes from its collection date, at
  every site: K is the most common number of bouts in a year (ties to the
  larger); a year with K bouts numbers them by date; each season's centre is
  the median day of year over those years; a year with fewer bouts keeps their
  order and takes the nearest distinct seasons; a year with more gives each
  bout its nearest season. NEON's `boutNumber` never sets a season, so the
  feed does not change on the day the column first arrives (lead decision,
  2026-12-05). Where a bundle carries it, `scripts/build_annual_signals.R`
  prints per site how many bouts it numbers differently from the date rule,
  for the person who reviews the refresh; that never fails the build.
- **Thin years.** A year is thin with fewer than 2 bouts or 4 usable samples in
  the stratum, or when another sampler replaced this one in one of that year's
  bouts (a sampler used beside it in the same bout, such as snag beside core at
  MAYF, is not a replacement). Thin years keep their value, are drawn hollow on
  the card's scatter, and are left out of every test. A year inside the series
  with no usable sample has no value, and its note says why (SYCA 2018: all 15
  planned run samples were recorded dry).

What it is not:

- Not population abundance or condition. Collection density is not population
  density, and EPT share is descriptive, not a condition score.
- Not comparable between sites. Each site's number is relative to its own usual
  in its own stratum. The card tests one site against its own weather, never
  compares r between sites, and the network view still shows no biological
  value as a site ranking.
- Not a pooled site mean. It never mixes water types, habitats or samplers;
  a year where the sampler changed is thin, never blended.
- Not a test of flow. The weather is Daymet at the site's coordinates; rain at
  the sampling point is not stream discharge, and the card says what it waits
  for where discharge is the expected driver. NEON moved its aquatic sampling
  windows from January 2026; bouts after that may sit in other weeks, which the
  date rule would need checking against.

Every row's note names its stratum, and the thin rule, units and signal
sentences travel with the file. `scripts/test_annual_signals.R` tests the bout
rule, that `boutNumber` (absent, all NA, or numbered against the date rule)
leaves the feed unchanged, the count of bouts it numbers differently, the
stratum and thin rules, the committed feed and the card lines;
`scripts/check_annual_signals.R` proves the committed feed equals a fresh
build.

## Acceptance invariants

A release is scientifically admissible only when independent validation proves:

- one ledger row per non-`.DNA` field opportunity and the exact 34-site roster;
- one exclusive record status per opportunity and one exclusive practical
  processing/count status;
- primitive-to-derived status, count, density, and zero-state equivalence;
- exact source/receipt/citation/schema/class identity;
- exact per-sample and taxonomy reconciliation, including all quarantines;
- taxon support and zero-fill remain within the exact stratum;
- bundle, index, demo, manifest, and production identities form one
  content-addressed release; and
- a second clean build from the same raw authority is byte-identical.

The executable authority is in `scripts/inv_source_contract.R`,
`scripts/inv_science_contract.R`, `scripts/inv_producer.R`, and
`scripts/inv_release_verifier.R`. This document explains those gates; it does not
override them.
