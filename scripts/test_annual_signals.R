#!/usr/bin/env Rscript
# Tests for the yearly numbers behind the climate driver card: the bout-season
# rule, the stratum and thin rules, the committed feed (data/annual_signals.rds)
# and the card lines the app shows from it. Offline: fixtures, the committed
# bundles and the committed weather file.
#   Rscript --vanilla scripts/test_annual_signals.R

source("R/sampling_notes.R")
source("R/annual_signals.R")
source("R/climate.R")

checks <- 0L
check <- function(ok, label) {
  checks <<- checks + 1L
  if (!isTRUE(ok)) stop(sprintf("Check failed: %s", label), call. = FALSE)
}
d <- function(x) as.Date(x)

# ---- the bout-season rule from dates ----------------------------------------------
# Three full years with bouts on day 100, 200 and 300: K = 3, centres 100, 200, 300.
full <- d(c("2019-04-10", "2019-07-19", "2019-10-27", "2020-04-09", "2020-07-18",
            "2020-10-26", "2021-04-10", "2021-07-19", "2021-10-27"))
check(identical(inv_date_bout_seasons(full), rep(1:3, 3)), "a year with K bouts numbers them 1 to K by date")
check(identical(inv_date_bout_seasons(rev(full)), rev(rep(1:3, 3))), "seasons come back in the order the dates were given")
fewer <- c(full, d(c("2022-04-12", "2022-10-30", "2023-07-20", "2026-05-30")))
check(identical(inv_date_bout_seasons(fewer)[10:13], c(1L, 3L, 2L, 1L)),
      "a year with fewer bouts keeps their order and takes the nearest seasons (spring and autumn are 1 and 3; a tie goes to the earlier season)")
more <- c(full, d(c("2024-04-05", "2024-04-25", "2024-07-15", "2024-10-20",
                    "2025-04-10", "2025-05-30", "2025-07-19", "2025-10-27")))
check(identical(inv_date_bout_seasons(more)[10:17], c(1L, 1L, 2L, 3L, 1L, 1L, 2L, 3L)),
      "a year with more bouts gives each its nearest season, a tie to the earlier one")
ties <- d(c("2019-04-10", "2019-10-27", "2020-04-09", "2020-10-26", "2021-04-10",
            "2021-07-19", "2021-10-27", "2022-04-10", "2022-07-19", "2022-10-27"))
check(identical(inv_date_bout_seasons(ties), c(1L, 3L, 1L, 3L, 1L, 2L, 3L, 1L, 2L, 3L)),
      "when two bout counts are equally common, K is the larger")
drift <- c(full, d(c("2023-06-09", "2023-08-18", "2023-11-16")))
check(identical(inv_date_bout_seasons(drift)[10:12], 1:3), "a full year that ran late is still numbered 1 to K")
check(identical(inv_date_bout_seasons(as.Date(character())), integer()), "no dates give no seasons")
check(inherits(tryCatch(inv_date_bout_seasons(d(c("2020-04-10", NA))), error = identity), "error"),
      "a bout without a date stops the build")

# ---- NEON's boutNumber, when the bundle carries it ----------------------------------
fx_opp <- function(dates, bout = NULL, practical = TRUE) {
  o <- data.frame(eventID = paste0("FX.", format(d(dates), "%Y%m%d")),
                  collectDate = as.POSIXct(paste(dates, "17:00:00"), tz = "UTC"),
                  siteID = "FX", sampleID = paste0("FX.", seq_along(dates)),
                  sampling_practical = practical, stringsAsFactors = FALSE)
  if (!is.null(bout)) o$boutNumber <- as.integer(bout)
  o
}
neon_dates <- c(as.character(full), "2022-04-12", "2022-10-30")
ev <- inv_bout_seasons(fx_opp(neon_dates, c(rep(1:3, 3), 1L, 2L)))
check(identical(attr(ev, "bout_source"), "NEON boutNumber"), "a whole boutNumber on every bout, rising with the date, is used")
check(identical(ev$bout[ev$year == 2022], c(1L, 2L)), "NEON's number wins over the date rule (which would say 1 and 3)")
ev <- inv_bout_seasons(fx_opp(neon_dates))
check(identical(attr(ev, "bout_source"), "bout season from collection dates (the bundle has no boutNumber)"),
      "a bundle without boutNumber takes its seasons from the dates")
check(identical(ev$bout[ev$year == 2022], c(1L, 3L)), "the date rule gives spring and autumn seasons 1 and 3")
gap <- fx_opp(neon_dates, c(rep(1:3, 3), NA, 2L))
check(grepl("not one boutNumber per bout", attr(inv_bout_seasons(gap), "bout_source")),
      "a practical bout without a number sends every bout to the date rule")
