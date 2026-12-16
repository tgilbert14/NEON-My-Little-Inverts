# My Little Inverts: build/test handoff

## 2026-12-15: shared climate layer of 2026-12-15 [Claude] (America/Phoenix)

- Branch `fix/stat-line-breaks` from `origin/main` at `38941c5`, for a draft
  pull request to `main`; a bounded worker for the lead, following
  `neon-polish-2026-12/BATCH-2026-12-15-BRIEF.md`.
- `R/climate.R` (`846fe21e`) and `scripts/test_climate.R` (`7d518b0a`) copied
  byte for byte from `LAYER-2026-12-15`. `climate_nbsp()` now also binds <,
  >, and the two or-equal signs beside r and p, typed or as HTML names. No
  card line changes: the old and new `climate_nbsp()` give the same text for
  all 126 card lines the layer test builds.
- Nothing new is wrapped: the card's `line()` helper, the detail's "in
  context" sentence and its setting line already pass through
  `climate_nbsp()`, and the app prints no statistic of its own as page text.
- Measured (this Mac, Playwright 1.62.1 Chromium, mobile viewport with touch,
  `INV_LIVE=0`, no NEON token, outside requests refused; `main` from
  `git archive`): SYCA, WLOU and COMO at 320, 375 and 390 px, the Event
  strata card for both yearly numbers and its detail. On `main` and here
  alike: 15 r or p statistics read, 0 split, each one bound by a no-break
  space. The statistic text is the same; no console or page errors.
- Release identity
  `sha256:768dfe0ca79022a80c100a285f2b302cb088aa5ce0ab241bd760655560dcaed6`
  at `38941c5`, now
  `sha256:05d1bbb0476973b6f439837bc1063daedbe73d0bc60fb6b446937c0ba738fdbe`,
  by `node ci/manifest.mjs fix` (its PRE_FIX); two manifest checksums
  (`R/climate.R`, `release/production-identity.json`), 65 files.
- `BOOT_PORT=8430 bash ci/local.sh` passed (1 min 40 s): 86 climate checks
  with 5 skipped, 187 loaded-app contract checks, the identity rewrite, boot
  ok, "phone ok: ?site=SYCA, then HOPB through the picker, at 390 px",
  manifest 65 files.
- Not verified: WebKit, Firefox, a real phone, other widths, text Plotly
  draws as SVG, the deployed app, the refresh workflow (not dispatched).
- Next action: the lead reviews the draft pull request.

## 2026-12-09: dialog focus returns to the opener [Claude] (America/Phoenix)

- `www/dialog-focus.js`, the shared suite block (version 4, byte copy, md5
  `8f62d373fa194fc91c31a124a2ef33ed`), loaded in `ui.R` right after
  `pincards.js` with `asset_url()`. The phone session checks it through
  `DIALOG_OPENERS` in `ci/app.conf` (template `ci/phone.mjs` md5
  `e36cabf38645d40ddc859727a9320336`). Next action: the lead reviews the draft
  pull request.

## 2026-12-06: shared layer 2026-12-4, statistics kept on one line, and the CI guard (America/Phoenix)

- Branch `layer/2026-12-4` from `origin/main` at `5c03a45`, for a draft pull
  request to `main`. Nothing is merged. A bounded worker for the lead.
- The five layer files copied byte for byte from the 2026-12-4 release:
  `R/climate.R` (`e30e92d5`), `data/driver_priors.csv` (`97cccfda`),
  `data/climate_aquatic.rds` (`63df4bb4`), `data/aquatic_settings.csv`
  (`83f47d26`) and `scripts/test_climate.R` (`14b198e3`; 85 checks pass, 5
  skip in an app copy). `climate_ci_check()` passes. The release is wording
  only: no card changes tier and no number moves.
- The one card line that changes, SYCA's collection density (also its "Why
  this driver" text), read off the page at 375 and 1440 px:
  - before: "No weather driver is stated for collection density here. Rain
    totals mix floods that scour the bed and drying that shrinks it; the
    three-year Sycamore Creek record shows a seasonal cycle that floods did
    little to alter."
  - after: "No weather driver is stated for collection density here. Rain
    totals mix floods that scour the bed and drying that shrinks it; a
    three-year record at one desert stream showed a seasonal cycle that floods
    did little to alter."
  No test pinned the old sentence (searched `scripts/`, `server.R`,
  `global.R` and `R/`), so none changed for it.
- `climate_nbsp()` on the page text: the card's `line()` helper
  (`server.R:779`), which prints the five card lines (`:781-785`); the
  detail's "in context" sentence (`:864`); the detail's setting line (`:892`).
  Not the "Why this driver" line (`:893`). The app prints no statistic of its
  own as HTML text, so nothing else is wrapped.
- `scripts/check_loaded_app_contract.R`: four new checks (186, was 182), read
  from the parse tree. The first fails on `5c03a45`; each of the others fails
  on a copy with its one call removed (or, for the why line, added), and the
  first also on a copy where one card line bypasses `line()`.
- Measured (Playwright Chromium, `git archive` of `5c03a45` and the branch,
  `INV_LIVE=0`, no NEON token, outside requests refused), WLOU and COMO on the
  Event strata tab, the card and the detail:

  | | `5c03a45` | branch |
  | --- | --- | --- |
  | 375 px: statistics, lines, broke | 5 on 3 lines, 1 broke (COMO "r = ±0.71") | 5 on 3, 0 |
  | 1440 px | 5 on 3, 0 broke | 5 on 3, 0 |
  | card from 320 to 430 px, 1 px steps | WLOU broke at 27 widths, COMO at 38 | 0 and 0 |
  | statistics holding a no-break space | 0 of 10 | 10 of 10 |
  | console or page errors (with SYCA) | 0 | 0 |

- CI template from TG-Data-Apps `990deec`: `ci/parse.R` runs
  `ci/setter-priority.R` ("setters ok: 26 observers in 9 R files"), and
  `ci/local.sh` runs `ci/phone.mjs` after `boot.sh`. `ci/app.conf` sets
  `PHONE_SITES="SYCA HOPB"`, `PHONE_PICKER="map #nationalPicker"` and
  `PHONE_ENV="INV_LIVE=0"`. `ci/setter-priority.allow` is empty. The 15
  shared files equal the template byte for byte.
- Release identity:
  `sha256:25a5bc12d12e650361546216c93f5a52a116f4a9497de14963a24e63e0bf1a20`
  at `5c03a45`, now
  `sha256:e263469d6a5b7bebeb373304c0aca360f37180311150073418c54388fbbc4b57`,
  by `node ci/manifest.mjs fix` (its PRE_FIX); six manifest checksums. No
  bundle, release contract or package record changed.
- `BOOT_PORT=7841 bash ci/local.sh` passed: "phone ok: ?site=SYCA, then HOPB
  through the picker, at 390 px; the band named HOPB 530 ms after Explore; no
  update refused". With `NODE_PATH=/nonexistent` it passed and the phone
  session skipped with one line.
- Left as they are: the version mentions in `README.md`, `ci/test.sh`,
  `docs/EXPERT-REVIEW.md`, `global.R` and `scripts/test_annual_signals.R`.
- Not verified: WebKit and Firefox, a real phone, the deployed app.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-06: the overlay's 5 s lift is stored, and its note is reset at each start (America/Phoenix)

- Branch `fix/overlay-timer` from `origin/main` at `bb6ced2`, for a draft pull
  request to `main`. Nothing is merged. The open item from the focus entry
  below.
- Before: the 5 s lift inside the 90 s safety net was a bare
  `setTimeout(smtLoadDone, 5000)`, not stored in `smtSafetyTimer`, so neither
  `smtLoadDone()` nor the next `smtLoadStart()` could clear it: a load started
  inside those 5 s had its overlay closed by the earlier load's lift. And
  nothing put the note back, so after one 90 s note every later load in the
  session opened with "Still working. A large site can take a moment."
