# ===========================================================================
# NEON My Little Inverts: how each site was sampled
#
# One source of truth for the sampling-effort notes. SAMPLING_NOTES holds the
# dated notes NEON documents (user guide, issue log); sampling_notes_for() adds
# the notes measured from the loaded site bundle (STREON-reach samples, sampler
# swaps) and keeps a network-wide gap only where this site's bundle shows it.
# The stratum charts, the "How this site was sampled" dialog, the PDF report
# and the event-strata CSV all read from sampling_notes_for().
#
# Every row is documented by NEON or measured in the RELEASE-2026 bundle.
# scripts/check_loaded_app_contract.R recomputes each measured number quoted
# here from data/sites/*.rds, so a refresh that changes one fails the check.
# Base R only, so the PDF report and the offline checks can source it alone.
# ===========================================================================

INV_SOURCE_URLS <- c(
  user_guide = "https://data.neonscience.org/api/v0/documents/NEON_macroinvertebrate_userGuide_vF",
  issue_log = "https://data.neonscience.org/data-products/DP1.20120.001",
  release = "https://doi.org/10.48443/hp56-s582"
)

INV_SAMPLING_NOTE_COLUMNS <- c(
  "site", "start", "end", "kind", "label", "text", "source_label", "source_url"
)
INV_SAMPLING_NOTE_KINDS <- c("design", "gap", "site", "method")

# Documented notes. `site` is a site code or "all"; `end` is NA for a change
# that persists. A network-wide gap row is shown at a site only when that
# site's bundle has a sample NEON marked impractical for logistics inside the
# window (COVID-19 cancellations carry that code: 200 in 2020, 0 to 24 in any
# other year of this release).
SAMPLING_NOTES <- data.frame(
  site = c("all", "all", "all", "BLDE", "all"),
  start = as.Date(c("2014-07-01", "2018-10-01", "2020-03-23", "2022-06-12",
                    "2023-01-01")),
  end = as.Date(c(NA, NA, "2020-12-31", "2022-10-31", NA)),
  kind = c("design", "method", "gap", "gap", "method"),
  label = c(
    "8 samples a bout, about 3 bouts a year",
    "Standard ID targets from October 2018",
    "2020: COVID, fewer visits",
    "2022: Yellowstone flood, no visits",
    "2023: second lab, fewer species IDs"
  ),
  text = c(
    paste("Each bout takes 8 samples, 5 in the main habitat and 3 in the second;",
          "the median bout has 8 in every year of this release."),
    paste("Labs identified to NEON's standard taxonomic targets for samples collected",
          "after October 2018 (issue 16338 dates it January 2018), so taxa counts across",
          "that date are not like for like."),
    paste("NEON cut or cancelled field visits for COVID-19 from March 2020; the issue",
          "stays open to December 2021, but in this release the cancellations cluster in 2020."),
    paste("Floods closed the roads to this site from June to October 2022, so all",
          "three 2022 bouts were cancelled and no samples were taken."),
    paste("A second taxonomy lab identified samples from 2023; NEON expects no quality",
          "change, but species-level names fell at 27 of 34 sites.")
  ),
  source_label = c(
    "NEON user guide, section 3.1",
    "NEON user guide, section 5.5; NEON issue log 16338",
    "NEON issue log 17916",
    "NEON issue log 68017",
    "NEON issue log 102404"
  ),
  source_url = unname(INV_SOURCE_URLS[c(
    "user_guide", "user_guide", "issue_log", "issue_log", "issue_log"
  )]),
  stringsAsFactors = FALSE
)

# NEON user guide section 3.6: sampleIDs starting with these codes were taken
# in the STREON reach, the downstream 500 m of the 1 km reach.
INV_STREON_PREFIX <- c(STMA = "MAYF", STWA = "WALK", STCU = "CUPE", STKG = "KING")

INV_SAMPLER_LABELS <- c(
  surber = "Surber", hess = "Hess", modifiedKicknet = "modified kicknet",
  benthicSweep = "benthic sweep", floatingSweep = "floating sweep",
  petitePonar = "petite ponar", core = "core", snag = "snag",
  lwd = "large woody debris"
)
INV_HABITAT_LABELS <- c(
  riffle = "riffle", run = "run", pool = "pool", stepPool = "step pool",
  littoral = "littoral", pelagic = "pelagic"
)