gap$sampling_practical[10] <- FALSE
ev <- inv_bout_seasons(gap)
check(identical(attr(ev, "bout_source"), "NEON boutNumber") && is.na(ev$bout[10]),
      "a bout where every sample was impractical may lack a number")
two <- fx_opp(c(neon_dates, "2022-04-12"), c(rep(1:3, 3), 1L, 2L, 2L))
check(grepl("not one boutNumber per bout", attr(inv_bout_seasons(two), "bout_source")),
      "two numbers inside one bout send every bout to the date rule")
back <- fx_opp(neon_dates, c(rep(1:3, 3), 2L, 1L))
check(grepl("does not rise with the date", attr(inv_bout_seasons(back), "bout_source")),
      "numbers that fall with the date send every bout to the date rule")
odd <- fx_opp(neon_dates, c(rep(1:3, 3), 1L, 0L))
check(grepl("not one boutNumber per bout", attr(inv_bout_seasons(odd), "bout_source")),
      "a bout number below 1 is not a number")
blank <- fx_opp(neon_dates, rep(NA_integer_, length(neon_dates)))
ev <- inv_bout_seasons(blank)
check(identical(attr(ev, "bout_source"), "bout season from collection dates (the bundle's boutNumber is empty)") &&
        identical(ev$bout, inv_bout_seasons(fx_opp(neon_dates))$bout),
      "a boutNumber column that is all NA gives the same seasons as no column")

# ---- the committed bundles ---------------------------------------------------------
# The date rule on real bouts, read with any boutNumber column set aside so the
# checks hold whichever way a future bundle is built.
bundle <- function(site) readRDS(file.path("data", "sites", paste0(site, ".rds")))$opportunities
date_seasons_in <- function(site, year) {
  o <- bundle(site)
  o$boutNumber <- NULL
  ev <- inv_bout_seasons(o)
  ev$bout[ev$year == year]
}
check(identical(date_seasons_in("ARIK", 2014L), c(2L, 3L)), "ARIK 2014 (July and September) is the summer and autumn bouts")
check(identical(date_seasons_in("SYCA", 2019L), c(1L, 2L, 2L, 3L)), "SYCA 2019's two April bouts share the spring season")
check(identical(date_seasons_in("MAYF", 2014L), 3L), "MAYF's first bout, November 2014, is the autumn season")

# Both paths give the same feed on the committed bundles. NEON's boutNumber is
# optional, so the feed is built five ways: with no column (as committed), with
# an all-NA column, with a column that numbers each bout as the date rule does
# (NEON's path), with that column missing one practical bout at SYCA (the date
# path again, for that site only), and with no number on the bouts in which no
# planned sample was taken (NEON's path still: the rule asks for a number only
# where a sample was taken).
contract <- readRDS("data/release_contract.rds")
all_sites <- as.character(contract$site_ids)
committed <- stats::setNames(lapply(all_sites, function(site) {
  b <- readRDS(file.path("data", "sites", paste0(site, ".rds")))
  b$opportunities$boutNumber <- NULL
  b
}), all_sites)
build <- function(bundles) inv_annual_signals_feed(bundles, contract$source$dpid, contract$source$release)
bout_sources <- function(bundles) vapply(bundles, function(b) attr(inv_bout_seasons(b$opportunities), "bout_source"), "")
with_numbers <- function(b) {
  ev <- inv_bout_seasons(b$opportunities)
  design <- inv_design_rows(b$opportunities)
  b$opportunities$boutNumber <- ifelse(design, ev$bout[match(as.character(b$opportunities$eventID), ev$eventID)],
                                       NA_integer_)
  b$opportunities$boutNumber <- as.integer(b$opportunities$boutNumber)
  b
}
on_dates <- build(committed)
all_na <- lapply(committed, function(b) { b$opportunities$boutNumber <- NA_integer_; b })
numbered <- lapply(committed, with_numbers)
check(all(bout_sources(committed) == "bout season from collection dates (the bundle has no boutNumber)") &&
        all(bout_sources(all_na) == "bout season from collection dates (the bundle's boutNumber is empty)") &&
        all(bout_sources(numbered) == "NEON boutNumber"),
      "the three bundle sets take the date path, the date path and NEON's path at all 34 sites")