- Changes:
  - `www/app.js`: `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, as in Small
    Mammal (PR 115). `smtLoadStart()` keeps the note's own text ("Loading
    samples and taxa.", from `ui.R`) in `data-base` on its first run and puts
    it back at every start, before it sets the timer, as Plant Phenology does.
  - `scripts/check_loaded_app_contract.R`: two new checks (182, was 180).
    Every timer `smtLoadStart()` sets is stored in `smtSafetyTimer`, the one
    timed lift is `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, and both
    functions clear the timer first; and `smtLoadStart()` puts the note back
    before it sets the timer. The first fails on `bb6ced2` ("(1 of 2)"); the
    second fails on `bb6ced2` with only the lift stored (the new script run in
    a `git archive` of `bb6ced2`, then in a copy with that one line changed).
  - `scripts/check_tab_after_load.mjs`: the overlay's safety net on
    Playwright's clock (the way Small Mammal's check does it), at 1440 and
    390 px: up at 89 s with the page's note and at 91 s with the 90 s note,
    down by 96 s; then a second start 92 s into a first one, right after a
    `loadDone` and with none between, must open with the page's note and still
    be up 10 s later. 8 checks per width.
- Measured (`git archive` of `bb6ced2` and the branch, each run with
  `INV_LIVE=0`, no NEON token, requests to neonscience.org refused):

  | | `bb6ced2` | branch |
  | --- | --- | --- |
  | sites that keep the chosen tab (SYCA, HOPB, CRAM, ARIK, MAYF) | 5 of 5 | 5 of 5 |
  | safety-net checks passed (1440 and 390 px) | 8 of 16 | 16 of 16 |
  | a second start 92 s into a first (with or without a `loadDone` between) | up, note "Still working..." | up, note "Loading samples and taxa." |
  | the same start 10 s later | down (the first load's lift closed it) | up, the page's note |
  | cold `?site=SYCA`, console errors at 1440 and 390 px | 0 | 0 |

- Release identity:
  `sha256:2b4c91a2c5b400402f862cc6620fa6ca3ed1e6f2bc01d909188001c02ef588e7`
  at `bb6ced2`, now
  `sha256:25a5bc12d12e650361546216c93f5a52a116f4a9497de14963a24e63e0bf1a20`
  (`www/app.js`). No bundle, release contract or package record changed.
- `BOOT_PORT=7721 bash ci/local.sh` passed.
- Not verified: WebKit and Firefox (Chromium only), a real phone, the deployed
  app, and a real slow load (the check calls `smtLoadStart()` with no load
  behind it).
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-06: focus moves to the hero band after a load that opened a site (America/Phoenix)

- Branch `fix/focus-after-load` from `origin/main` at `6a99032`, for a draft
  pull request to `main`. Nothing is merged. The lead's decision on items 4
  and 5 (option c): Mosquito's focus after a load with Water Chemistry's
  guard, in this app, Plant Phenology and Small Mammal.
- Before: the app moved no focus after a load. After a cold `?site=` load or a
  picker switch, focus stayed on the page body, and a switch by key left the
  page 542 px (1440) or 663 px (390) down with the hero band out of view.
- Changes:
  - `server.R`: `ingest()`'s `loadDone`, sent from `session$onFlushed()`, now
    carries `list(ok = TRUE)`. The three refused loads still send `list()`.
  - `www/app.js`: `smtFocusHeroBand()` and `smtFocusHeroOnNextRender()` from
    Mosquito `aa0426a`, with the guard from Water Chemistry `0adbb69`
    (`wcFocusBand`). The `loadDone` handler lifts the overlay, then on ok
    focuses `#heroStats .hero-band` (`tabindex="-1"`) unless the person is on
    a visible control outside the splash and the map popup. It focuses with
    `preventScroll`; when the band's top is off screen the page goes to the
    top. A scroll still running at ready is stopped first (an instant
    `scrollTo` to the current position). If the band is not in place at ready,
    focus waits for the hero's next render (15 s limit).
  - `www/inverts.css`: the picker's ring (`#site-picker-start` in
    `poster.css`: 3 px #0e8f9c, offset 5 px) for keyboard focus; none for
    pointer focus.
- Why the scroll stop: `www/styles.css` sets `html { scroll-behavior: smooth;
  }`. On the first build, in 3 of 13 keyboard switches at 390 px the
  browser's own scroll toward the focused Explore button was still running
  when ready landed; in one, the band was at 32 px, took focus in place, and
  came to rest at -544 px (scrollY 663). A probe case that starts a smooth scroll from 0 to
  700 px right before ready left the focused band off screen without the stop
  (scrollY 690 at 1440, 700 at 390) and in view at scrollY 0 with it.
- Checks: `scripts/check_loaded_app_contract.R` (180 checks, was 176): one
  `loadDone` carries `ok = TRUE`, from `session$onFlushed()`, and every other
  sends `list()`; the handler focuses only on ok and nothing else calls
  `smtFocusHeroBand()`; the focus keeps the guard, stops a running scroll, sets
  `tabindex -1`, uses `preventScroll` and goes to the top only when the band is
  off screen; the ring. The existing `smtLoadDone()` check reads the new
  handler. On `main` the first new check fails ("server.R: one loadDone
  carries ok = TRUE, ..."), and each of 13 mutants fails the matching check
  (ok on a refused send or on none; no ok gate; no guard; no splash and popup
  in the guard; no `preventScroll`; always to the top; no `tabindex`; no
  scroll stop; the stop after the measure; no ring; an extra focus caller; an
  extra `smtLoadDone()` caller).
- Measured on macOS arm64, R 4.5.2, headless Chromium 151, `git archive` of
  `main` and of `78e4b91`, `INV_LIVE=0`, no NEON token, every non-local
  request refused. One session per width (cold `?site=SYCA`, then picker
  switches), and a second for the cold case with the help button focused
  before ready.

  | at 1440 and 390 px | `main` | branch |
  | --- | --- | --- |
  | cold `?site=SYCA` | page body | band focused, ring shown, in view, scrollY 0 |
  | switch by key (Enter on HOPB's Explore) | page body, page left 542 / 663 px down | band focused, ring shown, in view, scrollY 0 |
  | switch by mouse (SYCA's Explore) | page body | band focused, no ring (pointer), in view, scrollY 0 |
  | help button focused before ready, switch | help button, page ends 892 / 233 px down | help button, page ends 892 / 233 px down |
  | help button focused before ready, cold | help button | help button |
  | a smooth scroll from 0 to 700 px running at ready | page body, page at 690 / 700 px | band focused, in view, scrollY 0 |
  | refused (`siteExplore` ZZZZ, focus on body) | page body, `loadDone` `[]` | page body, `loadDone` `[]` |
  | console errors | 0 | 0 |

  Screenshots at 1440 and 390 px show the whole ring around the band; no
  ancestor clips it. `scripts/check_tab_after_load.mjs` on `78e4b91`: 5 of 5
  sites keep the chosen tab (exit 0).
- Release identity:
  `sha256:7c134c5977c83ae528d0e4446b559289575f3f89e161d6fb0666172ffe8b6ef8`
  at `6a99032`, now
  `sha256:2b4c91a2c5b400402f862cc6620fa6ca3ed1e6f2bc01d909188001c02ef588e7`
  (`server.R`, `www/app.js`, `www/inverts.css`). No bundle, release contract
  or package record changed.
- `BOOT_PORT=7494 bash ci/local.sh` passed.
- Not verified: WebKit and Firefox (Chromium only), a screen reader's reading
  of the focused band, a real phone, the deployed app, and the next-render
  fallback (in every measured load the band was in place at ready).
- Open, not changed here: the 90 s safety net's 5 s lift in `smtLoadStart()`
  is a bare `setTimeout(smtLoadDone, 5000)`, so a late lift can close a later
  load's overlay (Small Mammal stores it in `smtSafetyTimer`, PR 115), and the
  overlay's "Still working" note is not reset at a new start.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-05: a tab chosen at ready stays chosen, the picker draws, boutNumber lines reach the reviewer (America/Phoenix)

- Branch `fix/ready-after-flush` from `origin/main` at `835aa77`, for a draft
  pull request to `main`. Nothing is merged.
- The defect: `ingest()` sent `countUp` and `loadDone` at once, while
  `nav_select("tabs", landing)` waits for the end of the flush, so a tab chosen
  when the overlay lifted was switched back when the flush landed. The hero
  count-up also hid the overlay itself, partway through that flush. Both
  messages now go from `session$onFlushed(..., once = TRUE)` and
  `animateCount()` only counts (the Plant Diversity pull request 39 fix).
  Refused loads still send `loadDone` at once; they switch no tab. The 90 s
  safety timer in `smtLoadStart()` still hides the overlay 5 s later when the
  server never answers.
- After a `?site=` load, "change site" showed the picker with zoom buttons
  only (0 layers, 0 tiles): Leaflet holds back a render that arrives while the
  map is hidden until the widget's own `resize()` runs. `kickMaps` now calls it
  for `nationalPicker` once the map has a width.
- Checks: `scripts/check_loaded_app_contract.R` (176 checks) now fails when a
  block that calls `nav_select("tabs", ...)` sends `countUp` or `loadDone`
  outside `session$onFlushed()`, when anything but the `loadDone` handler calls
  `smtLoadDone()`, and when `kickMaps` stops resizing the picker; all four fail
  on `main`. `scripts/check_tab_after_load.mjs` is the browser check (exit 0
  kept, 1 switched back, 2 could not run): on `main` 5 of 5 sites switched back
  (exit 1), on this branch 5 of 5 kept (exit 0).
- Measured on macOS arm64, R 4.5.2, headless Chromium 151, `git archive` of
  `main` and of this branch on port 7433, NEON requests blocked (none made).
  Cold: SYCA, HOPB and CRAM, 3 runs each, a tab clicked the moment the ready
  message ran. In session: change site, then the next site's popup Explore, 3
  times.

  | | `main` | branch |
  | --- | --- | --- |
  | cold, tab kept at ready (1440 px) | 0 of 9 | 9 of 9 |
  | in session, tab kept at ready (1440 px) | 0 of 3 | 3 of 3 |
  | the same at 390 px, cold and in session | not run | 9 of 9, 3 of 3 |
  | ready before the hero named the site | 12 of 12 | 0 of 12 |
  | picker drawn after `?site=` load and change site | 0 of 3 | 3 of 3 (14 layers, 15 tiles) |

  On `main` the in-session runs had to start from the bare URL, because the
  picker was blank after the deep link. Count-ups reached their targets, the
  address kept `?site=`, the overlay was hidden and both `ddl-*` meta markers
  were set in every run; no console error at 1440 or 390 px. The post-deploy
  walk's SYCA hero check passes on the final tree with and without reduced
  motion, and its release meta equals the committed identity. The app never
  moved focus on load on `main` either; focus stays on the page body.
- boutNumber: the per-site "NEON boutNumber at <SITE>" lines were printed only
  in the validator log. The validator now also writes them
  (`scripts/bout_number_summary.sh`) to its job summary and to a job output,
  and the publisher adds them to the review issue, its comment and the pull
  request comment. No gate or publish condition changed; a failure to write the
  block only warns. `scripts/test_bout_number_summary.sh` checks the text on
  three fixtures and the builder's wording, and `ci/test.sh` runs it on the
  committed bundles' build log ("no bundle carries a number"). The new step
  text was run locally against fake `GITHUB_*` files: real build, two-site
  fixture, a missing summary script (warns, step passes) and a failing build
  (step fails, as before). The workflow itself was not dispatched.
- Release identity:
  `sha256:b0c30618480ef664bce6edd3e1b22c75010cb1cd32ce2554c1e7e6deb17d8374`
  at `835aa77`, now
  `sha256:7c134c5977c83ae528d0e4446b559289575f3f89e161d6fb0666172ffe8b6ef8`
  (`server.R` and `www/app.js`). No bundle, release contract or package record
  changed.
- `BOOT_PORT=7433 bash ci/local.sh` passed.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-05: shared layer 2026-12-3, optional bout number, steadied chart widths (America/Phoenix)

- Same branch `drivers/2026-12-2` and draft pull request #19 to `main`, on top
  of the 2026-12-2 entry below (head `7ee5a70`). Nothing is merged.
- The five layer files are re-copied byte for byte from the 2026-12-3 release:
  `R/climate.R` (md5 `bb8fc3a7`), `data/driver_priors.csv` (`1d82047d`),
  `data/climate_aquatic.rds` (`6b836831`), `data/aquatic_settings.csv`
  (`4b65e621`) and `scripts/test_climate.R` (`bd4ad47a`, 80 checks, 4
  skipped in an app copy). The version comments in `global.R` and
  `ci/test.sh` follow.
- `boutNumber` is no longer a required source column, and it never sets a
  season (lead decisions: no one has confirmed every release publishes it or
  seen how NEON fills it, so the feed must not change the day it arrives). A
  field table without it passes the source contract and the producer writes
  NA. Every bout season comes from the date rule. Where a bundle carries the
  column, `scripts/build_annual_signals.R` prints per site how many bouts it
  numbers differently from the date rule, and never fails on it. New fixtures
  run the source contract and the producer without the column;
  `scripts/test_annual_signals.R` counts 2 of 12 on a fixture with two such
  bouts, and builds the same feed from the committed bundles with no column,
  an all-NA column, and each year's bouts numbered 1, 2, 3 by date (39 of 902
  bouts at 25 sites differ from the date rule). The committed bundles carry no
  `boutNumber` (0 of 34).
- Five charts read `session$clientData` widths directly. They now use the
  steadied `chart_width()` from Small Mammal pull request 111 (24 px). Headless
  Chromium at 1440 px with a 15 px page scrollbar: six 17 px width changes
  redrew each chart 6 times before and 0 times after; first load and each
  tab's first show drew each chart once in both; 420 px still redraws once.
  `scripts/check_loaded_app_contract.R` (172 checks) fails on a raw width read.
- Card pins follow 2026-12-3: every no-driver card says what it waits for, the
  pixel caveat prints on both cards at the nine sites in
  `CLIMATE_AQUATIC_PIXEL_CAVEAT_SITES`, and REDB's EPT share states no driver.
  Cards: 58 no driver, 7 no clear link yet, 1 suggestive (WLOU collection
  density), 2 at 5 of 6 years (SYCA EPT share, TECR collection density).
- The card modal now prints p and r as the card does (three places under 0.1,
  a minus sign), and its driver table fits a 390 px and a 360 px screen.
- Em dashes removed from the titles of `docs/SCIENCE-CONTRACT.md`,
  `docs/EXPERT-REVIEW.md`, `docs/DRIVER-KNOWLEDGE-PACKAGE.md` and
  `docs/data-bundling-pattern.md` and from one table cell.
- Release identity: `sha256:073767e2e8bdbdee831a12e502a6482c0e1ea4fed57b74d1ee3e97180ca806f4`
  at `7ee5a70`, now
  `sha256:b0c30618480ef664bce6edd3e1b22c75010cb1cd32ce2554c1e7e6deb17d8374`. No
  bundle, release contract or package record changed; the feed is unchanged.
- `BOOT_PORT=7453 bash ci/local.sh` passed (macOS arm64, R 4.5.2). Browser walk
  at 1440 and 390 px for WLOU, SYCA, COMO, CRAM, REDB and CUPE: no console
  error.
- Left: the `check` run on the pull request, the owner's review and merge, and
  the `live` workflow after the merge.

## 2026-12-05: climate driver card, shared layer 2026-12-2 (America/Phoenix)

- Branch `drivers/2026-12-2` from `origin/main` at `9ba6bae`, for a draft pull
  request to `main`. Nothing is merged.
- Copied byte for byte from the frozen layer: `R/climate.R`,
  `data/driver_priors.csv`, `data/climate_aquatic.rds`,
  `data/aquatic_settings.csv`, and its test as `scripts/test_climate.R`. A new
  layer version is a re-copy of these five files, then
  `node ci/manifest.mjs fix`.
- New: `R/annual_signals.R`, `scripts/build_annual_signals.R`,
  `scripts/check_annual_signals.R`, `scripts/test_annual_signals.R` and the
  feed `data/annual_signals.rds` (`neon-annual-signals-v1`, 524 rows, 34
  sites), built from the committed bundles with no fetch.
- The source contract now requires `boutNumber` and the producer writes it;
  the committed bundles are unchanged, so bout seasons come from the
  collection dates until the next full fetch.
- The card sits at the top of Event strata (`ui.R`, `server.R`,
  `www/inverts.css`); `global.R` loads the layer and the feed and drops the
  feed with a warning if it fails its contract.
- Allowlists: `ci/app.conf`, `scripts/write_manifest.R`,
  `scripts/write_release_identity.R`, `scripts/regen_release_identity.R`,
  `scripts/check_cover.mjs`, `scripts/verify_refresh_candidate.R`, both
  `release_paths` lists in `refresh-data.yml`, and the `ci/test.sh` inventory
  (44 files). The refresh producer removes files only by name, so the static
  layer files survive a refresh; the validator rebuilds the feed and runs the
  climate and feed tests.
- `node ci/manifest.mjs fix` moved the release identity from
  `sha256:148d9e70c37146b4f4d3df4e583bbc90d8f2ac651016bde51d63cd898a03f071` to
  `sha256:073767e2e8bdbdee831a12e502a6482c0e1ea4fed57b74d1ee3e97180ca806f4`.
  No bundle, release contract or package record changed.
- `BOOT_PORT=7453 bash ci/local.sh` passed (macOS arm64, R 4.5.2). A browser
  walk at 1440 and 390 px for SYCA, COMO, CRAM, FLNT and POSE found no console
  error and no zero-width widget.
- Left: the `check` run on the pull request, the owner's review and merge, and
  the `live` workflow after the merge.

## 2026-12-04: `refresh-data.yml` no longer runs on pull requests [Claude] (America/Phoenix)

- Branch `ci/refresh-no-pr` from `origin/main` at `b3a06fd`. The shared
  `check.yml` and `ci/README.md` are synced from the suite template first (a
  push to `main` no longer cancels the previous push's check).
- `refresh-data.yml` runs on its schedule and by hand only. Removed: the
  `pull_request` trigger, the pull-request half of `SOURCE_SHA`, the fork test
  on the token probe, the `github.event_name != 'pull_request'` term on the
  publisher, and the step "Reject a stale committed identity on pull requests"
  (a byte comparison after a rebuild). The scheduled and dispatched paths are
  unchanged. The shared calendar-gate block is left byte-identical, so its
  `pull_request` branch stays and can no longer be reached.
- `check` already rejects a stale identity: `ci/test.sh` runs the identity
  writer in verify mode and then requires a local rewrite to change nothing.
  A bound doc edited without `node ci/manifest.mjs fix` fails both.
- `ci/test.sh` now also requires the committed `data/` and `data-sample/` files
  to equal the publication allowlist the validator packages (40 files).
- `scripts/check_cover.mjs` no longer looks for the removed step; it requires
  the two identity checks in `ci/test.sh` and no `pull_request` trigger in
  `refresh-data.yml`.
- No published file, data file, `manifest.json` or release identity changed.

## 2026-12-05: the release identity is rewritten locally [Claude] (America/Phoenix)

- Branch `ci/local-identity` from `origin/main` at `1488d0f`.
  `scripts/regen_release_identity.R` rewrites `release/production-identity.json`
  and `docs/release.json` from the checkout: it puts a manifest without the
  identity file over `manifest.json` for the writer's write mode, keeps the
  committed package records, and restores `manifest.json` byte for byte.
  `ci/app.conf` sets `PRE_FIX` to it, so `node ci/manifest.mjs fix` is the one
  command; it needs R with jsonlite and digest.
- On unchanged `main`, `fix` changed nothing. `ci/test.sh` now checks that a
  rewrite reproduces the committed identity.
- `docs/project-status.md` now names the `live` workflow. That edit rebinds the
  Pages payload, so the release identity moves from
  `sha256:816793ab823632fb4a263cfb504851ff433b1ceebeac80465b3db12244f57d49` to
  `sha256:dbbb490d452e18603d22f88c07a139698c544871a23bf7895952f4543c6ded71`.
  Published bytes that change: `release/production-identity.json` (and its
  checksum in `manifest.json`); Pages bytes: `docs/release.json` and
  `docs/project-status.md`. No data, package or code change.

## 2026-12-04: one `check` workflow and a `live` workflow [Claude] (America/Phoenix)

- Branch `ci/check-live` from `origin/main` at `6baa5e7`. Adds the suite's
  `check.yml` and `live.yml` and the shared `ci/` scripts; removes
  `post-deploy.yml`. `refresh-data.yml` is unchanged and still runs on pull
  requests for now. No published file, data file or `manifest.json` changed.
- `check` runs `ci/test.sh`: the message-handler and cover checks, the source,
  science, producer and release-verifier fixtures, the loaded-app contract,
  the 34-site release verifier and `verify_refresh_candidate.R`, the new
  `scripts/check_derived_drift.R` (the committed indexes and demo bundle equal
  a rebuild from the committed bundles, compared as content), the identity and
  smoke fixtures, and a recompute of the committed release identity.
- `live` runs `ci/live.sh`: `scripts/post_deploy_smoke.sh`, then the Playwright
  browser probe, as `post-deploy.yml` did. The R identity recompute moved to
  `check`, which runs on the same push.
- `scripts/check_cover.mjs` now reads `live.yml`, `ci/live.sh` and
  `ci/test.sh` where it read `post-deploy.yml`.

## 2026-12-04: 2026-12 polish pass [Claude] (America/Phoenix)

### Scope and authority

- Source branch `polish/2026-12-cleanup`, cut from `inverts/finish-audit-2026-10`
  at `79d15412bf28715447f921e0ad8afcc2d40da88d`, the head of the open PR #12.
  It is stacked on PR #12: merge PR #12 first. One draft PR from this branch;
  nothing merged, dispatched or deployed by this session.
- Found by walking every tab in headless Chromium at 1440x900 and 375x812 on
  SYCA (the default), BARC (a lake) and TECR (the sparsest stream), by the same
  walk against the live Connect app, by the repo gates and by the hub suite
  lint. The science contract, estimators, QC rules, data schema and all 34 site
  bundles are unchanged.

### Fixes, commit by commit

- `c4bc6fb`: a stray merge marker in `www/inverts.css` voided the rule after
  it; removed.
- `bbaf54c`: each DataTable sits in a plain full-width div (`dt_out()` in
  `global.R`). A bare `DTOutput` in a bslib card is a fill item held to 400 px:
  long tables hid their pager, and the selected QC status table spilled over
  the per-status CSV button, which a click could not reach. One-page tables
  drop the pager; long text gets a readable width; short labels stay on one
  line.
- `2df7bff`: the network chart colours each site by its one recorded water
  type. The site index lists every value seen ("(not recorded) | stream"), and
  plotly draws an unnamed colour level transparent, so SYCA and TOOK were
  invisible.
- `898a796`: BLWA is named Black Warrior River; ARIK's water type is stream, as
  in every NEON field record for it.
- `da6afa2`: the taxon charts label all 24 charted taxa (Plotly showed 12 of 24
  labels); below 500 px they chart 12 taxa with wrapped names; the "Showing n
  of N taxa" note is the chart title.
- `89aaa0d`: legends sit above the plot, clear of the x-axis title and the
  camera button.
- `9ca062b`: the splash column is centred (it sat 24 px from the left and
  176 px from the right); the phone help button is icon-only, so the top bar is
  one line (59 px tall, was 93).
- `5641201`: the count-eligible hero icon is a check box, not the digits "123";
  the timeline note says every opportunity has a usable date instead of "0 have
  no usable collection date"; a plainer strata intro.
- `1afd2f4`: QC and taxon search show a one-line hint instead of an empty
  placeholder table.
- `b4c1d76`: the strata selectors open on the method family sampled at the
  most events (SYCA riffle and Surber, 15 events, was pool and core, 3; BARC
  pelagic and petite Ponar).
- `4b96bb3`: the refresh publisher warns (`::warning::` and a run-summary line)
  when it force-updates `automation/invert-data-refresh` over an unmerged
  candidate whose release files differ from `main`, ported from Small Mammal; a
  no-change run says whether the branch is a byte-twin of `main`.
- `1187ee4`: date-time table cells stay on one line.
- `1f13774`: `.gitignore` covers `.DS_Store` and `rsconnect/`.
- `2ac6b14`: the README is rewritten around a six-step walkthrough; its eight
  screenshots live in root `assets/`, outside the Connect manifest and the
  Pages payload.
- `8d398dd` (docs) adds the polish section to `docs/project-status.md`, this
  entry and two app lessons, and takes the em dashes out of this file's
  headings.
- `c533d00`: wraps the new site-metadata comment and realigns the BLWA row; no
  value changes.
- `7eadba9`: the per-status CSV appears only once a flag is picked. `1afd2f4`
  had disabled it with shinyjs, but Shiny's download binding drops the
  "disabled" class, so the link still looked and acted live.
- `d4cb4dd`: the help button is legible in the dark theme; Bootstrap does not
  flip `btn-outline-dark`, so it drew near-black on the night background.
- `c6e15c7` (docs) records both in `docs/project-status.md`.

### Refresh loop and the review branch

- `automation/invert-data-refresh` at
  `cc322fdb156eed812a7fd9005a810528c2a04244` (bot, 2026-08-31) changed only the
  three identity files; `main` committed the same bytes a minute later in
  `21901f15e425abe843befe31a6044a113a5aa321`. Its data and identity files equal
  `main`'s. The three files that differ (`.env.example`, `.gitignore`,
  `refresh-data.yml`) are PR #10 and PR #11 work the branch predates, so a merge
  would revert them.
- Scheduled run `42376533491` (2026-11-07, week 1) produced and validated a
  candidate from `main`, and the publisher logged "No validated candidate
  change": a correct no-op that left the August branch in place. The other
  October and November runs stopped at the calendar gate, as designed.
- NEON product metadata on 2026-12-04: RELEASE-2026 is the newest release, with
  months through 2024-11 at 34 sites; the newest change-log entry is dated
  2026-03-20, before the 2026-08-04 fetch. The data on `main` is current for its
  release pin.
- Verdict: close. Delete the branch (owner action, listed in
  `docs/project-status.md`); no rebuild is needed, and the publisher recreates
  the branch on the next real change.

### Evidence on the final source tree

- Gates (R 4.5.2, macOS arm64, 2026-12-04): source contract 143, science
  contract 109, producer 43, release verifier 64 and loaded-app contract 133
  checks; the app-source parse; `test_release_identity.R`;
  `test_post_deploy_smoke.sh`; `node --check` on the JS; the custom-message
  handler check; `npm run check:cover`; actionlint; gitleaks on the tree and the
  branch commits; `git diff --check`; hub suite lint 0 red, 0 yellow. All
  passed.
- Browser walk: no console errors, page errors or failed requests; no table
  clipped in any tab at 1440 px, at 375 px or on TECR; every network trace
  coloured; 24 taxon labels on desktop and 12 on a phone; splash centred; phone
  top bar 59 px; all nine downloads produced non-empty files, the PDF included.
  The same walk in WebKit, and a dark-theme pass over five tabs at both widths,
  found no errors.
- The repo's post-deploy browser probe, pointed at the local app with its Pages
  half skipped (Pages serves `docs/` only after a merge), passed its Connect
  checks at 1280, 390, 320 and 375 px, including no card overflow on any phone
  tab.

### Release identity

- Runtime files (`global.R`, `ui.R`, `server.R`, `R/site_metadata.R`,
  `www/inverts.css`, `www/poster.css`) and one identity-bound doc
  (`docs/project-status.md`) changed, so the three generated files change. No
  dispatch was run: they come from the pull-request validator's stale-identity
  diff, applied byte for byte, then checked with the writer's verify mode and
  `verify_refresh_candidate.R`.
- Draft PR #13 (`polish/2026-12-cleanup` into `main`). PR run `47453706462`
  (head `8d398dd`) and run `47454993692` (head `c533d00`) were cancelled once a
  newer head superseded them. Run `47455727921` (head `c6e15c7`) passed
  `gate`, `produce_candidate` and the validator up to the stale-identity step,
  which printed the three files' diff; the build commit applies it. The
  resulting blobs match the diff's index lines (`manifest.json` `0d2b011`,
  both identity files `c094e5e`).
- Release identity
  `sha256:816793ab823632fb4a263cfb504851ff433b1ceebeac80465b3db12244f57d49`
  (runtime payload `5f4e5eb2d65b3a2dffba2c53170f1483e26b42bdf522a76c884286e0796c21a2`,
  Pages payload `4219c3f58998d013096433263f083c441c2aac1d0d12a686802f7413c3dc2947`);
  57 manifest files; terra 1.8-50; neonUtilities absent. The data hashes are
  unchanged. Besides the checksums, the validator's manifest carries one
  package-metadata change: the `Built` stamp of `glue` (same version) moved
  from 2026-08-12 to 2026-12-01, so the pinned snapshot's binary was rebuilt
  upstream.
- Local check of the applied files: identity verify mode passed (34 bundles,
  56 runtime files, 14 Pages files) and `verify_refresh_candidate.R` against
  the committed site index passed (7,198 field opportunities, headline oracles
  included).

### Next actions

- The PR run on the build commit must pass in full: `validate_candidate`
  through "Verify the exact release candidate". `publish_candidate` is skipped
  on pull requests.
- Merge PR #12 first (a merge commit keeps this branch's base), then this PR.
- After the merge, **Verify My Little Inverts production** must prove Pages and
  Connect expose
  `sha256:816793ab823632fb4a263cfb504851ff433b1ceebeac80465b3db12244f57d49`.
  The CARTO tile check warns until `CARTO_BASEMAP_KEY` is set on the Connect
  content. Record the merge, Pages and post-deploy run IDs here.
- Owner actions: delete `automation/invert-data-refresh`; set
  `CARTO_BASEMAP_KEY`; add a ruleset on `main`.

## 2026-10-26: 2026-10 suite-audit finish (America/Phoenix)

### Scope and authority

- Source branch `inverts/finish-audit-2026-10`, cut from `origin/main` at
  `42f1616b604079d98dbeddfbe8521fdcd6d7cf2b` (the PR #11 merge). One review PR
  from this branch; nothing merged or deployed by this session.
- Fixes the NEON suite audit of 2026-10-18 for this app: its finish-ledger row,
  the cross-cutting list and the appendix findings. Dispositions are in
  `docs/project-status.md`; the public-claim changes are in
  `docs/EXPERT-REVIEW.md`.
- The science contract, estimators and all 34 site bundles are unchanged. The
  validator rebuilt the 40 data files byte for byte.

### Validated identity from the pinned validator

- Dispatch run `40345082201` (`workflow_dispatch`, `skip_download=true`) on
  source head `c9ae54aada7bc480fb7c929d7212636ff5d767d1`: `gate`,
  `produce_candidate` and `validate_candidate` succeeded; `publish_candidate`
  was skipped, as it now is for every dispatch off `main`.
- From artifact `invert-refresh-c9ae54aada7bc480fb7c929d7212636ff5d767d1`, the
  `manifest.json`, `release/production-identity.json` and `docs/release.json`
  were committed byte for byte. The artifact's `data/` and `data-sample/` bytes
  equal the committed ones (40 files).
- Release identity
  `sha256:a115575b9314eacdd979aa87d2f6d62577799fa76deff6383539d27d20e2dd8a`
  (runtime payload `9f182cf6ffd0c7c900617161499f924e2e3d4b0ceaca512674387940426f0c3a`,
  Pages payload `c4df18bbad7fe1b48e43d3cc7f985003dbd12ec4448fa4515b8f25109145d2bb`);
  57 manifest files; terra 1.8-50; neonUtilities absent.
- Local evidence on the same tree: identity verify mode and
  `verify_refresh_candidate.R` passed (headline oracles included); the offline
  family (143 source, 109 science, 43 producer, 64 release-verifier, 133
  loaded-app checks), `npm run check:cover`, `test_release_identity.R`,
  `test_post_deploy_smoke.sh`, actionlint and the hub lint (0 red, 0 yellow)
  passed; an integrated Playwright round trip on the local app passed.

### Next actions

- The review PR's literal-head validator must pass; its stale-identity step
  recomputes the three generated files and rejects any byte difference.
- After the expected-head merge, **Verify My Little Inverts production** must
  prove Pages and Connect expose
  `sha256:a115575b9314eacdd979aa87d2f6d62577799fa76deff6383539d27d20e2dd8a`,
  plus the new title, language and browser checks. The CARTO tile check warns
  until `CARTO_BASEMAP_KEY` is set on the Connect content. Record the merge,
  Pages and post-deploy run IDs here.

## 2026-08-05: Cover badge removal source handoff (America/Phoenix)

### Scope and authority

- Clean source baseline: `origin/main` at
  `53991b6f460a97a4abfcee9f62e94cd77c167f89`; local source branch:
  `codex/inverts-remove-visible-art-badge`.
- Removed only the visible editorial-illustration caption from the Pages Living
  Poster and its in-app counterpart. The reviewed descriptive alt text,
  byte-identified local artwork, `docs/IMAGE-PROVENANCE.md`, opportunity/zero
  disclosure, density/EPT limits, and all scientific/data bytes remain unchanged.
- Removed the now-dead caption CSS. Static and post-deploy browser contracts now
  require the Pages/app badges to remain absent while retaining local-art,
  responsive, accessibility, provenance, exact-identity, and scientific-limit
  checks.

### Local evidence and release boundary

- Passed: `npm ci --ignore-scripts --no-audit --no-fund`,
  `npm run check:cover`, `node --check scripts/post_deploy_browser.mjs`,
  `Rscript --vanilla scripts/test_release_identity.R`, and `git diff --check`.
- Diagnostic R 4.5.3 checks also passed 143 source-contract fixtures, 109 science
  fixtures, 43 producer/verifier fixtures, and 58 adversarial release-verifier
  fixtures. The system library lacked `data.table`; the complete diagnostic suite
  was therefore rerun successfully with the existing `msc-r` environment. These
  diagnostics do not replace the pinned release validator.
- The authoritative `manifest.json`, `release/production-identity.json`, and
  `docs/release.json` were deliberately not rewritten on the macOS R 4.5.3 host.
  Repository policy requires their prestamp/write/final/verify sequence in the
  pinned R 4.5.2 / Ubuntu 22.04 validator, so this source handoff is not yet a
  deploy candidate and production remains unchanged.
- Next action: push the exact source commit, manually run **Propose immutable NEON
  invert refresh** on that ref with `skip_download=true`, review the generated
  `automation/invert-data-refresh` candidate, and merge only its green exact
  head. The merge makes Connect republish watched `main`; the
  `Verify My Little Inverts production` workflow must then prove Pages marker
  `inverts-living-poster-v2`, Connect marker
  `my-little-inverts-release-2026-v1`, the exact production identity, byte-exact
  Pages assets, and the live Playwright/Shiny round trip. No push, merge,
  deployment, or live-production claim was made in this local pass.

## 2026-08-04: Pass-9 governance/tooling release complete

### Scope and authority

- Runtime, source, data-family, and scientific authority remains full-fetch run
  `30885526988` and merge
  `ff23e994e289982c747b91e48c5ff0907c1672d2`, recorded in the next section.
- Governance source `1b059cb04e32c02c171d21a9d47b22cf6c060db2` added the
  app-local governance/knowledge package, cycle-free production identity with
  Pages-payload domain v2, exact responsive/accessibility/live-host verification,
  and the advisory-fixed Playwright `1.55.1` pin.
- Committed-family run `30893786089` used `skip_download=true`: it fetched no raw
  NEON data and made no scientific, source-receipt, release-contract, bundle,
  derived-index, demo, social-art, or runtime-payload change.
- Candidate `ecbb23cd313632727e78896ab4473b600b456b34` is the sole direct
  child of `1b059cb04e32c02c171d21a9d47b22cf6c060db2`. Their delta is exactly
  `docs/release.json`, `manifest.json`, and
  `release/production-identity.json`.

### Validated committed-family candidate

Run `30893786089` completed successfully: gate `91941763502`, producer
`91941814550`, validator `91942362091`, and restricted publisher
`91943273883` are green. Producer artifact `8886200239` has API digest
`sha256:30255536dd45832f234f23ac2e5f1bfd7e7acfe70613464aa63f28459796c78a`
and contains a 36-member tarball with SHA-256
`0ebb6207937b28a23673ce6725c119d9c9494e74cf5383f80d21d2840d6de04a`.
Validated artifact `8886314579` has API digest
`sha256:096d701536137a124e0b856e86c551ce63f4cc4babae787e6cb17dad213b9993`
and contains the exact 43-member candidate allowlist in a tarball with SHA-256
`04b34811b3bf12265b99de9276a06c3657ee19976c9fb1cc8cca2566e3e02c93`.
Every scoped candidate file matched that artifact byte for byte.

The identity/docs-receipt SHA-256 is
`9db621075e0a0a1dc898fac266a3e70e2eaaf6c965c3b8b007712e277e28eeb3`,
the manifest SHA-256 is
`7dceb40616052bb22e05a1ba68b56c47896ede68d08394b67c502bc81cd1ec8d`,
and the governance release ID is
`sha256:e1d3f1be5620706c71a53783e87b4570c6985fe8d9ed5554ece0b51954aa7aa8`.
The Pages payload SHA-256 is
`43b16e7b44d160055c8fa59039d2c922e802342042b1db1238e65c0249a44fff`.
The following runtime/data authorities are unchanged:

| Authority | SHA-256 |
| --- | --- |
| Runtime payload | `87900f675a1ef34d4f5c47c6788fbaac08a8549d82c4ef900a1b28726e925278` |
| Bundle family | `cbc3fa29a0a1b5ca2577310eab71170a9aa0bc587880282412322605587496c9` |
| Release contract | `15f5686f7f048ad72f1552ada78b2328eeb5718fd27bb2ebd44ddf24312e44bf` |
| Source receipt | `0426ccdc31b4db9e00e768e90ad28918df533fc271078ead42c31293ff138a28` |

### Human review and production closure

Human-authored, non-draft [PR #7](https://github.com/tgilbert14/NEON-My-Little-Inverts/pull/7)
kept exact head `ecbb23cd313632727e78896ab4473b600b456b34`. Exact-head
workflow `30894827652` passed: gate `91945140085`, producer `91945164618`,
and validator `91945946170` succeeded; publisher `91950596073` was skipped
with zero steps by design. Expected-head merge produced
`6972817382491cc9312ae4588b75bc67ed422987`.

Pages run `30896544721` succeeded on that merge (build `91950697821`, deploy
`91950754979`, report `91950755051`). Connect publication #18
(`019fcc1b-5672-3278-21c6-9ead85568da2`) successfully published the exact merge
in five seconds with R 4.5.2 and all 91 required R packages; its startup log has
no Startup Error. Production run `30896548595`, smoke job `91950703053`, passed
exact main identity, byte-exact Pages index/art/social assets, desktop/390/320
geometry, visible keyboard focus, no poster animation, the exact 34-site roster,
the exact SYCA `193 / 121 / 121 / 245 / 17` statistics, Help's server round
trip, and zero browser, request, same-origin HTTP, stylesheet, or image failures.
Independent signed-in QA confirmed publication #18's exact merge, release ID,
SYCA workflow, and Help round trip with no startup or browser error.

### Superseded governance attempts

These are withheld/cancelled safeguard evidence, not production authority:

- Run `30891267045` at `ae2fd0202bc9c508d145ed20f913ca868d6969d3`
  completed and produced candidate
  `c81f7f506c71d6857c141de234bd4a80e6db6cb9`, but review found
  governance/identity-lane and browser-gate defects. It received no PR, merge,
  or production authority; the review branch was later replaced by `ecbb23c…`.
- Run `30893151571` at `88ab1e301d316fc1c75357119966fd57d273a1a1`
  was deliberately cancelled during producer after the remaining browser
  dependency issue was found. It produced no artifact or candidate.
- Run `30893443751` at `8f538de74ea060e273499c3bb7c922b299bdfd85`
  was deliberately cancelled after producer artifact `8886057041` when
  post-candidate exact-head workflow status remained in identity-bound
  documentation. It produced no validated artifact, candidate, review branch,
  or production byte.

## 2026-08-04: Pass-9 authoritative runtime release complete

### Current position

- Reviewed science head:
  `6043c400afb21425d7c319e8225b9693fae416da` (`fix: validate canonical
  invert metadata`).
- Publication head:
  `a685e01c61938fcbd49325d7cf365aa272fae58a` (`fix: validate pinned Inverts
  icons early`).
- Authoritative publication attempt: `30885526988`.
- Corrected workflow status at this handoff: **complete success**. Gate job
  `91915773284`, producer job `91915789152`, validator job `91920084679`, and
  restricted publisher job `91924715580` are green.
- Direct-child candidate `b7dffb6c…` passed exact-head PR workflow
  `30888675725` and merged with expected-head protection as `ff23e994…`.
- Pages deployment `30890184235`, Connect publication #17, and production
  verification `30890185880` are green on that exact merge and release identity.
- Governance and browser-gate hardening is now separately published and recorded
  above. It strengthens verification without replacing this runtime/science
  authority.

### Current source-authoritative receipt and producer evidence

Run `30885526988` at publication head
`a685e01c61938fcbd49325d7cf365aa272fae58a` fetched at
`2026-08-04T07:08:55Z` and passed its source and producer gates. Independent
local handoff verification also passed. It produced source artifact
`8883372756`, reported with the name prefix `invert-source-a685…`:

| Evidence | Exact value |
| --- | --- |
| Source artifact API zip | 15,554,711 bytes |
| Source artifact API digest | `sha256:80d94fff2e7835d6e407e06bc9ca8b4995500ff4346ef979128fa8fe61196468` |
| Raw RDS | 15,755,405 bytes |
| Raw RDS SHA-256 | `13345d39682bcc27ec45fca490cd63888b18c98735e6575737a79c6c109b67d0` |
| Fetch evidence SHA-256 | `c2e792d513c875c8f38d78fa76f84c0478c0954eeac48b75405979248f10d415` |
| Source receipt SHA-256 | `0426ccdc31b4db9e00e768e90ad28918df533fc271078ead42c31293ff138a28` |
| Citation SHA-256 | `4cc2f4603c86cec78b43e5024cf729c1de87d74c31786098faae6031f4c075ab` |
| Maximum source publication date | `2025-12-09` |

Producer artifact `8883439067` is a 10,457,625-byte API zip with digest
`sha256:90b92ac47492552cf6cb63fa93c194139ca5db4600cb152e3f373f410d40b567`.
Its inner release tarball SHA-256 is
`64883e4d6e13129c7f4d4ac445405c58c12dff6d9afeb4f539822646090122bd`,
and its release-contract SHA-256 is
`15f5686f7f048ad72f1552ada78b2328eeb5718fd27bb2ebd44ddf24312e44bf`.
The producer allowlist is exactly the release contract, receipt, and 34 site
files; its embedded receipt is byte-identical to the authoritative source
receipt.

The receipt-bound source inventories 7,201 field rows, 6,446 per-sample rows,
and 320,240 taxonomy rows. Three `.DNA` field rows remain quarantined, leaving
7,198 collection opportunities at the canonical 34 sites. Producer reconciliation
matches the independently replayed diagnostic source: 830 events, 1,679 exact
event strata, 6,477 primary-stratum opportunities, 6,213 count eligible, 6,213
density eligible, 719 unstratifiable, 181,922 collapsed taxonomy records, and
85,874 search rows. The source stamp is `2025-12-09`, and the release family
contains 55 checksums.

### Validated candidate and completed runtime release

Validated artifact `8883990535` is an 11,001,544-byte API zip with digest
`sha256:ec37be5bd0f3fe56cb9dde50e56f80193af024b7aa5a233bc5749db29f55b22d`.
Its inner 10,998,101-byte release tarball has SHA-256
`6aa5903dbb292f93c6c4c142a5cf7378322c8ca3c1845b4b47ad100012bf0c10`.
The exact 43-member allowlist is 34 site files plus the release contract,
receipt, site index, cross-site file, search index, demo file, manifest,
production identity, and docs release.

Candidate `b7dffb6c1e149c52d094c4347483435df07856f6` has sole parent
`a685e01c61938fcbd49325d7cf365aa272fae58a`. All 43 candidate-branch files
match the validated artifact byte for byte. The identity/docs-receipt SHA-256 is
`f0be51e0da7cc41176abdda57c52e202019579c1df3890e6ab7df18f8a1a1f46`,
the manifest SHA-256 is
`26b94b5e8ddc5e22618ad47faf1b388802dfa76354fd38f0a33a5c4c1a0eb8d2`,
and the release ID is
`sha256:fcee160ddb5e6ecedbca84811dea57993263507bbb8c38570b5243d5d7644ee5`.
Package proof is dated and contains no `cran.rstudio.com` reference.

Human-authored, non-draft [PR #6](https://github.com/tgilbert14/NEON-My-Little-Inverts/pull/6)
has exact head `b7dffb6c1e149c52d094c4347483435df07856f6`. PR workflow
`30888675725` completed successfully: gate `91925475929`, producer
`91925500126`, and validator `91926069602` are green; restricted publisher job
`91930036661` is skipped with zero steps by design. The exact candidate merged
as `ff23e994e289982c747b91e48c5ff0907c1672d2` on 2026-08-04.

Pages run `30890184235` succeeded on that merge. Connect publication #17
(`019fcbca-a610-e368-7562-54b93e2056d0`) successfully published the same commit
with R 4.5.2, `bslib` 0.11.0, `bsicons` 0.1.2, and `plotly` 4.12.0. Production
verification run `30890185880`, smoke job `91930207585`, passed exact Pages and
Connect HTTP identity plus a live bidirectional Shiny session. Independent
signed-in QA also confirmed the local Living Poster, Leaflet map, all-34-site
picker, SYCA's five hero statistics (including 193 field opportunities), the
server-backed Help modal, no horizontal overflow at desktop width, and no
browser errors.

### Safe failures and the exact repairs

1. Full run `30876585674` on `cd2f6c0` completed the source download but stopped
   before an authoritative receipt or candidate. `variables_20120` was a real
   `data.table/data.frame`; its process-local `.internal.selfref` external pointer
   changed persisted-byte round-trip evidence.
2. `60bb041ae4d1d78cba023efce86c25ead1a1b7f7` canonicalized only that volatile
   attribute, preserving class, columns, and every other attribute.
3. Full run `30878052158` then stopped before a receipt or candidate because
   base-data-frame column-selection syntax dispatched through `[.data.table` in
   the clean source validator.
4. `6043c400afb21425d7c319e8225b9693fae416da` added read-only metadata projection
   through `[[`, with real `data.table` adversarial tests and serialized-source
   equality before/after validation.
5. Full run `30880052469` passed source and producer gates but stopped in the
   clean validator before identity stamping or candidate publication. The pinned
   `setup-r` action had configured a moving `https://cran.rstudio.com` fallback,
   so `bslib` 0.12.0 displaced snapshot-retained 0.11.0 and the manifest
   provenance gate correctly failed.
6. `c1bd68184f06c4a011806193ce511f367d92d1ea` pins both configured
   repositories to the dated RELEASE-2026 snapshot, installs the retained
   `bslib` source URL explicitly, and independently verifies its URL provenance.
7. Full run `30882432569` passed all source, science, producer, release,
   loaded-app, and candidate checks: 143 source, 109 science, 43 producer, 58
   release-verifier, and 104 loaded-app checks. Its 34-site candidate inventory
   reconciled 7,198 opportunities, 6,213 count eligible, 6,213 density eligible,
   719 unstratifiable, 85,874 search rows, source stamp `2025-12-09`, and 55
   checksums. Package-pin proof was clean, with zero `cran.rstudio.com`
   references. The final full-UI source gate then failed because `bsicons` 0.1.2
   rejected the nonexistent icon name `scatter-chart`. Validated packaging,
   upload, and restricted publisher steps were skipped; no candidate branch or
   PR was created.
8. `a685e01c61938fcbd49325d7cf365aa272fae58a` replaces `scatter-chart` with
   valid `graph-up`, adds exact-package icon inventory/render regression, pins
   the exact `bsicons` source in early producer dependencies, and adds an early
   validator gate. Run `30885526988` completed successfully through its
   restricted publisher and produced direct-child candidate `b7dffb6c…`.

Run `30882432569`'s evidence is retained only as safe failed history. It fetched
at `2026-08-04T06:13:33Z`; its source artifact `8882105960` had API digest
`sha256:485c05f2612bf810109c74004a29057ba38a7ae159ec749cd7403b8f8fc5bbe7`;
the raw RDS SHA-256 was
`f471421791853c8a7047a4276c7b9ab5cf6b800b342af11ae8f7a22ac4f8f47e`,
the fetch-evidence SHA-256 was
`a8f98aa0d116d086da0ff05166152c93fb12f75c5ff41e55e90d8e9f47240c12`,
and the source-receipt SHA-256 was
`26fcb9193813440bbd69a349fde70b875347f1219a4474026c144618872a2ed1`.
Its producer artifact `8882157880` had API digest
`sha256:a380395b4b12b846229d69189f23dd6fc73e11b960bafeb068cbefe4e2691761`,
inner release-tarball SHA-256
`7b2fe393709f673f17291245e597dee5faafd510f0f01073b009ad9f37eb201d`,
and release-contract SHA-256
`5f8ab8088957bf4c8dcf17b02292022ec3985cfabb5ab97a6e04963888002d1b`.
None of those hashes belongs to current run `30885526988`.

Run `30880052469` remains safe failed history, not current release authority. Its
source artifact `8881240077` contained a 15,755,274-byte raw RDS with SHA-256
`b8ab62bad995101f3da4bc04c133cf4705b8e0d942a925774a4424a56f3faed2`;
its source receipt SHA-256 was
`5369b6bc2940e3e02658afa01d44c89ff47d030af519d27c2c7a296135e881dd`.
Its producer artifact was `8881289043`, with API digest
`sha256:c4edadeff5b8fedfddd14dc4490e5041145b7c13b7bc56e2287157a56130ee73`.
Those receipts bind only that failed run's exact source/producer evidence and
grant no candidate or production authority.

Run `30878052158` preserved nonauthoritative raw source artifact `8880476751`.
Its raw RDS is 15,755,404 bytes with SHA-256
`6e36b6653f0a05f5ab86dbe5b009b61215d3a83e67f0cbed1493472539d86f9e`.
It is safe-failure evidence only: its fetch-evidence record said
`publication_authorized=false`, and the run published no authoritative receipt,
candidate, review branch, or production byte.

### Exact local replay evidence

Before spending a third full network fetch, `6043c40` was replayed in a disposable
checkout against the preserved `6e36b6…` raw RDS:

- source fixtures: 143 checks;
- science fixtures: 109 checks;
- producer fixtures: 43 checks;
- release-verifier fixtures: 58 checks;
- loaded-app fixtures: 104 checks;
- the real source object passed with `data.table` loaded and serialized
  identically before/after validation;
- the raw-to-34-site producer and independent verifier completed; and
- a second clean build matched all 40 release-family files byte for byte while
  streaming verification retained at most one fully loaded site bundle.

That replay proved the code path and justified run `30880052469`; it did not
convert the earlier evidence artifact into publication authority. Run
`30882432569` created and passed the source and producer gates for its own
receipt and producer artifact, then failed safely at the final full-UI source
gate before validated packaging or publication. Its evidence remains bound to
that failed attempt. Run `30885526988` completed its own source, producer,
independent validator, and restricted publisher gates and produced the validated
direct-child candidate reviewed in PR #6. Exact-head checks, expected-head
merge, Pages, Connect, and live production authority are now complete.

### Release identifiers to fill only from exact evidence

| Gate | Identifier |
| --- | --- |
| Direct-child reviewed candidate | `b7dffb6c1e149c52d094c4347483435df07856f6` |
| Reviewer-authenticated exact-head PR | [#6](https://github.com/tgilbert14/NEON-My-Little-Inverts/pull/6), head `b7dffb6c1e149c52d094c4347483435df07856f6` |
| Expected-head merge to `main` | `ff23e994e289982c747b91e48c5ff0907c1672d2` |
| Exact-merge Pages run / identity | `30890184235` / `sha256:fcee160ddb5e6ecedbca84811dea57993263507bbb8c38570b5243d5d7644ee5` |
| Connect publication / live round trip | #17 (`019fcbca-a610-e368-7562-54b93e2056d0`) / production run `30890185880`, job `91930207585` |

Governance/tooling publication is complete. It changed no source, science,
bundle, derived-index, or runtime-payload byte. Next action is the suite Driver
closeout and cross-product synthesis; do not reopen this handoff merely to record
its own documentation-only merge.

## 2026-08-03: Previous production baseline

This was the live baseline before Pass 9 completed; preserve it for rollback
and comparison.

- Provenance repair head `3d116fa849cf7c23fc0a1e7334a28bebcf9f4a45`
  produced direct-child candidate
  `d9a3d1c60252b286b5cf708949cb14589aa6de59` in run `30825083094`.
- PR #4 literal-head run `30826225675` passed and PR #4 merged with expected-head
  protection as `fd509ae6821aae556a51ac05820e7f4f5dafbad5`.
- Pages deployment `30827939797` passed on that merge. The live Pages response
  was byte-identical to merged `docs/index.html`, SHA-256
  `11b4deac721d62a638f382475a0c7e2b7acac3b5e5bd40eca218756612147f45`.
- Connect returned a real 34-site Shiny app, but the old release had no exact
  runtime identity receipt. Availability therefore did not bind the worker to
  `fd509ae`; Pass 9's content-aware post-deploy gate replaces that gap.

The previous bundle family was taxonomy-first (830 bouts, 6,430 samples, 9,392
search rows, source stamp `2026-06-22`). Do not use those figures as Pass-9 data
takeaways.

## 2026-08-03: Refresh-platform repair history

The repair series is useful platform evidence:

- The scheduled workflow was changed from direct-main/heavy-fetch behavior to a
  manual-only full fetch and scheduled committed-family rebuild. Publication now
  follows producer → independent validator → restricted review branch.
- PR #3 merged the first publisher repair as
  `d1af49817e52381b2a519f3c3d68e7c32b175003`; run `30819110562` published
  diagnostic candidate `39e169fe046bb01d9a16fec83b0b8330fdcd94ec`, which was
  correctly held for manifest provenance concerns and never merged.
- Run `30822032342` then failed safely when `rsconnect::writeManifest()` exposed a
  moving ordinary-CRAN alias. The writer now accepts that alias only under the
  exact dated RSPM controls and canonicalizes the final deployment lane.
- An adversarial audit closed a verifier gap for ordinary URL/GitHub remotes;
  only empty/base or standard dated-RSPM records are allowed outside the exact
  Plotly/geospatial URL allowlist. Run `30824016239` predated that hardening and
  remained superseded even if otherwise green.
- The validated publication baseline ultimately reached PR #4 and `fd509ae` as
  recorded above.

These failures changed no production bytes until an exact reviewed candidate
merged. Retain that distinction in future incident reports.
