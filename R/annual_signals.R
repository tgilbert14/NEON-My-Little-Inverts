# ===========================================================================
# NEON My Little Inverts: the yearly numbers behind the climate driver card
#
# data/annual_signals.rds holds one row per site, calendar year and signal
# under the suite contract neon-annual-signals-v1 (the feed the Cross-Product
# Response Atlas reads). scripts/build_annual_signals.R writes it from the
# committed site bundles with inv_annual_signals_feed(), and the app's climate
# card reads the same file, so the card and the Atlas cannot disagree.
#
# A yearly number is new for this app; everything else it shows keeps the exact
# event stratum. docs/SCIENCE-CONTRACT.md says what the yearly number is and is
# not. In short:
#   * One stratum per site: the water type, habitat and sampler with the most
#     usable years. Coverage chooses it; the values never do. Samples from the
#     STREON reach and NEON's special-ID grabs are left out.
#   * Each bout's mean is set against the site's mean for that bout season, and
#     the year's number is the mean of those differences, so a year that missed
#     a bout is not read as a change.
#   * inv_density: log10 of the bout's mean individuals per m² over samples with
#     a usable count and area. inv_ept_share: the bout's mean share of counted
#     individuals in mayflies, stoneflies and caddisflies (Ephemeroptera,
#     Plecoptera, Trichoptera), wadeable streams only.
#   * A year is thin with fewer than 2 bouts or 4 usable samples in the stratum,
#     or when the habitat was sampled with another sampler in one of its bouts;
#     its number is kept and left out of tests. A year inside the series with
#     no usable sample has no number, and its note says why.
# Base R only, so the builder and the offline checks can source it alone
# (after R/sampling_notes.R, whose event and label helpers it uses).
# ===========================================================================

INV_SIGNALS_CONTRACT <- "neon-annual-signals-v1"
INV_SIGNALS_COLS <- c(site = "character", year = "integer", signal = "character",
                      value = "numeric", unit = "character", effort = "numeric",
                      effort_unit = "character", thin = "logical", note = "character")
INV_SIGNALS_UNITS <- c(
  inv_density = "log10 individuals per m², difference from the site's mean for that bout season",
  inv_ept_share = "percentage points of individuals, difference from the site's mean for that bout season")
INV_SIGNALS_TEXT <- c(
  inv_density = paste0(
    "Bout-adjusted collection density: in one water type, habitat and sampler per site, each ",
    "bout's mean individuals per m² (log10) minus the site's mean for that bout season, averaged ",
    "over the year's bouts. Collection density, not population density."),
  inv_ept_share = paste0(
    "Bout-adjusted EPT share: in the same stratum, each bout's mean share of counted individuals ",
    "that are mayflies, stoneflies or caddisflies minus the site's mean for that bout season, ",
    "averaged over the year's bouts. Wadeable streams only; descriptive, not a condition score."))
INV_SIGNALS_EFFORT_UNIT <- "bouts"
INV_SIGNALS_MIN_BOUTS <- 2L
INV_SIGNALS_MIN_SAMPLES <- 4L
# value is rounded to 6 places (the contract's rule): mean() accumulates in long
# double on x86_64 Linux but not on arm64 macOS.
INV_SIGNALS_DIGITS <- 6L
# EPT share is published for wadeable streams only: lake and river habitats hold
# few mayflies, stoneflies and caddisflies (driver_priors.csv says so on the card).
INV_SIGNALS_EPT_WATER <- "stream"
INV_SIGNALS_THIN_RULE <- sprintf(paste0(
  "A site-year is thin when its stratum had fewer than %d bouts with a usable sample or ",
  "fewer than %d usable samples, or when the habitat was sampled with another sampler in one ",
  "of that year's bouts; its value is kept and left out of tests. A year inside the series ",
  "with no usable sample has no value, and its note says why."),
  INV_SIGNALS_MIN_BOUTS, INV_SIGNALS_MIN_SAMPLES)
INV_SIGNALS_ATTRS <- c("contract", "product", "release", "data_through", "thin_rule",
                       "signals", "survey_month")