inv_sampler_label <- function(x) {
  x <- as.character(x)
  out <- unname(INV_SAMPLER_LABELS[x])
  ifelse(is.na(out), x, out)
}
inv_habitat_label <- function(x) {
  x <- as.character(x)
  out <- unname(INV_HABITAT_LABELS[x])
  ifelse(is.na(out), x, out)
}

# A calendar date from a Date, POSIXct, or "YYYY-MM-DD..." value.
inv_note_date <- function(x) {
  if (inherits(x, "Date")) return(x)
  suppressWarnings(as.Date(substr(as.character(x), 1L, 10L)))
}

inv_year_span_text <- function(dates) {
  dates <- dates[!is.na(dates)]
  if (!length(dates)) return(NA_character_)
  lo <- format(min(dates), "%Y")
  hi <- format(max(dates), "%Y")
  if (identical(lo, hi)) lo else paste(lo, "to", hi)
}

inv_empty_sampling_notes <- function() SAMPLING_NOTES[0, , drop = FALSE]

# Field rows that belong to the bout design: every row except NEON's special-ID
# collections (GRAB, BRYOZOAN, MACROALGAE), which are extra grabs, not bouts.
# In this release 8 grab rows are special; 2 events hold nothing else (one is
# SYCA's May 2022 grab, which must not read as a missed bout).
inv_design_rows <- function(opportunities) {
  if (is.null(opportunities) || !nrow(opportunities)) return(logical())
  if (!"nonstandard_collection" %in% names(opportunities)) {
    return(rep(TRUE, nrow(opportunities)))
  }
  !(opportunities$nonstandard_collection %in% TRUE)
}