check(identical(build(all_na), on_dates), "an all-NA boutNumber column gives the same feed as no column")
check(identical(build(numbered), on_dates), "NEON's path, numbering bouts as the date rule does, gives the same feed")
gap_syca <- numbered
o <- gap_syca$SYCA$opportunities
first <- which(inv_design_rows(o) & o$sampling_practical %in% TRUE)[1]
gap_syca$SYCA$opportunities$boutNumber[as.character(o$eventID) == as.character(o$eventID[first])] <- NA_integer_
check(identical(unname(bout_sources(gap_syca)[["SYCA"]]), "bout season from collection dates (not one boutNumber per bout)") &&
        sum(bout_sources(gap_syca) == "NEON boutNumber") == 33L && identical(build(gap_syca), on_dates),
      "one unnumbered bout sends SYCA alone to the date path, and the feed is unchanged")
none_taken <- lapply(numbered, function(b) {
  o <- b$opportunities
  taken <- unique(as.character(o$eventID[inv_design_rows(o) & o$sampling_practical %in% TRUE]))
  b$opportunities$boutNumber[!(as.character(o$eventID) %in% taken)] <- NA_integer_
  b
})
unnumbered <- sum(vapply(names(numbered), function(s) {
  was <- numbered[[s]]$opportunities$boutNumber
  now <- none_taken[[s]]$opportunities
  length(unique(as.character(now$eventID[is.na(now$boutNumber) & !is.na(was)])))
}, integer(1)))
check(unnumbered > 0L && all(bout_sources(none_taken) == "NEON boutNumber") &&
        identical(build(none_taken), on_dates),
      sprintf("with no number on the %d bouts that took no sample, all %d sites keep NEON's path and the feed is unchanged",
              unnumbered, length(none_taken)))

for (site in c("WALK", "KING", "CUPE")) {
  o <- bundle(site)
  base <- inv_site_annual_signals(site, o)
  st <- attr(base, "stratum")
  in_stratum <- o$aquaticSiteType %in% st$aquaticSiteType & o$habitatType %in% st$habitatType &
    o$samplerType %in% st$samplerType
  streon <- inv_streon_rows(o)
  check(any(in_stratum & streon & o$density_eligible %in% TRUE),
        sprintf("%s has STREON-reach samples in its stratum, so the next check means something", site))
  o2 <- o
  o2$sample_density_m2[streon] <- 1e9
  o2$pct_ept_of_all_estimated_count[streon] <- 100
  check(identical(inv_site_annual_signals(site, o2)$value, base$value),
        sprintf("%s: samples from the STREON reach never enter the yearly number", site))
}
for (site in c("REDB", "MAYF", "KING")) {
  o <- bundle(site)
  base <- inv_site_annual_signals(site, o)
  st <- attr(base, "stratum")
  other <- o$aquaticSiteType %in% st$aquaticSiteType & o$habitatType %in% st$habitatType &
    !(o$samplerType %in% st$samplerType)
  check(any(other), sprintf("%s's habitat was also sampled with another sampler", site))
  o2 <- o
  o2$sample_density_m2[other] <- 1e9
  o2$pct_ept_of_all_estimated_count[other] <- 100
  check(identical(inv_site_annual_signals(site, o2)$value, base$value),
        sprintf("%s: another sampler's samples never enter the yearly number", site))
}

# ---- the committed feed --------------------------------------------------------------
feed <- readRDS("data/annual_signals.rds")
check(!length(inv_annual_signals_problems(feed)), "data/annual_signals.rds meets neon-annual-signals-v1")
check(identical(setdiff(names(attributes(feed)), c("names", "row.names", "class")), INV_SIGNALS_ATTRS),
      "the feed carries exactly the Atlas attributes plus survey_month")
rows <- function(site, signal) feed[feed$site == site & feed$signal == signal, , drop = FALSE]
syca <- rows("SYCA", "inv_density")
check(is.na(syca$value[syca$year == 2018]) && syca$thin[syca$year == 2018] &&
        grepl("No usable sample: .*recorded dry", syca$note[syca$year == 2018]),
      "SYCA's dry 2018 is listed with no value and says it was dry")
check(isTRUE(syca$thin[syca$year == 2021]) && grepl("Thin: 1 bout", syca$note[syca$year == 2021]),
      "SYCA 2021 had one usable bout and is thin")
for (site in c("CRAM", "PRPO", "FLNT", "BLWA", "TOMB"))
  check(!nrow(rows(site, "inv_ept_share")) && nrow(rows(site, "inv_density")) > 0L,
        sprintf("%s (a lake or river) has collection density and no EPT share", site))
for (site in c("POSE", "WALK", "COMO", "SYCA"))
  check(nrow(rows(site, "inv_ept_share")) > 0L, sprintf("%s (a wadeable stream) has EPT share", site))