# What the climate card calls each signal: the switch label and the noun and
# plural climate_card_lines() puts in its sentences.
INV_SIGNALS_CARD_WORDS <- list(
  inv_density = c(label = "Collection density", noun = "Collection density", plural = "collection density"),
  inv_ept_share = c(label = "EPT share", noun = "EPT share", plural = "EPT share"))

# Words for a samplingImpractical code: the predicate of "15 planned run samples
# were recorded dry", and the short form of "(5 dry, 5 cancelled for
# logistics)". Any other code is named as published.
INV_IMPRACTICAL_WORDS <- data.frame(
  code = c("location dry", "high water velocity", "location snow covered", "logistical", "other"),
  predicate = c("recorded dry", "recorded at high water", "recorded snow-covered",
                "cancelled for logistics", "recorded impractical for another reason"),
  short = c("dry", "at high water", "snow-covered", "cancelled for logistics", "for another reason"),
  stringsAsFactors = FALSE)

# ---- bout seasons ------------------------------------------------------------
# NEON can number the bouts of each year in inv_fieldData boutNumber. It is not
# a required source column: the producer carries it when the field table has
# it and writes NA when it does not, and the committed RELEASE-2026 bundles do
# not carry it. A site whose bundle lacks it, leaves any bout with a practical
# sample unnumbered, or numbers bouts against the date takes every season from
# its dates instead:
#   1. A bout is one design event (inv_site_events()), including a bout in which
#      every planned sample was impractical.
#   2. K is the most common number of bouts in a calendar year at the site
#      (ties to the larger number).
#   3. In a year with exactly K bouts they are numbered 1 to K by date.
#   4. Each season's centre is the median day of year of its bouts over those
#      full years.
#   5. A year with fewer bouts keeps their order and gives them the distinct
#      seasons that put them nearest the centres in total (ties to the earlier
#      seasons).
#   6. A year with more bouts gives each its nearest centre (ties to the earlier
#      season), so two bouts can share a season.
# Returns one integer season per date, in the order given.
inv_date_bout_seasons <- function(date) {
  n <- length(date)
  if (!n) return(integer())
  if (anyNA(date)) stop("every bout needs a date", call. = FALSE)
  year <- as.integer(format(date, "%Y"))
  doy <- as.integer(format(date, "%j"))
  per_year <- table(year)
  counts <- as.integer(per_year)
  freq <- table(counts)
  k <- max(as.integer(names(freq))[freq == max(freq)])
  full <- as.integer(names(per_year))[counts == k]
  centre <- vapply(seq_len(k), function(j) stats::median(vapply(full, function(y) {
    sort(doy[year == y])[[j]]
  }, numeric(1))), numeric(1))
  out <- integer(n)
  for (y in sort(unique(year))) {
    i <- which(year == y)
    i <- i[order(date[i], doy[i])]
    m <- length(i)
    if (m == k) {
      out[i] <- seq_len(k)
    } else if (m < k) {
      combos <- utils::combn(k, m, simplify = FALSE)
      cost <- vapply(combos, function(s) sum(abs(doy[i] - centre[s])), numeric(1))
      out[i] <- combos[[which.min(cost)]]
    } else {
      out[i] <- vapply(doy[i], function(d) which.min(abs(d - centre)), integer(1))
    }
  }
  out
}