# One row per collection bout in the ledger, including bouts in which every
# planned sample was impractical (they mark a missed bout). An event made only
# of special-ID collections is not a bout.
inv_site_events <- function(opportunities) {
  if (is.null(opportunities) || !nrow(opportunities)) {
    return(data.frame(eventID = character(), date = as.Date(character()),
                      stringsAsFactors = FALSE))
  }
  event <- as.character(opportunities$eventID)
  date <- inv_note_date(opportunities$collectDate)
  ok <- inv_design_rows(opportunities) & !is.na(event) & nzchar(event) &
    !is.na(date)
  if (!any(ok)) {
    return(data.frame(eventID = character(), date = as.Date(character()),
                      stringsAsFactors = FALSE))
  }
  first <- tapply(as.numeric(date[ok]), event[ok], min)
  out <- data.frame(
    eventID = names(first),
    date = as.Date(as.numeric(first), origin = "1970-01-01"),
    stringsAsFactors = FALSE
  )
  out <- out[order(out$date, out$eventID), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# Field rows taken in the STREON reach, from the sampleID prefix.
inv_streon_rows <- function(opportunities) {
  if (is.null(opportunities) || !nrow(opportunities)) return(logical())
  id <- as.character(opportunities$sampleID)
  prefix <- substr(id, 1L, 4L)
  site <- as.character(opportunities$siteID)
  home <- unname(INV_STREON_PREFIX[prefix])
  !is.na(id) & !is.na(home) & !is.na(site) & home == site
}

# STREON-reach samples per exact stratum (named by stratum_key), for hovers.
inv_streon_by_stratum <- function(opportunities) {
  streon <- inv_streon_rows(opportunities)
  if (!length(streon) || !any(streon)) return(integer())
  key <- as.character(opportunities$stratum_key[streon])
  key <- key[!is.na(key)]
  if (!length(key)) return(integer())
  counts <- table(key)
  stats::setNames(as.integer(counts), names(counts))
}

inv_streon_notes <- function(site, opportunities) {
  streon <- inv_streon_rows(opportunities)
  if (!length(streon) || !any(streon)) return(inv_empty_sampling_notes())
  events <- unique(as.character(opportunities$eventID[streon]))
  site_events <- inv_site_events(opportunities)
  design <- inv_design_rows(opportunities)
  rows <- lapply(events, function(event) {
    in_event <- as.character(opportunities$eventID) == event
    in_event[is.na(in_event)] <- FALSE
    n_streon <- sum(streon & in_event)
    n_total <- sum(in_event & design)
    date <- site_events$date[match(event, site_events$eventID)]
    data.frame(
      site = site, start = date, end = date, kind = "site",
      label = sprintf("%s: %d STREON-reach samples", format(date, "%B %Y"),
                      n_streon),
      text = sprintf(paste(
        "This bout includes %d extra samples from the STREON reach, the",
        "downstream 500 m (%d in total); NEON says they count like any other sample."
      ), n_streon, n_total),
      source_label = "NEON user guide, section 3.6; sampleIDs in this bundle",
      source_url = unname(INV_SOURCE_URLS[["user_guide"]]),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

# Samplers used in one water type and habitat at a site, with the years each
# was used, measured from the exact event strata.
inv_sampler_history <- function(strata, water = NULL, habitat = NULL) {
  empty <- data.frame(aquaticSiteType = character(), habitatType = character(),
                      samplerType = character(), first = as.Date(character()),
                      last = as.Date(character()), stringsAsFactors = FALSE)
  if (is.null(strata) || !nrow(strata)) return(empty)
  part <- strata
  if (!is.null(water)) part <- part[part$aquaticSiteType %in% water, , drop = FALSE]
  if (!is.null(habitat)) part <- part[part$habitatType %in% habitat, , drop = FALSE]
  date <- inv_note_date(part$collectDate_min)
  ok <- !is.na(date)
  part <- part[ok, , drop = FALSE]
  date <- date[ok]
  if (!nrow(part)) return(empty)
  key <- paste(part$aquaticSiteType, part$habitatType, part$samplerType,
               sep = "\x1f")
  first <- tapply(as.numeric(date), key, min)
  last <- tapply(as.numeric(date), key, max)
  parts <- strsplit(names(first), "\x1f", fixed = TRUE)
  out <- data.frame(
    aquaticSiteType = vapply(parts, `[[`, character(1), 1L),
    habitatType = vapply(parts, `[[`, character(1), 2L),
    samplerType = vapply(parts, `[[`, character(1), 3L),
    first = as.Date(as.numeric(first), origin = "1970-01-01"),
    last = as.Date(as.numeric(last[names(first)]), origin = "1970-01-01"),
    stringsAsFactors = FALSE
  )
  out <- out[order(out$aquaticSiteType, out$habitatType, out$first,
                   out$samplerType), , drop = FALSE]
  rownames(out) <- NULL
  out
}

inv_sampler_list_text <- function(history) {
  spans <- vapply(seq_len(nrow(history)), function(i) {
    inv_year_span_text(c(history$first[[i]], history$last[[i]]))
  }, character(1))
  items <- sprintf("%s (%s)", inv_sampler_label(history$samplerType), spans)
  if (length(items) <= 1L) return(paste(items, collapse = ""))
  paste0(paste(items[-length(items)], collapse = ", "), " and ",
         items[[length(items)]])
}

# The one line shown on the Event strata tab when the chosen habitat was
# sampled with more than one sampler. NULL when it was not.
inv_sampler_swap_sentence <- function(strata, water, habitat) {
  history <- inv_sampler_history(strata, water, habitat)
  if (nrow(history) < 2L) return(NULL)
  sprintf(
    "NEON sampled this %s with %s; each sampler is its own series, so compare a sampler only with itself.",
    inv_habitat_label(habitat), inv_sampler_list_text(history)
  )
}

inv_sampler_swap_notes <- function(site, strata) {
  history <- inv_sampler_history(strata)
  if (!nrow(history)) return(inv_empty_sampling_notes())
  groups <- split(seq_len(nrow(history)),
                  paste(history$aquaticSiteType, history$habitatType, sep = "\x1f"))
  rows <- lapply(groups, function(index) {
    part <- history[index, , drop = FALSE]
    if (nrow(part) < 2L) return(NULL)
    habitat <- inv_habitat_label(part$habitatType[[1L]])
    lead <- paste0(toupper(substr(habitat, 1L, 1L)), substring(habitat, 2L))
    names_used <- inv_sampler_label(part$samplerType)
    named <- sprintf("%s: %s", lead, if (length(names_used) == 2L) {
      paste(names_used, collapse = " and ")
    } else {
      paste0(paste(names_used[-length(names_used)], collapse = ", "), " and ",
             names_used[[length(names_used)]])
    })
    data.frame(
      site = site,
      start = sort(part$first)[[2L]],
      end = as.Date(NA),
      kind = "site",
      label = if (nchar(named) <= 40L) named else
        sprintf("%s: %d samplers", lead, nrow(part)),
      text = sprintf(
        "NEON sampled the %s with %s; each sampler is its own series.",
        habitat, inv_sampler_list_text(part)
      ),
      source_label = "Samplers recorded in this bundle",
      source_url = unname(INV_SOURCE_URLS[["release"]]),
      stringsAsFactors = FALSE
    )
  })
  rows <- rows[!vapply(rows, is.null, logical(1))]
  if (!length(rows)) return(inv_empty_sampling_notes())
  do.call(rbind, rows)
}

# Samples NEON marked impractical for logistics, by date (the code COVID-19
# and flood cancellations carry in this release).
inv_logistics_dates <- function(opportunities) {
  if (is.null(opportunities) || !nrow(opportunities)) return(as.Date(character()))
  code <- tolower(trimws(as.character(opportunities$samplingImpractical)))
  inv_note_date(opportunities$collectDate)[!is.na(code) & code == "logistical"]
}

# All notes for one site, sorted by date. With a bundle, the network-wide gap
# rows are kept only where the bundle shows them, the dated changes only where
# they touch this site's record, and the measured site notes are added.
sampling_notes_for <- function(site, bundle = NULL) {
  site <- if (is.null(site) || !length(site)) "" else as.character(site[[1L]])
  notes <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% c("all", site), , drop = FALSE]
  opportunities <- if (is.list(bundle)) bundle$opportunities else NULL
  strata <- if (is.list(bundle)) bundle$event_strata else NULL
  if (!is.null(opportunities) && nrow(opportunities)) {
    dates <- inv_note_date(opportunities$collectDate)
    lo <- suppressWarnings(min(dates, na.rm = TRUE))
    hi <- suppressWarnings(max(dates, na.rm = TRUE))
    logistics <- inv_logistics_dates(opportunities)
    keep <- vapply(seq_len(nrow(notes)), function(i) {
      row <- notes[i, , drop = FALSE]
      end <- if (is.na(row$end)) hi else row$end
      touches <- is.finite(lo) && is.finite(hi) && row$start <= hi && end >= lo
      if (row$kind == "gap" && row$site == "all") {
        return(touches && any(logistics >= row$start & logistics <= row$end))
      }
      touches
    }, logical(1))
    notes <- notes[keep, , drop = FALSE]
    notes <- rbind(notes, inv_streon_notes(site, opportunities))
  }
  if (!is.null(strata) && nrow(strata)) {
    notes <- rbind(notes, inv_sampler_swap_notes(site, strata))
  }
  notes <- notes[order(notes$start, match(notes$kind, INV_SAMPLING_NOTE_KINDS),
                       notes$label), , drop = FALSE]
  rownames(notes) <- NULL
  notes
}

# Notes that apply to each event: a gap or one-off note whose window holds the
# event date, and each method change already in force on that date. Used for
# the `sampling_notes` column of the event-strata CSV.
inv_notes_on_dates <- function(notes, dates) {
  dates <- inv_note_date(dates)
  if (!length(dates)) return(character())
  if (is.null(notes) || !nrow(notes)) return(rep("", length(dates)))
  vapply(dates, function(d) {
    if (is.na(d)) return("")
    hit <- (notes$kind %in% c("gap", "site") & !is.na(notes$end) &
              notes$start <= d & notes$end >= d) |
      (notes$kind == "method" & notes$start <= d &
         (is.na(notes$end) | notes$end >= d))
    paste(notes$label[hit], collapse = "; ")
  }, character(1), USE.NAMES = FALSE)
}

# Effort spent at a site each year, measured from the opportunity ledger.
# Special-ID collections are left out: they are extra grabs, not bout samples.
sampling_effort_by_year <- function(opportunities) {
  empty <- data.frame(Year = character(), Bouts = integer(),
                      `Samples planned` = integer(), `Not taken` = integer(),
                      Counted = integer(), check.names = FALSE,
                      stringsAsFactors = FALSE)
  if (is.null(opportunities) || !nrow(opportunities)) return(empty)
  opportunities <- opportunities[inv_design_rows(opportunities), , drop = FALSE]
  if (!nrow(opportunities)) return(empty)
  date <- inv_note_date(opportunities$collectDate)
  year <- ifelse(is.na(date), "Date unavailable", format(date, "%Y"))
  practical <- as.logical(opportunities$sampling_practical)
  counted <- as.logical(opportunities$count_eligible)
  event <- as.character(opportunities$eventID)
  years <- sort(unique(year))
  rows <- lapply(years, function(y) {
    i <- year == y
    data.frame(
      Year = y,
      Bouts = length(unique(event[i & !is.na(event) & nzchar(event)])),
      `Samples planned` = sum(i),
      `Not taken` = sum(i & practical %in% FALSE),
      Counted = sum(i & counted %in% TRUE),
      check.names = FALSE, stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

# Rows to insert so a plotted series breaks at a missed bout: every site event
# between two plotted events that has no point of its own, plus the middle of
# any calendar year with no event at all between two points. Plotly does not
# join across an NA, so 2019 is never joined to 2021.
inv_series_break_dates <- function(plot_dates, plot_events, site_events) {
  plot_dates <- inv_note_date(plot_dates)
  ok <- !is.na(plot_dates)
  plot_dates <- plot_dates[ok]
  plot_events <- as.character(plot_events)[ok]
  if (length(plot_dates) < 2L) return(as.Date(character()))
  lo <- min(plot_dates)
  hi <- max(plot_dates)
  missed <- site_events$date[
    !site_events$eventID %in% plot_events &
      site_events$date > lo & site_events$date < hi
  ]
  sorted <- sort(unique(plot_dates))
  years <- as.integer(format(sorted, "%Y"))
  empty_years <- integer()
  event_years <- as.integer(format(site_events$date, "%Y"))
  for (i in seq_len(length(sorted) - 1L)) {
    if (years[[i + 1L]] - years[[i]] >= 2L) {
      between <- seq(years[[i]] + 1L, years[[i + 1L]] - 1L)
      empty_years <- c(empty_years, between[!between %in% event_years])
    }
  }
  breaks <- c(missed, as.Date(sprintf("%d-07-01", empty_years)))
  sort(unique(breaks[!breaks %in% plot_dates]))
}

# Append one all-NA row per break date and sort by date.
inv_insert_series_breaks <- function(data, break_dates, date_column = "plot_date") {
  if (!length(break_dates)) return(data)
  gaps <- data[rep(NA_integer_, length(break_dates)), , drop = FALSE]
  gaps[[date_column]] <- break_dates
  out <- rbind(data, gaps)
  out <- out[order(out[[date_column]]), , drop = FALSE]
  rownames(out) <- NULL
  out
}

inv_note_escape <- function(x) {
  x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

# A hover sentence broken into short lines. Plotly never wraps a hover label,
# so one long line would run past both edges of the chart.
inv_note_hover_lines <- function(text, width = 56L) {
  paste(inv_note_escape(strwrap(text, width = width)), collapse = "<br>")
}

# Dashed lines (a change that persists) and light bands (a gap) on a date axis,
# each with its label and the one-sentence note as hover text. A line is drawn
# only where the series has points on both sides of it, and a band only where
# it overlaps the series (`data_range`); `x_range` is the drawn axis. Labels
# are stacked into rows so none overlaps another; `rows` tells the caller how
# much headroom to leave above the data.
inv_effort_marks <- function(notes, x_range, data_range = x_range,
                             width_px = NA_real_, dark = FALSE,
                             margin_left = 64, margin_right = 30) {
  none <- list(shapes = list(), annotations = list(), rows = 0L)
  x_range <- inv_note_date(x_range)
  data_range <- inv_note_date(data_range)
  if (is.null(notes) || !nrow(notes) || length(x_range) != 2L ||
      anyNA(x_range) || x_range[[2L]] <= x_range[[1L]] ||
      length(data_range) != 2L || anyNA(data_range)) return(none)
  marks <- notes[notes$kind %in% c("design", "method", "gap"), , drop = FALSE]
  if (!nrow(marks)) return(none)
  lo <- x_range[[1L]]
  hi <- x_range[[2L]]
  band <- marks$kind == "gap" & !is.na(marks$end)
  keep <- ifelse(band,
                 marks$start <= data_range[[2L]] & marks$end >= data_range[[1L]],
                 marks$start > data_range[[1L]] & marks$start < data_range[[2L]])
  marks <- marks[keep, , drop = FALSE]
  band <- band[keep]
  if (!nrow(marks)) return(none)

  ink <- if (isTRUE(dark)) "#8db4ba" else "#4f6f77"
  line_col <- if (isTRUE(dark)) "rgba(141,180,186,0.75)" else "rgba(79,111,119,0.7)"
  fill_col <- if (isTRUE(dark)) "rgba(141,180,186,0.13)" else "rgba(93,124,132,0.11)"
  label_bg <- if (isTRUE(dark)) "rgba(16,42,51,0.78)" else "rgba(248,253,253,0.86)"
  width_px <- suppressWarnings(as.numeric(width_px))
  plot_w <- if (length(width_px) == 1L && is.finite(width_px) && width_px > 0) {
    max(120, width_px - margin_left - margin_right)
  } else 560
  span <- as.numeric(hi - lo)
  font_px <- if (plot_w < 320) 9.5 else 10.5
  step <- if (plot_w < 320) 0.07 else 0.075
  # Characters per hover line: about 7 px each at the hover font size.
  hover_chars <- as.integer(max(28, min(56, floor((plot_w + 40) / 7))))

  anchor_x <- as.Date(ifelse(band, pmax(as.numeric(marks$start), as.numeric(lo)),
                             as.numeric(marks$start)), origin = "1970-01-01")
  x_px <- (as.numeric(anchor_x - lo) / span) * plot_w
  w_px <- nchar(marks$label) * font_px * 0.56 + 10
  order_i <- order(x_px)
  rows_used <- list()
  row_of <- integer(nrow(marks))
  side <- character(nrow(marks))
  shift <- numeric(nrow(marks))
  extent <- matrix(0, nrow(marks), 2L)
  for (i in order_i) {
    if (x_px[[i]] + 4 + w_px[[i]] <= plot_w) {
      side[[i]] <- "left"
      shift[[i]] <- 3
      extent[i, ] <- c(x_px[[i]] + 2, x_px[[i]] + 4 + w_px[[i]])
    } else if (x_px[[i]] - 4 - w_px[[i]] >= 0) {
      side[[i]] <- "right"
      shift[[i]] <- -3
      extent[i, ] <- c(x_px[[i]] - 4 - w_px[[i]], x_px[[i]] - 2)
    } else {
      # Too long for either side of its mark (a phone): centre the label on
      # the mark, then slide it until the whole label is inside the plot.
      start_px <- min(max(0, x_px[[i]] - w_px[[i]] / 2),
                      max(0, plot_w - w_px[[i]]))
      side[[i]] <- "left"
      shift[[i]] <- start_px - x_px[[i]]
      extent[i, ] <- c(start_px, start_px + w_px[[i]])
    }
    row <- 1L
    repeat {
      taken <- rows_used[[as.character(row)]]
      clash <- !is.null(taken) && any(extent[i, 1L] < taken[, 2L] + 6 &
                                        extent[i, 2L] > taken[, 1L] - 6)
      if (!clash) break
      row <- row + 1L
    }
    rows_used[[as.character(row)]] <- rbind(rows_used[[as.character(row)]],
                                            extent[i, , drop = FALSE])
    row_of[[i]] <- row
  }

  fmt <- function(d) format(d, "%Y-%m-%d")
  shapes <- lapply(seq_len(nrow(marks)), function(i) {
    if (band[[i]]) {
      list(type = "rect", xref = "x", yref = "paper",
           x0 = fmt(max(marks$start[[i]], lo - 400)),
           x1 = fmt(min(marks$end[[i]], hi + 400)), y0 = 0, y1 = 1,
           fillcolor = fill_col, line = list(width = 0), layer = "below")
    } else {
      list(type = "line", xref = "x", yref = "paper",
           x0 = fmt(marks$start[[i]]), x1 = fmt(marks$start[[i]]), y0 = 0, y1 = 1,
           line = list(color = line_col, width = 1, dash = "dash"),
           layer = "below")
    }
  })
  annotations <- lapply(seq_len(nrow(marks)), function(i) {
    list(
      x = fmt(anchor_x[[i]]), xref = "x",
      y = 1 - (row_of[[i]] - 1L) * step, yref = "paper",
      xanchor = side[[i]], yanchor = "top",
      xshift = shift[[i]],
      text = inv_note_escape(marks$label[[i]]), showarrow = FALSE,
      font = list(size = font_px, color = ink), bgcolor = label_bg,
      borderpad = 2,
      hovertext = inv_note_hover_lines(paste0(
        marks$text[[i]], " Source: ", marks$source_label[[i]], "."
      ), width = hover_chars),
      hoverlabel = list(bgcolor = if (isTRUE(dark)) "rgba(11,42,48,0.97)" else
        "rgba(16,42,51,0.95)", font = list(color = "#ffffff", size = 12.5))
    )
  })
  list(shapes = shapes, annotations = annotations, rows = max(row_of))
}

# The fraction of the plot height to keep clear of data above the mark labels.
inv_marks_headroom <- function(rows) {
  if (!rows) return(0)
  min(0.45, 0.075 * rows + 0.03)
}

# Mean number of animals the lab identified per count-eligible sample, by exact
# stratum. Bundles written before the producer added n_individuals_identified
# do not carry it; then this returns an empty vector and nothing is shown.
inv_mean_identified_by_stratum <- function(opportunities) {
  if (is.null(opportunities) || !nrow(opportunities) ||
      !"n_individuals_identified" %in% names(opportunities)) return(numeric())
  n <- suppressWarnings(as.numeric(opportunities$n_individuals_identified))
  key <- as.character(opportunities$stratum_key)
  ok <- opportunities$count_eligible %in% TRUE & is.finite(n) & !is.na(key)
  if (!any(ok)) return(numeric())
  means <- tapply(n[ok], key[ok], mean)
  stats::setNames(round(as.numeric(means), 1), names(means))
}

# The taxon density chart for one exact stratum: taxa with a density, highest
# first. Density is the mean over the stratum's samples with a usable area,
# with a sample that lacks the taxon counted as zero.
inv_taxon_density_rows <- function(taxa) {
  if (is.null(taxa) || !nrow(taxa)) return(taxa)
  density <- suppressWarnings(as.numeric(taxa$mean_sample_density_m2))
  out <- taxa[is.finite(density), , drop = FALSE]
  density <- density[is.finite(density)]
  out[order(-density, as.character(out$scientificName)), , drop = FALSE]
}

# Years covered by the taxon records (events with a positive taxon count).
inv_taxa_recorded_years <- function(taxa, strata) {
  if (is.null(taxa) || !nrow(taxa) || is.null(strata) || !nrow(strata)) {
    return(NA_character_)
  }
  keys <- unique(as.character(taxa$stratum_key))
  dates <- inv_note_date(strata$collectDate_min[match(keys, strata$stratum_key)])
  inv_year_span_text(dates)
}

# The sentence that travels with "taxa recorded" in the hero, narrative and PDF.
inv_taxa_recorded_sentence <- function(years, subject = NULL) {
  span <- if (length(years) != 1L || is.na(years)) "all years" else years
  lead <- if (is.null(subject)) "Pooled" else paste(subject, "is pooled")
  paste0(
    lead, " over ", span, ", all habitats and samplers, and mixed identification ",
    "ranks; it grows with the number of samples and years, so it is not richness."
  )
}