redb <- rows("REDB", "inv_density")
check(all(redb$thin[redb$year %in% 2018:2019]) &&
        grepl("also sampled with a Surber sampler", redb$note[redb$year == 2018]) &&
        grepl("also sampled with a modified kicknet sampler", redb$note[redb$year == 2019]),
      "REDB's years where another sampler replaced the Hess sampler in a bout are thin and say so")
check(!any(grepl("also sampled with", feed$note[feed$site == "MAYF"])),
      "MAYF's snag samples, taken beside the core samples, are not a sampler change")
check(all(grepl("^[A-Z][^.]* sampler[.]", feed$note)), "every note starts with the stratum")
check(all(feed$thin[feed$effort < INV_SIGNALS_MIN_BOUTS]) && all(feed$effort[is.na(feed$value)] == 0),
      "a year with fewer than 2 bouts is thin, and a year with no value counts no bout")
check(all(feed$thin | (feed$effort >= INV_SIGNALS_MIN_BOUTS & is.finite(feed$value))),
      "every year a test may use has a value from at least 2 bouts")
sm <- attr(feed, "survey_month")
check(sm[["SYCA"]] %in% 3:6, "SYCA's bouts centre on spring")
words <- unlist(c(feed$note, attr(feed, "thin_rule"), attr(feed, "signals"), feed$unit))
check(!any(grepl("\\b(drives|drove|causes|caused|explains|explained)\\b", words, ignore.case = TRUE)) &&
        !any(grepl("\u2014", words)), "the feed's words keep the house rules")

# ---- the card's helpers --------------------------------------------------------------------
check(identical(inv_signal_stratum_words("Riffle, Surber sampler"), "the riffle, with the Surber sampler") &&
        identical(inv_signal_stratum_words("Step pool, Hess sampler"), "the step pool, with the Hess sampler"),
      "the stratum reads as words inside a sentence")
left <- inv_signal_left_out(rows("SYCA", "inv_density"))
check(identical(left$year, c(2018L, 2021L)) && grepl("^No usable sample: ", left$reason[1]) &&
        grepl("^Thin: ", left$reason[2]), "SYCA's modal lists 2018 and 2021 as left out, each with its reason")
check(!nrow(inv_signal_left_out(NULL)) && !nrow(inv_signal_left_out(rows("CRAM", "inv_ept_share"))),
      "no feed rows, no years left out")
pos <- label_positions(c(1, 1.02, 5, 9), c(2, 2.01, 7, 3))
check(length(pos) == 4L && all(pos %in% c("top center", "bottom center", "middle right", "middle left")) &&
        pos[1] != pos[2], "two close points put their year labels on different sides")
check(identical(label_positions(numeric(), numeric()), character(0)), "no points, no labels")
series <- inv_signal_series(feed, "SYCA", "inv_ept_share")
check(identical(series$year, c(2019L, 2020L, 2022L, 2023L, 2024L)),
      "the test series leaves out SYCA's dry 2018 and thin 2021")

# ---- the card --------------------------------------------------------------------------
CLIM <- climate_load("data/climate_aquatic.rds")
check(!is.null(CLIM), "the committed weather file loads")
card <- function(site, signal, month = unname(sm[[site]])) {
  w <- INV_SIGNALS_CARD_WORDS[[signal]]
  test <- climate_driver_test(CLIM, site, signal, inv_signal_series(feed, site, signal), survey_month = month)
  list(test = test, lines = climate_card_lines(test, w[["noun"]], w[["plural"]]))
}
lead_of <- function(test) if (is.null(test$links)) NULL else test$links[test$links$role == "lead", , drop = FALSE][1, ]
sites <- sort(unique(feed$site))
check(length(sites) == 34L, "the feed covers the 34 sites")
tally <- list()
pixel <- list()
for (site in sites) for (signal in names(INV_SIGNALS_CARD_WORDS)) {
  k <- card(site, signal)
  ln <- k$lines
  label <- sprintf("%s %s", site, signal)
  check(!is.null(ln) && nzchar(ln$setting), sprintf("%s: the card has a setting line", label))
  text <- unlist(ln[setdiff(names(ln), "tier")])
  check(!any(grepl("\\b(drives|drove|causes|caused|explains|explained)\\b", text, ignore.case = TRUE)),
        sprintf("%s: no card line says drives, causes or explains", label))
  check(!any(grepl("\u2014", text)), sprintf("%s: no em dash", label))
  check(!any(grepl("(^|[.!?] )[pP] ", text)) && !any(grepl("\\bP\\s*=", text)),
        sprintf("%s: p is lower case and never starts a sentence", label))
  L <- lead_of(k$test)
  if (!is.null(L) && nrow(L) && !is.na(L$n) && L$n < 6L)
    check(!any(grepl("r = ", text, fixed = TRUE)), sprintf("%s: no r under 6 year-pairs", label))
  if (identical(ln$tier, "none")) {
    check(grepl("^No weather driver is stated for ", ln$driver), sprintf("%s: a card with no driver says so", label))
    check(!is.null(ln$caveat) && grepl("^Waiting for .+[.]$", ln$caveat), sprintf("%s: a card with no driver says what it waits for", label))
  }
  if (!is.null(ln$pixel_caveat)) pixel[[label]] <- c(site = site, text = ln$pixel_caveat)
  tally[[label]] <- ln$tier
}
# The weather pixel caveat (layer 2026-12-3): the snow caveat at the six snow-fed
# sites and the drainage caveat at the three sites that drain a far larger area,
# on every card at those nine sites and nowhere else.
pixel <- do.call(rbind, pixel)
check(identical(sort(unique(pixel[, "site"])), sort(CLIMATE_AQUATIC_PIXEL_CAVEAT_SITES)) &&
        length(CLIMATE_AQUATIC_PIXEL_CAVEAT_SITES) == 9L,
      "the pixel caveat prints at the nine sites the layer names, and nowhere else")