# NEON's own boutNumber for each design event, when the bundle carries it: one
# whole number from 1 upward per event that took any practical sample, and the
# numbers rise with the date inside each year. Returns list(numbers, reason):
# numbers is the named integer vector, or NULL when any of that fails, so the
# dates decide instead and reason says why.
inv_neon_bout_numbers <- function(opportunities, events) {
  refuse <- function(reason) list(numbers = NULL, reason = reason)
  if (!"boutNumber" %in% names(opportunities)) return(refuse("the bundle has no boutNumber"))
  if (!nrow(events)) return(refuse("no bouts"))
  design <- inv_design_rows(opportunities)
  event <- as.character(opportunities$eventID)
  bout <- suppressWarnings(as.numeric(opportunities$boutNumber))
  if (!any(design & is.finite(bout))) return(refuse("the bundle's boutNumber is empty"))
  valid <- design & !is.na(event) & is.finite(bout) & bout >= 1 & bout == round(bout)
  one <- tapply(bout[valid], event[valid], function(v) {
    if (length(unique(v)) == 1L) v[[1L]] else NA_real_
  })
  out <- stats::setNames(as.integer(one[events$eventID]), events$eventID)
  practical <- unique(event[design & opportunities$sampling_practical %in% TRUE])
  need <- events$eventID %in% practical
  if (anyNA(out[need])) return(refuse("not one boutNumber per bout"))
  year <- as.integer(format(events$date, "%Y"))
  rises <- vapply(split(seq_len(nrow(events)), year), function(i) {
    i <- i[!is.na(out[i])]
    i <- i[order(events$date[i])]
    length(i) < 2L || all(diff(out[i]) >= 0L)
  }, logical(1))
  if (!all(rises)) return(refuse("boutNumber does not rise with the date"))
  list(numbers = out, reason = NULL)
}

# One row per design event at the site: eventID, date, year, day of year and
# bout season. Attribute "bout_source" says where the season came from.
inv_bout_seasons <- function(opportunities) {
  ev <- inv_site_events(opportunities)
  ev$year <- as.integer(format(ev$date, "%Y"))
  ev$doy <- as.integer(format(ev$date, "%j"))
  neon <- inv_neon_bout_numbers(opportunities, ev)
  if (!is.null(neon$numbers)) {
    ev$bout <- unname(neon$numbers[ev$eventID])
    attr(ev, "bout_source") <- "NEON boutNumber"
  } else {
    ev$bout <- inv_date_bout_seasons(ev$date)
    attr(ev, "bout_source") <- sprintf("bout season from collection dates (%s)", neon$reason)
  }
  ev
}

# ---- the stratum -------------------------------------------------------------
# Rows that can enter a yearly number: primary-stratum samples (recorded water
# type, habitat and sampler; not a special-ID grab) outside the STREON reach.
inv_signal_rows <- function(opportunities) {
  opportunities$primary_stratum %in% TRUE & !inv_streon_rows(opportunities)
}

# Samples with a usable number for one signal.
inv_signal_eligible <- function(opportunities, signal) {
  num <- function(x) suppressWarnings(as.numeric(x))
  if (identical(signal, "inv_density")) {
    return(opportunities$density_eligible %in% TRUE &
             is.finite(num(opportunities$sample_density_m2)))
  }
  total <- num(opportunities$total_estimated_count)
  opportunities$count_eligible %in% TRUE & is.finite(total) & total > 0 &
    is.finite(num(opportunities$pct_ept_of_all_estimated_count))
}

inv_signal_stratum_label <- function(stratum) {
  habitat <- inv_habitat_label(stratum$habitatType)
  sprintf("%s%s, %s sampler", toupper(substr(habitat, 1L, 1L)), substring(habitat, 2L),
          inv_sampler_label(stratum$samplerType))
}

# The stratum's samples and bouts in each year, for one signal: usable samples,
# bouts with a usable sample, whether another sampler replaced this one in a
# bout of that year while it was in use, and the impractical records. A sampler
# NEON used beside this one in the same bout (a co-sampler, such as snag beside
# core at MAYF) is not a replacement: a bout with only the co-sampler is a bout
# this stratum missed. The years run from the first to the last with a usable
# sample, and on outward through any year whose samples at this water type and
# habitat were all impractical (SYCA's dry 2018), so such a year is listed with
# its reason rather than left out.
inv_signal_year_table <- function(opportunities, seasons, stratum, signal) {
  o <- opportunities
  base <- inv_signal_rows(o)
  place <- base & o$aquaticSiteType %in% stratum$aquaticSiteType &
    o$habitatType %in% stratum$habitatType
  own <- place & o$samplerType %in% stratum$samplerType
  ok <- own & inv_signal_eligible(o, signal)
  event <- as.character(o$eventID)
  year_of <- stats::setNames(seasons$year, seasons$eventID)
  yr <- unname(year_of[event])
  years <- sort(unique(yr[ok & !is.na(yr)]))
  if (!length(years)) return(NULL)
  impractical <- !(o$sampling_practical %in% TRUE) & !is.na(yr) &
    o$aquaticSiteType %in% stratum$aquaticSiteType & o$habitatType %in% stratum$habitatType
  practical_here <- o$sampling_practical %in% TRUE & !is.na(yr) &
    o$aquaticSiteType %in% stratum$aquaticSiteType & o$habitatType %in% stratum$habitatType
  only_impractical <- function(y) any(impractical & yr == y) && !any(practical_here & yr == y)
  lo <- min(years); hi <- max(years)
  while (only_impractical(lo - 1L)) lo <- lo - 1L
  while (only_impractical(hi + 1L)) hi <- hi + 1L
  span <- seq(lo, hi)
  code <- tolower(trimws(as.character(o$samplingImpractical)))
  by_event <- split(as.character(o$samplerType[place]), event[place])
  co <- unique(unlist(lapply(by_event, function(s) if (stratum$samplerType %in% s) s)))
  co <- setdiff(co, stratum$samplerType)
  rows <- lapply(span, function(y) {
    in_y <- !is.na(yr) & yr == y
    ev_y <- seasons$eventID[seasons$year == y]
    used <- any(own & in_y)
    others <- character(0)
    if (used) for (e in ev_y) {
      s <- unique(by_event[[e]])
      if (length(s) && !stratum$samplerType %in% s && !all(s %in% co)) others <- c(others, setdiff(s, co))
    }
    other_any <- unique(as.character(o$samplerType[place & in_y & !own]))
    imp <- code[impractical & in_y]
    data.frame(year = y, samples = sum(ok & in_y),
               bouts = length(unique(event[ok & in_y])),
               own_rows = sum(own & in_y), events = length(ev_y),
               swap = used && length(others) > 0L,
               swap_samplers = paste(sort(unique(others)), collapse = ","),
               other_samplers = paste(sort(other_any), collapse = ","),
               impractical = paste(imp, collapse = "\x1f"),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# The yearly value from the bouts: each bout's mean (log10 for density), the
# mean of a season's bouts inside a year, each season's mean over all years,
# and the year's mean difference from it. Named by year.
inv_signal_year_values <- function(opportunities, seasons, stratum, signal) {
  o <- opportunities
  own <- inv_signal_rows(o) & o$aquaticSiteType %in% stratum$aquaticSiteType &
    o$habitatType %in% stratum$habitatType & o$samplerType %in% stratum$samplerType
  ok <- own & inv_signal_eligible(o, signal)
  if (!any(ok)) return(stats::setNames(numeric(), character()))
  value <- suppressWarnings(as.numeric(if (identical(signal, "inv_density"))
    o$sample_density_m2 else o$pct_ept_of_all_estimated_count))
  event <- as.character(o$eventID)
  bout_mean <- tapply(value[ok], event[ok], mean)
  if (identical(signal, "inv_density")) {
    if (any(bout_mean <= 0))
      stop(sprintf("%s: a bout's mean density is zero, which log10 cannot take; review the estimator",
                   stratum$siteID), call. = FALSE)
    bout_mean <- log10(bout_mean)
  }
  b <- data.frame(eventID = names(bout_mean), v = as.numeric(bout_mean), stringsAsFactors = FALSE)
  m <- match(b$eventID, seasons$eventID)
  if (anyNA(m) || anyNA(seasons$bout[m]))
    stop(sprintf("%s: a bout with usable samples has no season", stratum$siteID), call. = FALSE)
  b$year <- seasons$year[m]
  b$bout <- seasons$bout[m]
  slot <- stats::aggregate(v ~ year + bout, data = b, FUN = mean)
  centre <- tapply(slot$v, slot$bout, mean)
  slot$d <- slot$v - as.numeric(centre[as.character(slot$bout)])
  out <- tapply(slot$d, slot$year, mean)
  stats::setNames(as.numeric(out), names(out))
}

# The stratum a site's yearly numbers come from: of every water type, habitat
# and sampler in the signal rows, the one with the most usable density years
# (not thin), then the most samples with a usable density, then the first by
# name. NULL when the site has no such samples.
inv_signal_stratum <- function(opportunities, seasons) {
  o <- opportunities[inv_signal_rows(opportunities), , drop = FALSE]
  if (!nrow(o)) return(NULL)
  cand <- unique(o[c("siteID", "aquaticSiteType", "habitatType", "samplerType")])
  cand <- cand[order(cand$aquaticSiteType, cand$habitatType, cand$samplerType,
                     method = "radix"), , drop = FALSE]
  score <- lapply(seq_len(nrow(cand)), function(i) {
    st <- as.list(cand[i, , drop = FALSE])
    tab <- inv_signal_year_table(opportunities, seasons, st, "inv_density")
    if (is.null(tab)) return(c(0, 0))
    usable <- tab$bouts >= INV_SIGNALS_MIN_BOUTS & tab$samples >= INV_SIGNALS_MIN_SAMPLES & !tab$swap
    c(sum(usable), sum(tab$samples))
  })
  usable <- vapply(score, `[[`, numeric(1), 1L)
  samples <- vapply(score, `[[`, numeric(1), 2L)
  pick <- order(-usable, -samples, seq_len(nrow(cand)))[[1L]]
  st <- as.list(cand[pick, , drop = FALSE])
  st$usable_years <- as.integer(usable[[pick]])
  st$label <- inv_signal_stratum_label(st)
  st
}

# ---- notes ---------------------------------------------------------------------
inv_signal_impractical_text <- function(codes, habitat) {
  codes <- codes[!is.na(codes) & nzchar(codes)]
  if (!length(codes)) return(NULL)
  tab <- table(factor(codes, levels = unique(sort(codes, method = "radix"))))
  m <- match(names(tab), INV_IMPRACTICAL_WORDS$code)
  if (length(tab) == 1L) {
    said <- if (is.na(m)) sprintf("recorded impractical (%s)", names(tab)) else INV_IMPRACTICAL_WORDS$predicate[m]
    return(sprintf("%d planned %s %s %s", sum(tab), habitat,
                   if (sum(tab) == 1L) "sample was" else "samples were", said))
  }
  said <- ifelse(is.na(m), sprintf("impractical (%s)", names(tab)), INV_IMPRACTICAL_WORDS$short[m])
  sprintf("%d planned %s samples could not be taken (%s)", sum(tab), habitat,
          paste(sprintf("%d %s", as.integer(tab), said), collapse = ", "))
}

inv_signal_sampler_names <- function(x) {
  s <- strsplit(x, ",", fixed = TRUE)[[1]]
  s <- inv_sampler_label(s[nzchar(s)])
  if (length(s) <= 1L) paste(s, collapse = "") else
    paste0(paste(s[-length(s)], collapse = ", "), " and ", s[[length(s)]])
}

# The note for one year of one signal: the stratum, then why the year is thin
# or has no value. Every row names the stratum, so the Atlas sees it.
inv_signal_note <- function(row, stratum, signal) {
  habitat <- inv_habitat_label(stratum$habitatType)
  codes <- if (nzchar(row$impractical)) strsplit(row$impractical, "\x1f", fixed = TRUE)[[1]] else character(0)
  imp <- inv_signal_impractical_text(codes, habitat)
  what <- if (identical(signal, "inv_density")) "a usable count and area" else "a usable count"
  detail <- if (row$samples == 0L) {
    why <- if (!is.null(imp)) imp
    else if (row$own_rows > 0L) sprintf("no %s sample this year has %s", habitat, what)
    else if (nzchar(row$other_samplers))
      sprintf("the %s was sampled with a %s sampler this year", habitat,
              inv_signal_sampler_names(row$other_samplers))
    else if (row$events > 0L) sprintf("no %s sample was taken this year", habitat)
    else "no bout was recorded this year"
    sprintf("No usable sample: %s.", why)
  } else {
    parts <- character(0)
    if (row$bouts < INV_SIGNALS_MIN_BOUTS)
      parts <- c(parts, sprintf("%d bout with a usable sample", row$bouts))
    if (row$samples < INV_SIGNALS_MIN_SAMPLES)
      parts <- c(parts, sprintf("%d usable %s", row$samples,
                                if (row$samples == 1L) "sample" else "samples"))
    if (row$swap)
      parts <- c(parts, sprintf("the %s was also sampled with a %s sampler in a bout this year",
                                habitat, inv_signal_sampler_names(row$swap_samplers)))
    out <- if (length(parts)) sprintf("Thin: %s.", paste(parts, collapse = "; ")) else ""
    if (length(parts) && !is.null(imp)) out <- paste(out, paste0(imp, "."))
    out
  }
  paste(trimws(paste0(stratum$label, ". ", detail)))
}

# The years a driver test may use for one site and signal: values that are not
# thin, as data.frame(year, value) for climate_driver_test().
inv_signal_series <- function(feed, site, signal) {
  if (is.null(feed)) return(data.frame(year = integer(), value = numeric()))
  keep <- feed$site %in% site & feed$signal %in% signal & !(feed$thin %in% TRUE) & is.finite(feed$value)
  data.frame(year = feed$year[keep], value = feed$value[keep])
}

# Where to put each point's text label on the card's scatter so labels of close
# points do not sit on top of each other.
# from NEON-Small-Mammal-Tracker-App@58f93735c9529da1b57766d763d03f717cf3e51c R/helpers.R
# x and y are the plotted values; a label is about `w` of the x range wide and
# `h` of the y range tall. Each point takes the first of top, bottom, right,
# left whose label box clears every label already placed and every other
# point; with no clear side it keeps the one with the least overlap.
label_positions <- function(x, y, w = 0.13, h = 0.09) {
  n <- length(x); if (!n) return(character(0))
  nx <- (x - min(x)) / max(diff(range(x)), 1e-9); ny <- (y - min(y)) / max(diff(range(y)), 1e-9)
  side <- c("top center", "bottom center", "middle right", "middle left")
  off <- list(c(0, h), c(0, -h), c(w / 2 + 0.03, 0), c(-w / 2 - 0.03, 0))
  # a label's text is a little shorter than the step that lifts it off its point
  th <- 0.8 * h
  hit <- function(cx, cy, bx, by, bw = w, bh = th) abs(cx - bx) < (w + bw) / 2 & abs(cy - by) < (th + bh) / 2
  out <- character(n); lx <- ly <- rep(NA_real_, n)
  for (i in order(-ny, nx)) {
    cost <- vapply(seq_along(side), function(k) {
      cx <- nx[i] + off[[k]][1]; cy <- ny[i] + off[[k]][2]
      placed <- which(!is.na(lx))
      sum(hit(cx, cy, lx[placed], ly[placed])) + sum(hit(cx, cy, nx[-i], ny[-i], 0.03, 0.05)) +
        (cx < -0.02 || cx > 1.02) + 0.01 * (k - 1)
    }, numeric(1))
    k <- which.min(cost); out[i] <- side[k]; lx[i] <- nx[i] + off[[k]][1]; ly[i] <- ny[i] + off[[k]][2]
  }
  out
}

# The years left out of a site's test, each with the reason from its note:
# data.frame(year, reason), for example 2018 and "No usable sample: 15 planned
# run samples were recorded dry."
inv_signal_left_out <- function(f) {
  none <- data.frame(year = integer(), reason = character(), stringsAsFactors = FALSE)
  if (is.null(f) || !nrow(f)) return(none)
  f <- f[f$thin %in% TRUE, , drop = FALSE]
  if (!nrow(f)) return(none)
  reason <- vapply(f$note, function(n) inv_signal_note_parts(n)$detail, character(1), USE.NAMES = FALSE)
  data.frame(year = f$year, reason = reason, stringsAsFactors = FALSE)
}

# "Riffle, Surber sampler" as words inside a sentence: "the riffle, with the
# Surber sampler".
inv_signal_stratum_words <- function(label) {
  parts <- strsplit(label, ", ", fixed = TRUE)[[1]]
  if (length(parts) != 2L) return(label)
  sprintf("the %s, with the %s", tolower(parts[1]), parts[2])
}

# The stratum named at the start of every note, and the rest.
inv_signal_note_parts <- function(note) {
  i <- regexpr(". ", note, fixed = TRUE)
  if (i < 0L) return(list(stratum = sub("[.]$", "", note), detail = ""))
  list(stratum = substr(note, 1L, i - 1L), detail = substring(note, i + 2L))
}

# ---- one site, then the whole feed ------------------------------------------------
# The feed rows for one site, with attributes "survey_month" (the month of the
# median day of year of the stratum's bouts with a usable density), "stratum"
# and "bout_source". Lakes and rivers get inv_density only.
inv_site_annual_signals <- function(site, opportunities) {
  empty <- data.frame(site = character(), year = integer(), signal = character(),
                      value = numeric(), unit = character(), effort = numeric(),
                      effort_unit = character(), thin = logical(), note = character(),
                      stringsAsFactors = FALSE)
  seasons <- inv_bout_seasons(opportunities)
  st <- inv_signal_stratum(opportunities, seasons)
  if (is.null(st)) return(structure(empty, survey_month = NA_integer_))
  signals <- c("inv_density", if (identical(st$aquaticSiteType, INV_SIGNALS_EPT_WATER)) "inv_ept_share")
  rows <- lapply(signals, function(signal) {
    tab <- inv_signal_year_table(opportunities, seasons, st, signal)
    if (is.null(tab)) return(NULL)
    vals <- inv_signal_year_values(opportunities, seasons, st, signal)
    value <- unname(vals[as.character(tab$year)])
    value[tab$samples == 0L] <- NA_real_
    thin <- tab$samples == 0L | tab$bouts < INV_SIGNALS_MIN_BOUTS |
      tab$samples < INV_SIGNALS_MIN_SAMPLES | tab$swap
    note <- vapply(seq_len(nrow(tab)), function(i) inv_signal_note(tab[i, ], st, signal), character(1))
    data.frame(site = site, year = as.integer(tab$year), signal = signal,
               value = round(value, INV_SIGNALS_DIGITS), unit = unname(INV_SIGNALS_UNITS[[signal]]),
               effort = as.numeric(tab$bouts), effort_unit = INV_SIGNALS_EFFORT_UNIT,
               thin = thin, note = note, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, c(list(empty), rows))
  own <- inv_signal_rows(opportunities) & opportunities$aquaticSiteType %in% st$aquaticSiteType &
    opportunities$habitatType %in% st$habitatType & opportunities$samplerType %in% st$samplerType &
    inv_signal_eligible(opportunities, "inv_density")
  doy <- seasons$doy[seasons$eventID %in% unique(as.character(opportunities$eventID[own]))]
  month <- if (length(doy)) as.integer(format(as.Date(floor(stats::median(doy)) - 1, origin = "2001-01-01"), "%m"))
           else NA_integer_
  structure(out, survey_month = month, stratum = st, bout_source = attr(seasons, "bout_source"))
}

# The whole feed from a named list of site bundles: rows ordered by site, year and
# signal, and the contract's attributes, with survey_month named by site. No build
# date or time, so the same bundles give the same content.
inv_annual_signals_feed <- function(bundles, product, release) {
  sites <- sort(names(bundles), method = "radix")
  parts <- lapply(sites, function(s) inv_site_annual_signals(s, bundles[[s]]$opportunities))
  feed <- do.call(rbind, parts)
  feed <- feed[order(feed$site, feed$year, feed$signal, method = "radix"), names(INV_SIGNALS_COLS), drop = FALSE]
  rownames(feed) <- NULL
  through <- max(do.call(c, lapply(bundles, function(b) inv_note_date(b$opportunities$collectDate))), na.rm = TRUE)
  attr(feed, "contract") <- INV_SIGNALS_CONTRACT
  attr(feed, "product") <- as.character(product)
  attr(feed, "release") <- as.character(release)
  attr(feed, "data_through") <- format(through, "%Y-%m-%d")
  attr(feed, "thin_rule") <- INV_SIGNALS_THIN_RULE
  attr(feed, "signals") <- INV_SIGNALS_TEXT[sort(unique(feed$signal), method = "radix")]
  attr(feed, "survey_month") <- stats::setNames(
    vapply(parts, function(p) as.integer(attr(p, "survey_month")), integer(1)), sites)
  feed
}

# Every way `x` breaks the contract, as plain sentences; character(0) when it
# meets it. The builder refuses to write a feed that fails, and the app hides the
# card for one.
inv_annual_signals_problems <- function(x) {
  p <- character(0)
  if (!identical(class(x), "data.frame")) return("not a plain data.frame")
  if (!identical(names(x), names(INV_SIGNALS_COLS)))
    return(paste("columns are not", paste(names(INV_SIGNALS_COLS), collapse = ", ")))
  type <- vapply(x, function(v) class(v)[1], character(1))
  if (any(type != INV_SIGNALS_COLS))
    return(paste("wrong type:", paste(names(x)[type != INV_SIGNALS_COLS], collapse = ", ")))
  for (k in c("site", "year", "signal", "unit", "effort_unit", "thin", "note"))
    if (anyNA(x[[k]])) p <- c(p, sprintf("NA in %s", k))
  if (!nrow(x)) p <- c(p, "no rows")
  if (anyDuplicated(paste(x$site, x$year, x$signal))) p <- c(p, "more than one row per site, year and signal")
  undef <- is.na(x$value) & !is.nan(x$value)
  if (any(!undef & !is.finite(x$value))) p <- c(p, "value not finite")
  if (any(undef & !(x$thin %in% TRUE))) p <- c(p, "an undefined value on a row that is not thin")
  if (!all(nzchar(x$note))) p <- c(p, "a row without a note naming its stratum")
  if (!all(is.finite(x$effort) & x$effort >= 0 & x$effort == round(x$effort)))
    p <- c(p, "effort is not a whole number of bouts")
  if (any(!undef & x$effort < 1)) p <- c(p, "a value from no bout")
  if (any(undef & x$effort != 0)) p <- c(p, "a row with no value counts a bout")
  if (!all(x$signal %in% names(INV_SIGNALS_UNITS)) || !all(x$unit == INV_SIGNALS_UNITS[x$signal]))
    p <- c(p, "a signal or unit not in INV_SIGNALS_UNITS")
  if (!all(x$effort_unit == INV_SIGNALS_EFFORT_UNIT)) p <- c(p, "effort_unit is not bouts")
  a <- attributes(x)
  extra <- setdiff(names(a), c("names", "row.names", "class", INV_SIGNALS_ATTRS))
  if (length(extra)) p <- c(p, paste("unexpected attributes:", paste(extra, collapse = ", ")))
  if (!identical(a$contract, INV_SIGNALS_CONTRACT)) p <- c(p, "contract attribute missing or wrong")
  for (k in c("product", "release", "data_through", "thin_rule"))
    if (!is.character(a[[k]]) || length(a[[k]]) != 1L || is.na(a[[k]]) || !nzchar(a[[k]]))
      p <- c(p, sprintf("%s attribute missing", k))
  if (!is.character(a$signals) || is.null(names(a$signals)) ||
      !setequal(names(a$signals), unique(x$signal)) || anyNA(a$signals) || any(!nzchar(a$signals)))
    p <- c(p, "signals attribute must name one sentence per signal")
  sm <- a$survey_month
  if (!is.integer(sm) || is.null(names(sm)) || !identical(names(sm), sort(unique(x$site), method = "radix")) ||
      any(!is.na(sm) & !(sm %in% 1:12)))
    p <- c(p, "survey_month must be a month (1 to 12 or NA) named for every site")
  p
}