check(all(pixel[pixel[, "site"] %in% CLIMATE_AQUATIC_SNOW_CAVEAT_SITES, "text"] == CLIMATE_AQUATIC_PIXEL_CAVEAT) &&
        all(pixel[pixel[, "site"] %in% CLIMATE_AQUATIC_BASIN_CAVEAT_SITES, "text"] == CLIMATE_AQUATIC_BASIN_CAVEAT),
      "snow-fed sites print the snow caveat and the three large-basin sites the drainage caveat")
check(nrow(pixel) == length(INV_SIGNALS_CARD_WORDS) * length(CLIMATE_AQUATIC_PIXEL_CAVEAT_SITES),
      "both cards at each of those sites carry it")
syca <- card("SYCA", "inv_ept_share")
check(identical(lead_of(syca$test)$driver, "precip_winter") &&
        identical(syca$lines$driver, "Expected main driver: October to March rain.") &&
        identical(syca$lines$caveat, "5 of 6 years so far.") &&
        identical(syca$lines$pixel_caveat, CLIMATE_AQUATIC_BASIN_CAVEAT),
      "SYCA's spring bouts test EPT share against the winter rain before them, with 5 of the 6 years a test needs")
late <- card("SYCA", "inv_ept_share", month = 9L)
check(identical(late$lines$tier, "none"), "a late-summer survey month would leave SYCA with no stated driver, so the month is passed through")
como <- card("COMO", "inv_density")
check(identical(lead_of(como$test)$driver, "swe_max_mm") &&
        identical(como$lines$driver, "Expected main driver: peak snow water (modelled).") &&
        grepl("^No clear link yet in these 8 years, 2017 to 2024: ", como$lines$caveat) &&
        identical(como$lines$pixel_caveat, CLIMATE_AQUATIC_PIXEL_CAVEAT),
      "COMO tests collection density against peak snow, shows no clear link yet and carries the snow caveat")
cram <- card("CRAM", "inv_density")
check(identical(cram$lines$tier, "none") && identical(cram$lines$caveat, "Waiting for ice-off date."),
      "a lake states no driver for collection density and waits for the ice-off date")
cram_ept <- card("CRAM", "inv_ept_share")
check(identical(cram_ept$lines$tier, "none") && grepl("not published for lakes", cram_ept$lines$driver) &&
        identical(cram_ept$lines$caveat, "Waiting for enough mayflies, stoneflies and caddisflies in the samples to publish a share."),
      "the EPT share card at a lake says the share is not published there and what would change that")
redb_ept <- card("REDB", "inv_ept_share")
check(identical(redb_ept$lines$tier, "none") &&
        identical(redb_ept$lines$caveat, "Waiting for evidence that this reach dries in dry years."),
      "REDB states no driver for EPT share and waits for evidence that the reach dries in dry years")

tiers <- unlist(tally)
cat(sprintf("Card tiers over %d site-responses: %s\n", length(tiers),
            paste(sprintf("%s %d", names(table(tiers)), as.integer(table(tiers))), collapse = ", ")))
cat(sprintf("Yearly feed and card checks passed (%d checks).\n", checks))
