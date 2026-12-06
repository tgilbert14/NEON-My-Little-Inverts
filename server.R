# ===========================================================================
# NEON My Little Inverts — field-first server
# ===========================================================================

server <- function(input, output, session) {
  is_dark <- function() identical(input$colorMode, "dark")

  plotly_theme <- function(p, legend = TRUE, left = 64L) {
    dark <- is_dark()
    ink <- if (dark) "#e4f6f7" else "#102a33"
    grid <- if (dark) "rgba(228,246,247,0.09)" else "rgba(16,42,51,0.07)"
    line <- if (dark) "#1f4248" else "#cfe4e6"
    p %>%
      plotly::layout(
        paper_bgcolor = "rgba(0,0,0,0)",
        plot_bgcolor = "rgba(0,0,0,0)",
        font = list(color = ink, family = "Rubik"),
        xaxis = list(gridcolor = grid, linecolor = line),
        yaxis = list(gridcolor = grid, linecolor = line),
        showlegend = legend,
        # Above the plot, left-aligned: a legend at a fixed fraction below the
        # plot ran into the axis title on the shorter charts. Plotly grows the
        # top margin to fit however many rows the legend wraps to.
        legend = list(bgcolor = "rgba(0,0,0,0)", orientation = "h",
                      x = 0, xanchor = "left", y = 1.02, yanchor = "bottom"),
        # The wider right margin keeps the legend's last column clear of the
        # camera button in the top-right corner.
        margin = list(l = left, r = if (isTRUE(legend)) 48 else 30, t = 42, b = 64),
        hoverlabel = list(
          bgcolor = if (dark) "rgba(11,42,48,0.97)" else "rgba(16,42,51,0.95)",
          bordercolor = DDL$aqua,
          font = list(color = "#fff", family = "Rubik", size = 13)
        )
      ) %>%
      plotly::config(
        displayModeBar = TRUE, displaylogo = FALSE, responsive = TRUE,
        # Keep only the camera: every other default 2-D button is removed.
        modeBarButtonsToRemove = list(
          "zoom2d", "pan2d", "select2d", "lasso2d", "zoomIn2d", "zoomOut2d",
          "autoScale2d", "resetScale2d", "hoverClosestCartesian",
          "hoverCompareCartesian", "toggleSpikelines"
        ),
        toImageButtonOptions = list(format = "png", scale = 2)
      )
  }

  note_plot <- function(message, icon = "\U0001F990") {
    plotly::plot_ly(type = "scatter", mode = "markers") %>%
      plotly::layout(
        paper_bgcolor = "rgba(0,0,0,0)",
        plot_bgcolor = "rgba(0,0,0,0)",
        xaxis = list(visible = FALSE), yaxis = list(visible = FALSE),
        annotations = list(list(
          text = paste0(icon, "<br>", message), showarrow = FALSE,
          font = list(color = if (is_dark()) "#8db4ba" else DDL$muted,
                      size = 15), align = "center"
        ))
      ) %>%
      plotly::config(displayModeBar = FALSE)
  }

  dt <- function(data, page_length = 12L, escape = TRUE, search = FALSE) {
    # A table that fits on one page drops the pager and the "Showing 1 to n"
    # line; a longer one keeps both.
    paged <- NROW(data) > page_length
    # Long free-text columns (rank lists, definitions) get a readable width;
    # squeezed by the automatic layout they wrapped one word per line and
    # made every row of the network table about 190 px tall.
    # Short labels (site names, codes, dates and times) stay on one line.
    text_width <- vapply(data, function(x) {
      if (inherits(x, c("Date", "POSIXt"))) return(20L)
      if (!(is.character(x) || is.factor(x))) return(0L)
      w <- nchar(as.character(x))
      if (all(is.na(w))) 0L else as.integer(max(w, na.rm = TRUE))
    }, integer(1))
    long_text <- unname(which(text_width > 50L)) - 1L
    short_text <- unname(which(text_width > 0L & text_width <= 50L)) - 1L
    column_defs <- c(
      if (length(long_text)) list(list(targets = long_text, className = "dt-longtext")),
      if (length(short_text)) list(list(targets = short_text, className = "dt-nowrap"))
    )
    DT::datatable(
      data, rownames = FALSE, escape = escape, selection = "none",
      options = list(
        pageLength = page_length,
        scrollX = TRUE,
        autoWidth = TRUE,
        columnDefs = if (length(column_defs)) column_defs else list(),
        dom = paste0(if (isTRUE(search)) "f" else "", "t", if (paged) "ip" else ""),
        language = list(emptyTable = "No rows for this selection.")
      ),
      class = "compact stripe hover"
    )
  }

  # Pin-card HTML for www/pincards.js. Every data string is escaped here, so
  # callers pass raw values. Empty or NA lines are dropped per card; the
  # data-tag lets pincards.js pulse an existing card instead of duplicating it.
  pin_card <- function(tag, title, ...) {
    lines <- list(...)
    esc <- htmltools::htmlEscape
    vapply(seq_along(tag), function(i) {
      parts <- vapply(lines, function(x) {
        value <- as.character(x[[if (length(x) == 1L) 1L else i]])
        if (!length(value) || is.na(value)) "" else value
      }, character(1))
      parts <- parts[nzchar(parts)]
      paste0(
        "<span data-tag='", esc(tag[[i]], attribute = TRUE), "'></span>",
        "<b>", esc(title[[if (length(title) == 1L) 1L else i]]), "</b>",
        if (length(parts)) paste0(
          "<br/><span class='smt-pin-stats'>",
          paste(esc(parts), collapse = "<br/>"), "</span>"
        ) else ""
      )
    }, character(1))
  }

  # A chart's own width, steadied (from NEON-Small-Mammal-Tracker-App@58f93735
  # server.R, pull request 111). A chart that reads its width straight from
  # session$clientData is redrawn on every pixel of change, and each redraw
  # swaps the chart for the loading spinner; a scrollbar that comes and goes
  # moves the width by about 17 px and can keep that going. So a width is taken
  # once and replaced only when it moves by 24 px or more, and a hidden chart
  # (width 0) keeps its last width. These five charts change layout with their
  # width; every chart_width() id must be listed here.
  CHART_WIDTH_IDS <- c("overviewStatusPlot", "stratumDensityPlot",
                       "stratumCompositionPlot", "taxonSupportPlot",
                       "taxonCountPlot")
  chart_widths <- reactiveValues()
  for (id in CHART_WIDTH_IDS) local({
    key <- id; input_name <- paste0("output_", id, "_width")
    observe({
      x <- session$clientData[[input_name]]
      if (is.null(x) || !is.finite(x) || x <= 0) return()
      cur <- isolate(chart_widths[[key]])
      if (is.null(cur) || abs(x - cur) >= 24) chart_widths[[key]] <- x
    }, priority = 100)
  })
  chart_width <- function(id) chart_widths[[id]]

  rv <- reactiveValues(
    bundle = NULL, meta = NULL, opportunities = NULL, strata = NULL,
    taxa = NULL, label = NULL, site = NULL, pendingSite = NULL
  )
  carry_tab <- reactiveVal(NULL)
  recent_codes <- reactiveVal(character())

  # ---- site picker -------------------------------------------------------
  observe({
    choices <- inv_state_choices()
    selected <- if ("AZ" %in% choices) "AZ" else if (length(choices)) choices[[1L]] else NULL
    updateSelectInput(session, "stateSel", choices = choices, selected = selected)
  })

  observeEvent(input$stateSel, {
    choices <- inv_sites_in_state(input$stateSel)
    selected <- if (!is.null(rv$pendingSite) && rv$pendingSite %in% choices) {
      rv$pendingSite
    } else if (length(choices)) choices[[1L]] else NULL
    rv$pendingSite <- NULL
    updateSelectInput(session, "site", choices = choices, selected = selected)
  }, ignoreInit = FALSE)

  output$siteBio <- renderUI({
    req(input$site)
    bio <- site_bio(input$site)
    if (is.null(bio)) return(NULL)
    div(class = "site-bio", bs_icon("info-circle-fill"), span(bio))
  })

  output$siteCards <- renderUI({
    if (is.null(SITE_INDEX) || !nrow(site_table)) return(NULL)
    div(class = "site-cards", lapply(seq_len(nrow(site_table)), function(i) {
      row <- site_table[i, , drop = FALSE]
      # No inline JS: the delegated picker listener in www/app.js reads data-*.
      # tags$a escapes attribute values, so a quote in a site name is inert.
      tags$a(
        class = "site-card", href = "#",
        `data-site` = row$site,
        `data-label` = sprintf("%s · %s", row$site, row$name),
        div(class = "sc-emoji", "\U0001F990"),
        div(
          class = "sc-body",
          div(class = "sc-name", tags$b(row$site), sprintf(" · %s", row$name)),
          div(
            class = "sc-meta",
            sprintf(
              "%s · %s · %s opportunities · %s count-eligible",
              row$state, TYPE_LAB[row$type] %||% row$type,
              inv_value(row$n_opportunities), inv_value(row$n_count_samples)
            )
          )
        )
      )
    }))
  })

  shinyjs::hide("mainTabsWrap")

  # push = TRUE adds a browser-history entry (a user picked a site), so Back
  # returns to the picker; startup restore and Back/Forward replay use replace.
  ingest <- function(bundle, label, push = FALSE) {
    checked <- inv_validate_bundle(bundle)
    if (!isTRUE(checked)) {
      session$sendCustomMessage("loadDone", list())
      showNotification(
        paste("The site bundle did not pass the Pass-9 contract:",
              inv_contract_reason(checked)),
        type = "error", duration = 14
      )
      return(invisible(FALSE))
    }
    bundle$meta$name <- site_name(bundle$meta$site)
    rv$bundle <- bundle
    rv$meta <- bundle$meta
    rv$opportunities <- bundle$opportunities
    rv$strata <- bundle$event_strata
    rv$taxa <- bundle$taxon_strata
    rv$label <- label
    rv$site <- bundle$meta$site

    shinyjs::show("mainTabsWrap")
    shinyjs::hide("splash")
    landing <- carry_tab()
    if (is.null(landing) || !nzchar(landing)) landing <- "overview"
    carry_tab(NULL)
    nav_select("tabs", landing)

    updateQueryString(
      paste0("?site=", utils::URLencode(rv$site, reserved = TRUE)),
      mode = if (isTRUE(push)) "push" else "replace"
    )
    session$sendCustomMessage("invSaveSite", list(site = rv$site))
    # nav_select() above waits for the end of this flush, but a custom message
    # goes out at once. Sent here, "ready" reached the browser before the tab
    # switch and the hero, and a tab chosen in that moment was switched back
    # when the flush landed. So the count-up and the ready message go after the
    # flush (the browser handles messages in order): by "ready", the landing
    # tab and the hero are applied. ok = TRUE marks a load that opened a site:
    # only then does the browser move focus to the hero band (refused loads
    # above send loadDone without it).
    session$onFlushed(function() {
      session$sendCustomMessage("countUp", list())
      session$sendCustomMessage("loadDone", list(ok = TRUE))
    }, once = TRUE)
    invisible(TRUE)
  }

  load_site <- function(site, push = FALSE) {
    if (is.null(site) || !length(site) || !nzchar(site)) {
      session$sendCustomMessage("loadDone", list())
      return(invisible())
    }
    bundle <- load_site_bundle(site)
    if (is.null(bundle)) {
      session$sendCustomMessage("loadDone", list())
      showNotification(
        "That site does not have a reviewed Pass-9 bundle.",
        type = "error", duration = 12
      )
      return(invisible())
    }
    row <- site_table[site_table$site == site, , drop = FALSE]
    if (nrow(row) && !is.na(row$state) && !identical(input$stateSel, row$state)) {
      rv$pendingSite <- site
      updateSelectInput(session, "stateSel", selected = row$state)
    } else if (nrow(row)) {
      updateSelectInput(session, "site", selected = site)
    }
    ingest(bundle, sprintf("%s · %s", site, if (nrow(row)) row$name else site),
           push = push)
  }

  observeEvent(input$loadBtn, load_site(input$site, push = TRUE))
  observeEvent(input$siteExplore, {
    removeModal()
    load_site(input$siteExplore, push = TRUE)
  })
  observeEvent(input$recentPick, load_site(input$recentPick, push = TRUE))

  # Return to the picker. update_url = FALSE when the browser already moved
  # (a Back press), so the history stack is left alone.
  show_picker <- function(update_url = TRUE) {
    carry_tab(input$tabs)
    rv$bundle <- NULL
    rv$meta <- NULL
    rv$opportunities <- NULL
    rv$strata <- NULL
    rv$taxa <- NULL
    rv$label <- NULL
    rv$site <- NULL
    shinyjs::hide("mainTabsWrap")
    shinyjs::show("splash")
    if (isTRUE(update_url)) updateQueryString("?", mode = "push")
    session$sendCustomMessage("kickMaps", list())
  }
  observeEvent(input$changeSite, show_picker(update_url = TRUE))

  valid_site <- function(code) {
    !is.null(code) && length(code) == 1L && nzchar(code) && code %in% site_table$site
  }
  observeEvent(input$invLastSite, once = TRUE, ignoreNULL = FALSE, {
    query <- tryCatch(
      parseQueryString(session$clientData$url_search %||% ""),
      error = function(e) list()
    )
    asked <- query$site %||% ""
    if (length(asked) == 1L && nzchar(asked) && !valid_site(asked)) {
      # An unknown ?site= code: say so, clear the URL, and stay on the picker
      # rather than silently opening the remembered site instead.
      shown <- substr(gsub("[^A-Za-z0-9]", "", asked), 1L, 8L)
      showNotification(
        sprintf("No aquatic site named %s. Pick one on the map.",
                if (nzchar(shown)) shown else "that"),
        type = "warning", duration = 10
      )
      updateQueryString("?", mode = "replace")
      return(invisible())
    }
    target <- if (valid_site(asked)) asked else {
      saved <- input$invLastSite %||% ""
      if (valid_site(saved)) saved else NULL
    }
    if (is.null(target)) return(invisible())
    session$sendCustomMessage("smtLoadStart", list(label = paste0(target, " · loading…")))
    load_site(target)
  })

  # Browser Back/Forward: www/app.js reports the ?site= code after popstate.
  observeEvent(input$navSite, {
    code <- input$navSite %||% ""
    if (valid_site(code)) {
      if (!identical(code, rv$site)) {
        session$sendCustomMessage("smtLoadStart",
                                  list(label = paste0(code, " · loading…")))
        load_site(code, push = FALSE)
      }
    } else if (!is.null(rv$site)) {
      show_picker(update_url = FALSE)
    }
  })

  # "About this site" from a map popup: a facts dialog with its own Explore.
  observeEvent(input$siteInfo, {
    code <- input$siteInfo %||% ""
    if (!valid_site(code)) return(invisible())
    row <- site_table[site_table$site == code, , drop = FALSE][1L, , drop = FALSE]
    label <- sprintf("%s · %s", code, row$name)
    dates <- if (!is.na(row$collectDate_min) && !is.na(row$collectDate_max)) {
      sprintf("%s to %s", row$collectDate_min, row$collectDate_max)
    } else "Unavailable"
    lookup <- function(table, key) {
      out <- unname(table[key])
      if (!length(out) || is.na(out)) key else out
    }
    facts <- list(
      "State" = lookup(state_names, row$state),
      "NEON domain" = row$domain,
      "Water type" = lookup(TYPE_LAB, row$type),
      "Field opportunities" = inv_value(row$n_opportunities),
      "Count-eligible samples" = inv_value(row$n_count_samples),
      "Collection events" = inv_value(row$n_events),
      "Exact strata" = inv_value(row$n_strata),
      "Collection dates" = dates
    )
    bio <- site_bio(code)
    showModal(modalDialog(
      title = label,
      easyClose = TRUE,
      tags$table(
        class = "table table-sm site-facts",
        tags$tbody(lapply(names(facts), function(k) {
          v <- facts[[k]]
          tags$tr(tags$th(scope = "row", k),
                  tags$td(if (is.null(v) || !length(v) || is.na(v)) "Unavailable" else v))
        }))
      ),
      if (!is.null(bio)) p(class = "site-facts-bio", bio),
      footer = tagList(
        tags$button(
          type = "button", class = "btn btn-primary picker-explore",
          `data-site` = code, `data-label` = label, "Explore this site"
        ),
        modalButton("Close")
      )
    ))
  })

  observeEvent(input$invRecents, ignoreNULL = FALSE, {
    raw <- input$invRecents %||% ""
    codes <- trimws(unlist(strsplit(raw, ",", fixed = TRUE)))
    codes <- unique(codes[nzchar(codes) & codes %in% site_table$site])
    recent_codes(head(codes, 4L))
  })

  output$recentsStrip <- renderUI({
    codes <- recent_codes()
    if (!length(codes)) return(NULL)
    div(
      class = "recents-strip",
      tags$span(class = "recents-lab", bs_icon("clock-history"),
                " Recently viewed:"),
      lapply(codes, function(code) {
        row <- site_table[site_table$site == code, , drop = FALSE]
        name <- if (nrow(row)) row$name else code
        tags$a(
          href = "#", class = "recent-chip", title = name,
          `data-site` = code, `data-label` = sprintf("%s · %s", code, name),
          code
        )
      })
    )
  })

  observeEvent(input$help, {
    showModal(modalDialog(
      title = tagList(bs_icon("layers"), " How to read My Little Inverts"),
      easyClose = TRUE,
      tags$ol(
        tags$li(tags$b("Start with opportunities."),
                " A field row stays visible even when collection or processing did not yield a quantitative record."),
        tags$li(tags$b("Keep the exact stratum."),
                " Compare events only after fixing water type, habitat, and sampler."),
        tags$li(tags$b("Read each denominator."),
                " Count, density, composition, and taxon support can use different eligible sample sets."),
        tags$li(tags$b("Treat EPT descriptively."),
                " Unknown-order counts remain in the composition denominator; no condition class is inferred."),
        tags$li(tags$b("Keep missing distinct from zero."),
                paste(
                  " If a usable laboratory total is reported as zero, it receives the reported-zero support flag.",
                  "That flag can overlap an area- or density-unavailable primary status."
                ))
      ),
      footer = modalButton("Got it")
    ))
  })

  # ---- how this site was sampled ------------------------------------------
  # One dialog, reached from every effort-sensitive chart: the effort spent at
  # this site each year (measured from the ledger) and its dated notes from
  # R/sampling_notes.R.
  site_notes <- reactive({
    req(rv$bundle, rv$site)
    sampling_notes_for(rv$site, rv$bundle)
  })

  show_sampling_modal <- function() {
    req(rv$bundle, rv$site)
    effort <- sampling_effort_by_year(rv$opportunities)
    notes <- site_notes()
    showModal(modalDialog(
      title = sprintf("How %s was sampled", rv$site),
      easyClose = TRUE, size = "l",
      p(class = "sampling-intro", paste(
        "Effort at this site each year, counted from the field records in this",
        "release. A bout is one collection visit. Planned samples are the ones",
        "the design called for, missed ones were not taken, and counted ones have",
        "a usable laboratory count. Special collections outside the bout design (grab,",
        "bryozoan or macroalgae samples) are left out."
      )),
      div(
        class = "sampling-effort-wrap",
        tags$table(
          class = "table table-sm sampling-effort",
          tags$thead(tags$tr(lapply(names(effort), function(x) {
            tags$th(scope = "col", x)
          }))),
          tags$tbody(lapply(seq_len(nrow(effort)), function(i) {
            tags$tr(lapply(names(effort), function(column) {
              value <- effort[[column]][[i]]
              if (identical(column, "Year")) tags$th(scope = "row", value) else
                tags$td(inv_value(value))
            }))
          }))
        )
      ),
      h5(class = "sampling-notes-title", "What changed, and when"),
      tags$ul(
        class = "sampling-notes",
        lapply(seq_len(nrow(notes)), function(i) {
          tags$li(
            tags$b(paste0(notes$label[[i]], ".")),
            tags$span(paste0(" ", notes$text[[i]], " ")),
            tags$a(href = notes$source_url[[i]], target = "_blank",
                   rel = "noopener", class = "sampling-source",
                   notes$source_label[[i]])
          )
        })
      ),
      footer = tagList(
        downloadLink("samplingNotesCsv",
                     tagList(bs_icon("file-earmark-spreadsheet"),
                             " these notes (CSV)"),
                     class = "sampling-notes-csv"),
        modalButton("Close")
      )
    ))
  }
  for (link_id in c("howSampledTimeline", "howSampledDensity",
                    "howSampledComposition", "howSampledTaxa")) {
    local({
      id <- link_id
      observeEvent(input[[id]], show_sampling_modal(), ignoreInit = TRUE)
    })
  }
  output$samplingNotesCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "sampling-notes"),
    content = function(file) {
      notes <- site_notes()
      notes$start <- format(notes$start, "%Y-%m-%d")
      notes$end <- format(notes$end, "%Y-%m-%d")
      write.csv(notes, file, row.names = FALSE, na = "")
    }
  )

  observeEvent(input$goStrata, nav_select("tabs", "strata"))
  observeEvent(input$goTaxa, nav_select("tabs", "taxa"))
  observeEvent(input$goNetwork, nav_select("tabs", "network"))
  observeEvent(input$goQA, nav_select("tabs", "qa"))

  # ---- hero and overview -------------------------------------------------
  output$heroStats <- renderUI({
    meta <- rv$meta
    if (is.null(meta)) return(NULL)
    # `years` joins the label ("taxa recorded, 2014 to 2024"); `note` puts the
    # tile's caveat one tap away instead of on the tile.
    hero <- function(value, label, icon, tone = "navy", years = NULL,
                     note = NULL) {
      value <- num(value)
      missing <- length(value) != 1L || !is.finite(value)
      shown <- if (length(years) == 1L && !is.na(years)) {
        paste0(label, ", ", years)
      } else label
      div(
        class = paste0("hero-stat hero-", tone,
                       if (missing) " hero-grayed" else ""),
        div(class = "hs-icon", bs_icon(icon)),
        div(
          if (missing) div(class = "hs-v", "n/a") else
            div(class = "hs-v count-up", `data-target` = value, "0"),
          # The info dot sits beside .hs-l, not inside it, so the label's
          # text is the label alone (the post-deploy probe reads it).
          if (is.null(note)) div(class = "hs-l", shown) else
            div(class = "hs-lrow", div(class = "hs-l", shown),
                info_pop(shown, p(note), placement = "bottom"))
        )
      )
    }
    taxa_years <- inv_taxa_recorded_years(rv$taxa, rv$strata)
    div(
      class = "hero-band",
      div(
        class = "hero-title", bs_icon("water"), tags$b(rv$label),
        actionLink("changeSite", tagList(bs_icon("arrow-left-circle"),
                                         " change site"),
                   class = "hero-change"),
        downloadLink("reportPdf", tagList(bs_icon("file-earmark-pdf"),
                                           " field-first report"),
                     class = "hero-report"),
        downloadLink("reportCsv", tagList(bs_icon("file-earmark-spreadsheet"),
                                           " site summary"),
                     class = "hero-report")
      ),
      div(
        class = "hero-grid",
        hero(meta$n_opportunities, "field opportunities", "clipboard-data"),
        hero(meta$n_count_samples, "count-eligible", "check2-square", "terra"),
        hero(meta$n_density_samples, "density-eligible", "rulers", "pine"),
        hero(meta$n_taxa_recorded, "taxa recorded", "bug-fill", "gold",
             years = taxa_years, note = inv_taxa_recorded_sentence(taxa_years)),
        hero(meta$n_events, "collection events", "calendar3")
      )
    )
  })

  output$overviewStatusPlot <- renderPlotly({
    req(rv$opportunities)
    ledger <- inv_status_ledger(rv$opportunities)
    # Colour is keyed by record_status, never by row position.
    colors <- INV_STATUS_META$color[
      match(ledger$record_status, INV_STATUS_META$record_status)
    ]
    width <- chart_width("overviewStatusPlot")
    narrow <- is.numeric(width) && length(width) == 1L && width < 500
    ledger$card <- pin_card(
      paste0("status-", ledger$record_status), ledger$label,
      sprintf("%s field opportunities", vapply(ledger$n, inv_value, character(1))),
      ledger$meaning
    )
    # On phones, wrap long status names so the axis margin stays near 130 px
    # (plotly's automargin would otherwise widen it to fit one-line labels).
    labels <- if (narrow) vapply(ledger$label, function(x) {
      paste(strwrap(x, width = 20L), collapse = "<br>")
    }, character(1), USE.NAMES = FALSE) else ledger$label
    ledger$label <- factor(labels, levels = rev(labels))
    plotly::plot_ly(
      ledger, x = ~n, y = ~label, type = "bar", orientation = "h",
      marker = list(color = colors),
      text = ~meaning, textposition = "none", customdata = ~card,
      hovertemplate = paste0(
        "%{y}<br><b>%{x}</b> opportunities<br>",
        "%{text}<extra></extra>"
      )
    ) %>%
      plotly_theme(legend = FALSE, left = if (narrow) 130L else 190L) %>%
      plotly::layout(
        xaxis = if (narrow) list(title = "Opportunities", rangemode = "tozero",
                                 tickangle = 0, nticks = 4) else
          list(title = "Field opportunities", rangemode = "tozero"),
        yaxis = if (narrow) list(title = "", tickfont = list(size = 10)) else
          list(title = ""),
        showlegend = FALSE
      )
  })

  overview_timeline <- reactive({
    req(rv$opportunities)
    opportunities <- rv$opportunities
    dates <- suppressWarnings(as.Date(substr(as.character(opportunities$collectDate),
                                             1L, 10L)))
    year <- ifelse(is.na(dates), "Date unavailable", format(dates, "%Y"))
    out <- aggregate(
      rep(1L, nrow(opportunities)),
      list(year = year, record_status = opportunities$record_status),
      sum
    )
    names(out)[[3L]] <- "n"
    out$label <- factor(
      INV_STATUS_META$label[match(out$record_status, INV_STATUS_META$record_status)],
      levels = INV_STATUS_META$label
    )
    out$card <- pin_card(
      paste0("timeline-", out$year, "-", out$record_status),
      out$year, as.character(out$label),
      sprintf("%s field opportunities", vapply(out$n, inv_value, character(1)))
    )
    out
  })

  output$overviewTimeline <- renderPlotly({
    timeline <- overview_timeline()
    plotly::plot_ly(
      timeline, x = ~year, y = ~n, color = ~label, type = "bar",
      # One colour per status everywhere, matched by label name.
      colors = stats::setNames(INV_STATUS_META$color, INV_STATUS_META$label),
      customdata = ~card,
      hovertemplate = "%{x}<br>%{fullData.name}: %{y}<extra></extra>"
    ) %>%
      plotly_theme() %>%
      plotly::layout(
        barmode = "stack", xaxis = list(title = "Collection year"),
        yaxis = list(title = "Field opportunities", rangemode = "tozero")
      )
  })

  output$overviewTimelineNote <- renderUI({
    req(rv$opportunities)
    missing_date <- sum(is.na(suppressWarnings(as.Date(substr(
      as.character(rv$opportunities$collectDate), 1L, 10L
    )))))
    div(
      class = "denominator-note compact-note", bs_icon("info-circle"),
      tags$span(if (missing_date > 0L) sprintf(
        "%s opportunities are shown. %s have no usable collection date and remain in a separate category. ",
        inv_value(nrow(rv$opportunities)), inv_value(missing_date)
      ) else sprintf(
        "All %s opportunities are shown; every one has a usable collection date. ",
        inv_value(nrow(rv$opportunities))
      ), sampled_link("howSampledTimeline"))
    )
  })

  output$siteNarrative <- renderUI({
    req(rv$meta, rv$opportunities)
    processing <- inv_processing_count_counts(rv$opportunities)
    rank_text <- rv$meta$taxonomic_ranks %||% "rank unavailable"
    tags$ul(
      class = "insight-list field-first-story",
      tags$li(HTML(sprintf(
        "NEON recorded <b>%s field opportunities</b> at this site across <b>%s events</b> (%s).",
        inv_value(rv$meta$n_opportunities), inv_value(rv$meta$n_events),
        inv_year_label(rv$meta)
      ))),
      tags$li(HTML(sprintf(
        "<b>%s</b> samples meet the count denominator; <b>%s</b> also have usable benthic area for density.",
        inv_value(rv$meta$n_count_samples), inv_value(rv$meta$n_density_samples)
      ))),
      tags$li(HTML(sprintf(
        "<b>%s</b> practical field opportunities have a per-sample processing record but no taxonomy outcome; <b>%s</b> count-eligible samples are explicitly reported as zero.",
        inv_value(processing[["processed_no_taxonomy"]]),
        inv_value(rv$meta$n_reported_zero_count)
      ))),
      tags$li(HTML(sprintf(
        "<b>%s</b> opportunities lack one or more exact-stratum fields and remain visible outside quantitative event strata; sampling-practicality and collection-method flags remain available separately from primary status.",
        inv_value(rv$meta$n_unstratifiable)
      ))),
      tags$li(HTML(sprintf(
        paste(
          "%s the record contains <b>%s taxa recorded</b>, pooled over all habitats and samplers at mixed identification ranks, so a family can appear beside its own genera.",
          "The count grows with the number of samples and years, so it is not richness. Ranks present: %s."
        ),
        local({
          span <- inv_taxa_recorded_years(rv$taxa, rv$strata)
          if (is.na(span)) "Across all years" else
            paste("From", htmltools::htmlEscape(span))
        }),
        inv_value(rv$meta$n_taxa_recorded), htmltools::htmlEscape(rank_text)
      ))),
      tags$li(paste(
        "EPT summaries describe recorded mayfly, stonefly, and caddisfly composition.",
        "They are not a site condition classification, and unknown-order counts stay in the denominator."
      ))
    )
  })

  # ---- exact-stratum selectors ------------------------------------------
  # Each selector opens on the choice whose water type + habitat + sampler
  # family was sampled at the most events (ties alphabetical), so a site opens
  # on its best-supported series: SYCA used to open on pool + core, 3 events,
  # beside riffle + surber with 15.
  richest_choice <- function(part, column) {
    if (is.null(part) || !nrow(part)) return(NULL)
    family <- paste(part$aquaticSiteType, part$habitatType, part$samplerType,
                    sep = "\x1f")
    events <- tapply(as.character(part$eventID), family,
                     function(x) length(unique(x)))
    value <- as.character(part[[column]])[match(names(events), family)]
    best <- tapply(as.numeric(events), value, max)
    choices <- sort(names(best))
    choices[[which.max(best[choices])]]
  }

  # ---- The site's stated climate driver (R/climate.R) -------------------------
  # The driver comes from the site's climate setting through the stated table
  # (data/driver_priors.csv), never from a search for the best correlation. The
  # response is one of this app's yearly numbers (data/annual_signals.rds): one
  # water type, habitat and sampler per site, each bout set against the site's
  # usual for its bout season, thin years left out. It is the series the Atlas
  # reads. The weather is Daymet at the site's own coordinates.
  clim_signal <- reactive({
    r <- input$climResponse
    if (is.null(r) || !r %in% names(INV_SIGNALS_CARD_WORDS)) "inv_density" else r
  })
  clim_feed <- reactive({
    s <- rv$site
    if (is.null(s) || is.null(CLIM_FEED)) return(NULL)
    f <- CLIM_FEED[CLIM_FEED$site == s & CLIM_FEED$signal == clim_signal(), , drop = FALSE]
    f[order(f$year), , drop = FALSE]
  })
  clim_test <- reactive({
    s <- rv$site
    if (is.null(s) || is.null(CLIM) || is.null(CLIM_FEED)) return(NULL)
    month <- if (is.null(CLIM_SURVEY_MONTH)) NA_integer_ else unname(CLIM_SURVEY_MONTH[s])
    tryCatch(climate_driver_test(CLIM, s, clim_signal(),
                                 inv_signal_series(CLIM_FEED, s, clim_signal()),
                                 explore = CLIM_EXPLORE, survey_month = month),
             error = function(e) NULL)
  })
  clim_lines <- reactive({
    w <- INV_SIGNALS_CARD_WORDS[[clim_signal()]]
    climate_card_lines(clim_test(), w[["noun"]], w[["plural"]])
  })

  # The card shell, with its switch, is static in ui.R; this shows it and sets
  # the rail colour from the evidence tier.
  observe({
    ln <- clim_lines()
    shinyjs::toggle("climateCard", condition = !is.null(ln))
    rail <- switch(ln$tier %||% "none", supported = "rail-strong", suggestive = "rail-mod", "rail-weak")
    for (k in c("rail-strong", "rail-mod", "rail-weak"))
      shinyjs::toggleClass("climateCard", k, condition = identical(k, rail))
  })

  output$climateDriver <- renderUI({
    ln <- clim_lines()
    if (is.null(ln)) return(NULL)
    line <- function(cls, x) if (!is.null(x) && length(x) == 1L && !is.na(x) && nzchar(x))
      div(class = paste("ec-clim-line", cls), climate_nbsp(x))
    tagList(
      line("ec-clim-setting", ln$setting),
      line("ec-clim-driver", ln$driver),
      line("ec-clim-caveat", ln$caveat),
      line("ec-clim-caveat", ln$note),
      line("ec-clim-caveat", ln$pixel_caveat),
      div(class = "ec-clim-more",
          actionLink("climDetail", "Why this driver, and the years behind it")))
  })

  # the driver and the yearly number paired by year, for the scatter and the context line
  # Thin years with a value are paired too, so the scatter can draw them apart.
  clim_pairs <- reactive({
    t <- clim_test(); s <- rv$site; f <- clim_feed()
    if (is.null(t) || is.null(t$links) || is.null(s)) return(NULL)
    L <- t$links[t$links$role == "lead", , drop = FALSE]
    if (!nrow(L)) return(NULL)
    series <- climate_driver_series(CLIM, s, L$driver[1])
    m <- climate_pairs(series, inv_signal_series(CLIM_FEED, s, clim_signal()), L$lag[1])
    if (is.null(m) || !nrow(m)) return(NULL)
    thin_y <- if (is.null(f)) NULL else f[f$thin %in% TRUE & is.finite(f$value), c("year", "value"), drop = FALSE]
    thin <- if (!is.null(thin_y) && nrow(thin_y)) climate_pairs(series, thin_y, L$lag[1]) else NULL
    list(m = m, thin = thin, L = L[1, ], unit = climate_driver_words(CLIM, s, L$driver[1])$unit)
  })

  clim_axis <- function(signal) if (identical(signal, "inv_density"))
    list(title = "Collection density vs usual (log10)", hover = "collection density: %{y:+.2f} log10")
    else list(title = "EPT share vs usual (points)", hover = "EPT share: %{y:+.1f} points")

  output$climScatter <- renderPlotly({
    cp <- clim_pairs()
    if (is.null(cp)) return(note_plot("No paired years yet", "\U0001F326"))
    m <- cp$m; L <- cp$L; ax <- clim_axis(clim_signal())
    thin <- cp$thin; n_thin <- if (is.null(thin)) 0L else nrow(thin)
    # close points put their years on different sides, tested and thin years together
    pos <- label_positions(c(m$x, if (n_thin) thin$x), c(m$y, if (n_thin) thin$y))
    m$pos <- pos[seq_len(nrow(m))]
    hover <- paste0("<br>", L$label, ": %{x:.0f} ", cp$unit, "<br>", ax$hover, "<extra></extra>")
    p <- plotly::plot_ly(m, x = ~x, y = ~y, type = "scatter", mode = "markers+text", text = ~response_year,
                 textposition = ~pos, textfont = list(size = 11), cliponaxis = FALSE,
                 marker = list(size = 9, color = DDL$teal),
                 hovertemplate = paste0("%{text}", hover))
    if (n_thin) {
      thin$pos <- pos[nrow(m) + seq_len(n_thin)]
      p <- plotly::add_trace(p, data = thin, x = ~x, y = ~y, type = "scatter", mode = "markers+text",
                             text = ~response_year, textposition = ~pos, cliponaxis = FALSE, inherit = FALSE,
                             textfont = list(size = 11, color = DDL$muted),
                             marker = list(size = 9, symbol = "circle-open", color = DDL$muted,
                                           line = list(width = 1.5)),
                             hovertemplate = paste0("%{text}, thin: left out of the test", hover))
    }
    if (nrow(m) >= 6 && is.finite(L$r)) {
      fit <- stats::lm(y ~ x, data = m); xs <- range(m$x)
      p <- plotly::add_lines(p, x = xs, y = as.numeric(stats::predict(fit, data.frame(x = xs))), inherit = FALSE,
                     line = list(color = DDL$muted, dash = "dash", width = 1.5), hoverinfo = "skip")
    }
    plotly_theme(p, legend = FALSE) %>%
      plotly::layout(margin = list(t = 18, r = 12),
                     xaxis = list(title = sprintf("%s, %s", L$label, cp$unit), zeroline = FALSE),
                     yaxis = list(title = ax$title, zeroline = TRUE)) %>%
      plotly::config(displayModeBar = FALSE)
  })

  observeEvent(input$climDetail, {
    t <- clim_test(); ln <- clim_lines(); f <- clim_feed(); s <- rv$site
    if (is.null(t) || is.null(ln) || is.null(s)) return()
    signal <- clim_signal()
    pri <- t$priors; lead <- pri[pri$tier == "lead", , drop = FALSE]
    why_row <- if (nrow(lead)) lead[1, ] else if (!is.null(t$none)) as.data.frame(t$none, stringsAsFactors = FALSE) else NULL
    src <- if (!is.null(why_row) && nzchar(why_row$source_label %||% "")) {
      word <- if (identical(why_row$basis, "published study")) "Source: " else "Related: "
      lab <- htmltools::htmlEscape(why_row$source_label)
      HTML(paste0(word, if (nzchar(why_row$source_url %||% ""))
        sprintf("<a href='%s' target='_blank' rel='noopener'>%s</a>",
                htmltools::htmlEscape(why_row$source_url, attribute = TRUE), lab)
        else lab, "."))
    }
    cp <- clim_pairs()
    pairs_word <- if (!is.null(cp) && cp$L$lag != 0L) "year-pairs" else "years"
    context <- if (!is.null(cp)) {
      m <- cp$m; yrs <- m$response_year - cp$L$lag
      pick <- unique(c(yrs[which.min(m$x)], yrs[which.max(m$x)]))
      words <- vapply(pick, function(yr) sprintf("%d: %s", yr,
        climate_rank_words(CLIM, s, cp$L$driver, yr) %||% ""), "")
      tags$p(class = "clim-context", climate_nbsp(paste0(paste(words, collapse = "; "), ".")))
    }
    links <- t$links
    tab <- if (!is.null(links) && nrow(links)) {
      fmt_r <- function(r) ifelse(is.finite(r), sub("^-", "\u2212", sprintf("%+.2f", r)), "")
      # p with the card's digits (climate_card_lines()): three under 0.1, else two.
      fmt_p <- function(p) ifelse(!is.finite(p), "", ifelse(p < 0.001, "under 0.001",
        ifelse(p < 0.1, formatC(p, format = "f", digits = 3), formatC(p, format = "f", digits = 2))))
      role <- c(lead = "Expected main driver", second = "Second stated driver", explore = "Also tried")[links$role]
      tags$table(class = "table table-sm clim-table",
        tags$thead(tags$tr(tags$th("Driver"), tags$th("Role"), tags$th("Lag, years"), tags$th("Pairs"),
                           tags$th("r"), tags$th("Corrected p"))),
        tags$tbody(lapply(seq_len(nrow(links)), function(i) tags$tr(
          tags$td(links$label[i]), tags$td(unname(role[i])), tags$td(links$lag[i]), tags$td(links$n[i]),
          tags$td(if (links$n[i] >= 6) fmt_r(links$r[i]) else ""),
          tags$td(if (links$n[i] >= 6) fmt_p(links$p_adj[i]) else "")))))
    }
    stratum <- if (!is.null(f) && nrow(f)) inv_signal_note_parts(f$note[1])$stratum else NULL
    what <- if (!is.null(stratum)) tags$p(class = "clim-note", tags$b("The yearly number. "),
      paste0(unname(INV_SIGNALS_TEXT[[signal]]), " At this site that is ",
             inv_signal_stratum_words(stratum), ". ",
             "Each bout's season is set from its collection date. ",
             "The number is compared only within this site."))
    left <- inv_signal_left_out(f)
    showModal(modalDialog(
      title = HTML(sprintf("This site's climate driver <span class='si-code'>(%s)</span>",
                           htmltools::htmlEscape(s))),
      easyClose = TRUE, size = "l", footer = modalButton("Close"),
      tags$p(tags$b(climate_nbsp(ln$setting))),
      if (!is.null(why_row)) tags$p(tags$b("Why this driver. "), paste0(sub("\\.$", "", why_row$reason), ". "), src),
      what,
      if (!is.null(cp)) tagList(
        plotlyOutput("climScatter", height = "320px"),
        tags$p(class = "clim-note",
          if (nrow(cp$m) < 6) sprintf("%d usable %s so far. Six are needed before a direction or a correlation is shown.",
                                      nrow(cp$m), pairs_word)
          else if (cp$L$lag == 1L) "Each point is one year at this site, labelled with that year and set against the season the year before. 0 is a usual year for this site. The dashed line is a straight-line fit."
          else "Each point is one year at this site. 0 is a usual year for this site. The dashed line is a straight-line fit.",
          if (!is.null(cp$thin) && nrow(cp$thin)) " Hollow points are thin years, drawn and left out of the test."),
        context),
      if (!is.null(tab)) tagList(
        tags$p(class = "clim-note", tags$b("Every driver tried on this card. "),
               "Only the expected main driver can be called supported; the others can say no more than suggestive. ",
               "The corrected p counts all of them."),
        div(class = "clim-table-wrap", tab)),
      if (nrow(left)) tagList(
        tags$p(class = "clim-note clim-left-head", tags$b("Years left out of the test.")),
        tags$ul(class = "clim-note clim-left",
                lapply(seq_len(nrow(left)), function(i) tags$li(tags$b(left$year[i]), " ", left$reason[i])))),
      tags$p(class = "clim-note", tags$b("Where the weather comes from. "),
        HTML(sprintf(paste0("Seasonal rain, snow and temperature are from <a href='%s' target='_blank' rel='noopener'>Daymet v4 R1</a>, ",
          "daily 1 km estimates at the site's coordinates for %d to %d."),
          htmltools::htmlEscape(CLIM$meta$doi, attribute = TRUE), CLIM$meta$years[1], CLIM$meta$years[2])))))
  })

  observeEvent(rv$strata, {
    strata <- rv$strata
    if (is.null(strata) || !nrow(strata)) return()
    choices <- sort(unique(as.character(strata$aquaticSiteType)))
    updateSelectInput(session, "stratumAquaticType", choices = choices,
                      selected = richest_choice(strata, "aquaticSiteType"))
    updateSelectizeInput(
      session, "taxonStratum", choices = inv_stratum_choices(strata),
      selected = as.character(strata$stratum_key[[1L]]), server = TRUE
    )
  })

  observeEvent(list(rv$strata, input$stratumAquaticType), {
    strata <- rv$strata
    if (is.null(strata) || !nrow(strata) || is.null(input$stratumAquaticType)) return()
    part <- strata[strata$aquaticSiteType == input$stratumAquaticType, , drop = FALSE]
    choices <- sort(unique(as.character(part$habitatType)))
    updateSelectInput(session, "stratumHabitat", choices = choices,
                      selected = richest_choice(part, "habitatType"))
  }, ignoreInit = TRUE)

  observeEvent(list(rv$strata, input$stratumAquaticType, input$stratumHabitat), {
    strata <- rv$strata
    if (is.null(strata) || !nrow(strata) || is.null(input$stratumAquaticType) ||
        is.null(input$stratumHabitat)) return()
    part <- strata[
      strata$aquaticSiteType == input$stratumAquaticType &
        strata$habitatType == input$stratumHabitat, , drop = FALSE
    ]
    choices <- sort(unique(as.character(part$samplerType)))
    updateSelectInput(session, "stratumSampler", choices = choices,
                      selected = richest_choice(part, "samplerType"))
  }, ignoreInit = TRUE)

  # NEON field dataQF per exact stratum, computed at runtime from the retained
  # field QC layer. Display only: a flag never removes a sample. Rows join on the
  # field-row identity, because sampleID is blank on most uncollected rows;
  # samplerType stays out of the key since the ledger says "(not recorded)" where
  # the verbatim layer is blank. "legacyData" (early paper forms) is a
  # record-keeping note: shown in the hover, never marked. The other values
  # describe the collection itself. A chart point counts flags only among the
  # samples behind that point (its own denominator).
  field_row_key <- function(d) {
    cols <- c("siteID", "eventID", "namedLocation", "sampleID", "sampleCode",
              "sampleNumber", "collectDate", "habitatType")
    do.call(paste, c(lapply(cols, function(k) {
      v <- d[[k]]
      if (is.null(v)) v <- rep(NA, nrow(d))
      ifelse(is.na(v), "<NA>", as.character(v))
    }), sep = "\x1f"))
  }
  stratum_field_flags <- reactive({
    req(rv$bundle, rv$opportunities)
    opportunities <- rv$opportunities
    field <- rv$bundle$qc$source_quality$field
    qf <- rep(NA_character_, nrow(opportunities))
    if (is.data.frame(field) && "dataQF" %in% names(field) && nrow(field)) {
      at <- match(field_row_key(opportunities), field_row_key(field))
      qf <- trimws(as.character(field$dataQF[at]))
      qf[!is.na(qf) & !nzchar(qf)] <- NA_character_
    }
    legacy <- !is.na(qf) & qf == "legacyData"
    marked <- !is.na(qf) & !legacy
    density <- opportunities$density_eligible %in% TRUE
    total <- num(opportunities$total_estimated_count)
    composition <- opportunities$count_eligible %in% TRUE & is.finite(total) &
      total > 0
    key <- as.character(opportunities$stratum_key)
    keys <- sort(unique(key[!is.na(key)]))
    if (!length(keys)) return(NULL)
    by_key <- split(seq_along(key), factor(key, levels = keys))
    values_of <- function(rows) {
      v <- sort(unique(qf[rows]))
      if (length(v)) paste(v, collapse = "; ") else ""
    }
    count_of <- function(flag, eligible) {
      vapply(by_key, function(i) sum(flag[i] & eligible[i]), integer(1))
    }
    values_for <- function(flag, eligible) {
      vapply(by_key, function(i) values_of(i[flag[i] & eligible[i]]), character(1))
    }
    any_row <- rep(TRUE, length(key))
    data.frame(
      stratum_key = keys,
      n_field_flagged = count_of(!is.na(qf), any_row),
      field_dataQF_values = values_for(!is.na(qf), any_row),
      density_flag_n = count_of(marked, density),
      density_flag_values = values_for(marked, density),
      density_legacy_n = count_of(legacy, density),
      composition_flag_n = count_of(marked, composition),
      composition_flag_values = values_for(marked, composition),
      composition_legacy_n = count_of(legacy, composition),
      stringsAsFactors = FALSE, row.names = NULL
    )
  })

  # A long hover sentence, escaped and broken into lines that stay inside the chart.
  hover_wrap <- function(x, width = 58L) vapply(as.character(x), function(s)
    paste(htmltools::htmlEscape(strwrap(s, width = width)), collapse = "<br>"),
    character(1), USE.NAMES = FALSE)

  # Hover and pin-card lines for NEON field flags at one chart's points.
  field_flag_lines <- function(flag_n, flag_values, legacy_n, denominator) {
    list(
      marked = ifelse(flag_n > 0L, sprintf(paste0(
        "NEON field flag on %d of %d samples in this point: \u201c%s\u201d. ",
        "Flagged samples are still included."), flag_n, denominator, flag_values), ""),
      legacy = ifelse(legacy_n > 0L, sprintf(paste0(
        "NEON record note on %d of %d samples: \u201clegacyData\u201d (entered on ",
        "early paper forms with fewer automatic checks; no specific problem is ",
        "reported)."), legacy_n, denominator), "")
    )
  }

  selected_strata <- reactive({
    req(rv$strata, input$stratumAquaticType, input$stratumHabitat,
        input$stratumSampler)
    out <- rv$strata[
      rv$strata$aquaticSiteType == input$stratumAquaticType &
        rv$strata$habitatType == input$stratumHabitat &
        rv$strata$samplerType == input$stratumSampler, , drop = FALSE
    ]
    flags <- stratum_field_flags()
    flag_row <- if (is.null(flags)) rep(NA_integer_, nrow(out)) else
      match(as.character(out$stratum_key), flags$stratum_key)
    take <- function(column, empty) {
      if (is.null(flags)) return(rep(empty, nrow(out)))
      v <- flags[[column]][flag_row]
      v[is.na(flag_row)] <- empty
      v
    }
    for (column in c("n_field_flagged", "density_flag_n", "density_legacy_n",
                     "composition_flag_n", "composition_legacy_n")) {
      out[[column]] <- as.integer(take(column, 0L))
    }
    for (column in c("field_dataQF_values", "density_flag_values",
                     "composition_flag_values")) {
      out[[column]] <- as.character(take(column, ""))
    }
    out$plot_date <- suppressWarnings(as.Date(out$collectDate_min))
    out[order(out$plot_date, out$eventID), , drop = FALSE]
  })

  output$stratumDenominators <- renderUI({
    strata <- selected_strata()
    swap <- inv_sampler_swap_sentence(rv$strata, input$stratumAquaticType,
                                      input$stratumHabitat)
    div(
      class = "denominator-grid",
      div(class = "denominator-card",
          tags$b(inv_value(sum(strata$n_opportunities))),
          span(" field opportunities")),
      div(class = "denominator-card",
          tags$b(inv_value(sum(strata$n_count_samples))),
          span(" count-eligible samples")),
      div(class = "denominator-card",
          tags$b(inv_value(sum(strata$n_composition_samples))),
          span(" positive-total composition samples")),
      div(class = "denominator-card",
          tags$b(inv_value(sum(strata$n_density_samples))),
          span(" density-eligible samples")),
      div(class = "denominator-explain",
          bs_icon("info-circle"),
          "Totals summarize the selected method family across events; plotted values remain one exact event-stratum per point."),
      if (!is.null(swap)) div(class = "denominator-explain sampler-swap",
                              bs_icon("info-circle"), swap)
    )
  })

  # ---- shared by the two stratum series -----------------------------------
  # A line stops at a bout this stratum has no point for, so 2019 is never
  # joined to 2021, and the dated notes from R/sampling_notes.R are drawn on
  # the time axis: a dashed line for a change, a light band for a gap.
  site_events <- reactive({
    req(rv$opportunities)
    inv_site_events(rv$opportunities)
  })
  streon_by_stratum <- reactive({
    req(rv$opportunities)
    inv_streon_by_stratum(rv$opportunities)
  })
  streon_text <- function(data) {
    counts <- streon_by_stratum()
    n <- if (length(counts)) unname(counts[as.character(data$stratum_key)]) else
      rep(NA_integer_, nrow(data))
    ifelse(!is.na(n) & n > 0L, sprintf(
      "%d of %d samples from the STREON reach, the downstream 500 m",
      as.integer(n), as.integer(num(data$n_opportunities))
    ), "")
  }
  with_series_breaks <- function(data) {
    breaks <- inv_series_break_dates(data$plot_date, data$eventID, site_events())
    inv_insert_series_breaks(data, breaks)
  }
  series_axis <- function(dates, output_id, margin_right = 30) {
    dates <- dates[!is.na(dates)]
    data_range <- range(dates)
    pad <- max(45, round(as.numeric(diff(data_range)) * 0.03))
    x_range <- c(data_range[[1L]] - pad, data_range[[2L]] + pad)
    width <- chart_width(output_id)
    marks <- inv_effort_marks(
      site_notes(), x_range, data_range = data_range,
      width_px = if (is.numeric(width) && length(width) == 1L) width else NA_real_,
      dark = is_dark(), margin_right = margin_right
    )
    marks$x_range <- format(x_range, "%Y-%m-%d")
    marks$headroom <- inv_marks_headroom(marks$rows)
    marks
  }

  output$stratumDensityPlot <- renderPlotly({
    strata <- selected_strata()
    keep <- is.finite(num(strata$mean_sample_density_m2)) & !is.na(strata$plot_date)
    if (!any(keep)) return(note_plot(
      "No density-eligible event strata for this water type, habitat, and sampler."
    ))
    data <- strata[keep, , drop = FALSE]
    n_density <- as.integer(num(data$n_density_samples))
    small_n <- !is.na(n_density) & n_density < 3L
    flagged <- data$density_flag_n > 0L
    flag_lines <- field_flag_lines(data$density_flag_n, data$density_flag_values,
                                   data$density_legacy_n, n_density)
    flag_text <- flag_lines$marked
    legacy_text <- flag_lines$legacy
    small_text <- ifelse(n_density %in% 1L, "one sample, no error bar",
                         ifelse(n_density %in% 2L,
                                "two samples, the error bar is unreliable", ""))
    streon <- streon_text(data)
    data$hover <- paste0(
      sprintf(
        paste0("%s<br>%s · %s · %s<br>",
               "mean %.1f /m² · n density = %d<br>",
               "n count = %d · n opportunities = %d"),
        data$eventID, data$aquaticSiteType, data$habitatType, data$samplerType,
        data$mean_sample_density_m2, data$n_density_samples,
        data$n_count_samples, data$n_opportunities
      ),
      ifelse(nzchar(small_text), paste0("<br>", small_text), ""),
      ifelse(nzchar(streon), paste0("<br>", streon), ""),
      ifelse(nzchar(flag_text), paste0("<br>", hover_wrap(flag_text)), ""),
      ifelse(nzchar(legacy_text), paste0("<br>", hover_wrap(legacy_text)), "")
    )
    se <- num(data$se_sample_density_m2)
    mean_density <- num(data$mean_sample_density_m2)
    data$card <- pin_card(
      paste0("density-", data$stratum_key), data$eventID,
      paste0("Date ", format(data$plot_date, "%Y-%m-%d")),
      ifelse(is.finite(se),
             sprintf("Mean density %.1f /m² (SE %.1f)", mean_density, se),
             sprintf("Mean density %.1f /m²", mean_density)),
      sprintf("n density = %d", n_density), small_text, streon, flag_text,
      legacy_text
    )
    data$marker_color <- ifelse(small_n, "#94a7ad", DDL$teal)
    data$marker_symbol <- ifelse(flagged, "diamond", "circle")
    data$marker_size <- ifelse(flagged, 12, 9)
    axis <- series_axis(data$plot_date, "stratumDensityPlot")
    data <- with_series_breaks(data)
    gap <- is.na(data$eventID)
    data$marker_color[gap] <- DDL$teal
    data$marker_symbol[gap] <- "circle"
    data$marker_size[gap] <- 9
    se <- num(data$se_sample_density_m2)
    top <- suppressWarnings(max(c(num(data$mean_sample_density_m2),
                                  num(data$mean_sample_density_m2) +
                                    ifelse(is.finite(se), se, 0)),
                                na.rm = TRUE))
    yaxis <- list(title = "Mean sample density (individuals / m²)",
                  rangemode = "tozero")
    if (axis$headroom > 0 && is.finite(top) && top > 0) {
      yaxis$range <- c(0, top * 1.04 / (1 - axis$headroom))
    }
    plotly::plot_ly(
      data, x = ~plot_date, y = ~mean_sample_density_m2,
      type = "scatter", mode = "lines+markers", text = ~hover,
      customdata = ~card,
      hovertemplate = "%{text}<extra></extra>",
      line = list(color = DDL$teal, width = 2),
      marker = list(color = data$marker_color,
                    symbol = data$marker_symbol,
                    size = data$marker_size,
                    line = list(color = "#ffffff", width = 1)),
      error_y = list(
        type = "data", array = se,
        visible = TRUE, color = DDL$muted, thickness = 1.2
      )
    ) %>%
      plotly_theme(legend = FALSE) %>%
      plotly::layout(
        xaxis = list(title = "Collection event date", range = axis$x_range),
        yaxis = yaxis,
        shapes = axis$shapes, annotations = axis$annotations,
        showlegend = FALSE
      )
  })

  output$stratumCompositionPlot <- renderPlotly({
    strata <- selected_strata()
    keep <- !is.na(strata$plot_date) &
      (is.finite(num(strata$mean_sample_pct_ept_of_all_estimated_count)) |
         is.finite(num(strata$mean_sample_pct_order_classified_estimated_count)))
    if (!any(keep)) return(note_plot(
      "No positive-total composition samples for this method family."
    ))
    data <- strata[keep, , drop = FALSE]
    n_composition <- as.integer(num(data$n_composition_samples))
    flagged <- data$composition_flag_n > 0L
    flag_lines <- field_flag_lines(data$composition_flag_n,
                                   data$composition_flag_values,
                                   data$composition_legacy_n, n_composition)
    flag_text <- flag_lines$marked
    legacy_text <- flag_lines$legacy
    n_label <- sprintf("composition n = %d", n_composition)
    streon <- streon_text(data)
    data$ept_hover <- paste0(
      n_label,
      ifelse(nzchar(streon), paste0("<br>", streon), ""),
      ifelse(nzchar(flag_text), paste0("<br>", hover_wrap(flag_text)), ""),
      ifelse(nzchar(legacy_text), paste0("<br>", hover_wrap(legacy_text)), "")
    )
    data$order_hover <- n_label
    ept <- num(data$mean_sample_pct_ept_of_all_estimated_count)
    ordered <- num(data$mean_sample_pct_order_classified_estimated_count)
    data$card <- pin_card(
      paste0("composition-", data$stratum_key), data$eventID,
      paste0("Date ", format(data$plot_date, "%Y-%m-%d")),
      ifelse(is.finite(ept), sprintf("EPT share %.1f%%", ept),
             "EPT share unavailable"),
      ifelse(is.finite(ordered), sprintf("Assigned to an order %.1f%%", ordered),
             "Assigned to an order: unavailable"),
      n_label, streon, flag_text, legacy_text
    )
    data$marker_symbol <- ifelse(flagged, "diamond", "circle")
    data$marker_size <- ifelse(flagged, 11, 7)
    # The legend sits above the plot, so this chart keeps the wider right margin.
    axis <- series_axis(data$plot_date, "stratumCompositionPlot", margin_right = 48)
    data <- with_series_breaks(data)
    gap <- is.na(data$eventID)
    data$marker_symbol[gap] <- "circle"
    data$marker_size[gap] <- 7
    yaxis <- list(title = "Mean sample share", ticksuffix = "%", range = c(0, 100))
    if (axis$headroom > 0) {
      yaxis$range <- c(0, 102 / (1 - axis$headroom))
      yaxis$tickvals <- c(0, 25, 50, 75, 100)
    }
    plotly::plot_ly(data, x = ~plot_date) %>%
      plotly::add_trace(
        y = ~mean_sample_pct_ept_of_all_estimated_count,
        type = "scatter", mode = "lines+markers",
        name = "EPT share", line = list(color = DDL$teal, width = 2.5),
        marker = list(color = DDL$teal,
                      symbol = data$marker_symbol,
                      size = data$marker_size,
                      line = list(color = "#ffffff", width = 1)),
        text = ~ept_hover, customdata = ~card,
        hovertemplate = paste0(
          "%{x|%Y-%m-%d}<br>EPT share %{y:.1f}%<br>",
          "%{text}<extra></extra>"
        )
      ) %>%
      plotly::add_lines(
        y = ~mean_sample_pct_order_classified_estimated_count,
        name = "Assigned to an order", line = list(color = DDL$gold, width = 2,
                                                     dash = "dot"),
        text = ~order_hover, customdata = ~card,
        hovertemplate = paste0(
          "%{x|%Y-%m-%d}<br>assigned to an order %{y:.1f}%<br>",
          "%{text}<extra></extra>"
        )
      ) %>%
      plotly_theme() %>%
      plotly::layout(
        xaxis = list(title = "Collection event date", range = axis$x_range),
        yaxis = yaxis,
        shapes = axis$shapes, annotations = axis$annotations
      )
  })

  strata_display <- reactive({
    data <- selected_strata()
    keep <- c(
      "eventID", "collectDate_min", "aquaticSiteType", "habitatType",
      "samplerType", "n_opportunities", "n_count_samples",
      "n_composition_samples", "n_density_samples", "n_reported_zero_count",
      "mean_sample_density_m2", "se_sample_density_m2",
      "mean_sample_taxa_observed", "mean_sample_ept_taxa_observed",
      "mean_sample_pct_ept_of_all_estimated_count",
      "mean_sample_pct_order_classified_estimated_count",
      "n_field_flagged", "field_dataQF_values"
    )
    out <- data[, keep, drop = FALSE]
    # Taxa per sample rises with the number of animals the lab identified. A
    # bundle written after the producer change carries that number; older
    # bundles do not, and the table works the same without it.
    identified <- inv_mean_identified_by_stratum(rv$opportunities)
    if (length(identified)) {
      out$mean_sample_individuals_identified <-
        unname(identified[as.character(data$stratum_key)])
    }
    out$streon_reach_samples <- {
      counts <- streon_by_stratum()
      n <- if (length(counts)) unname(counts[as.character(data$stratum_key)]) else
        rep(NA_integer_, nrow(data))
      as.integer(ifelse(is.na(n), 0L, n))
    }
    out$sampling_notes <- inv_notes_on_dates(site_notes(), data$collectDate_min)
    out
  })

  output$strataTable <- DT::renderDT(dt(strata_display(), page_length = 10L))
  output$strataCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "event-strata"),
    content = function(file) write.csv(strata_display(), file, row.names = FALSE,
                                       na = "")
  )

  # ---- taxon records -----------------------------------------------------
  selected_taxa <- reactive({
    req(rv$taxa, input$taxonStratum)
    inv_taxa_for_stratum(rv$taxa, input$taxonStratum)
  })

  output$taxonDenominators <- renderUI({
    taxa <- selected_taxa()
    stratum <- rv$strata[rv$strata$stratum_key == input$taxonStratum, , drop = FALSE]
    if (!nrow(stratum)) return(div(class = "denominator-note",
                                   tags$span("Stratum unavailable.")))
    order_support <- stratum$mean_sample_pct_order_classified_estimated_count[[1L]]
    div(
      class = "denominator-note taxon-boundary", bs_icon("info-circle-fill"),
      tags$span(HTML(sprintf(
        paste0(
          "<b>%s</b> taxon rows · support denominator <b>%s count-eligible samples</b> · ",
          "density denominator <b>%s samples with usable area</b> · ",
          "mean share assigned to an order <b>%s</b>. ",
          "A missing taxonomy record is unknown; it is never zero-filled."
        ),
        inv_value(nrow(taxa)), inv_value(stratum$n_count_samples[[1L]]),
        inv_value(stratum$n_density_samples[[1L]]),
        if (is.finite(num(order_support))) inv_value(order_support, 1L, "%") else
          "Unavailable"
      )))
    )
  })

  top_taxa <- function(taxa, n = 24L) {
    if (!nrow(taxa)) return(taxa)
    head(taxa, n)
  }

  # The taxon bar charts show the top 24 names on a desktop-width card and the
  # top 12, with wrapped names, on a phone, where 24 one-line names left the
  # bars about 60 px wide. Every shown name gets its own tick label.
  taxon_chart_shape <- function(output_id) {
    width <- chart_width(output_id)
    narrow <- is.numeric(width) && length(width) == 1L && width > 0 && width < 500
    list(narrow = narrow, n = if (narrow) 12L else 24L)
  }
  taxon_axis_labels <- function(labels, narrow) {
    if (!narrow) return(labels)
    vapply(labels, function(x) paste(strwrap(x, width = 18L), collapse = "<br>"),
           character(1), USE.NAMES = FALSE)
  }

  # Say so, in the chart and so in its PNG, when it hides part of the list.
  # The note is the chart title, left-aligned to the whole chart, so a phone
  # shows all of it instead of the slice above the narrow plot area.
  taxon_chart_layout <- function(p, n_total, n_shown, narrow, x_axis) {
    truncated <- n_total > n_shown
    note <- if (!truncated) "" else if (narrow) sprintf(
      "Showing %d of %s taxa.<br>The table below lists all of them.",
      n_shown, inv_value(n_total)
    ) else sprintf("Showing %d of %s taxa. The table below lists all of them.",
                   n_shown, inv_value(n_total))
    if (narrow) x_axis$title <- list(text = x_axis$title, font = list(size = 11))
    plotly::layout(
      p,
      title = list(
        text = note, x = 0, xref = "container", xanchor = "left", pad = list(l = 8),
        font = list(size = 12, color = if (is_dark()) "#8db4ba" else DDL$muted)
      ),
      margin = list(l = if (narrow) 96L else 220L, r = if (narrow) 14L else 30L,
                    t = if (!truncated) 30L else if (narrow) 56L else 42L,
                    b = if (narrow) 84L else 64L),
      xaxis = modifyList(x_axis, list(tickangle = 0, nticks = if (narrow) 4L else NULL)),
      yaxis = list(title = "", tickmode = "linear", dtick = 1, automargin = TRUE,
                   tickfont = list(size = if (narrow) 10 else 12)),
      showlegend = FALSE
    )
  }

  output$taxonSupportPlot <- renderPlotly({
    shape <- taxon_chart_shape("taxonSupportPlot")
    n_total <- nrow(selected_taxa())
    taxa <- top_taxa(selected_taxa(), shape$n)
    if (!nrow(taxa)) return(note_plot("No positive taxon records in this stratum."))
    taxa$hover_label <- taxa$taxon_label
    axis_labels <- taxon_axis_labels(taxa$taxon_label, shape$narrow)
    taxa$taxon_label <- factor(axis_labels, levels = rev(axis_labels))
    color <- ifelse(inv_true(taxa$is_ept), DDL$teal, "#94a7ad")
    plotly::plot_ly(
      taxa, x = ~support_pct, y = ~taxon_label, type = "bar", orientation = "h",
      marker = list(color = color), customdata = ~n_count_eligible_samples,
      text = ~hover_label, textposition = "none",
      hovertemplate = paste0(
        "%{text}<br>support %{x:.1f}%<br>",
        "count-eligible denominator = %{customdata}<extra></extra>"
      )
    ) %>%
      plotly_theme(legend = FALSE, left = 220L) %>%
      taxon_chart_layout(n_total, nrow(taxa), shape$narrow, list(
        title = if (shape$narrow)
          "Samples with positive count /<br>count-eligible samples" else
          "Samples with positive count / count-eligible samples",
        ticksuffix = "%", range = c(0, 100)
      ))
  })

  # Collection density per taxon (individuals per m²), not the summed count:
  # a summed count grows with the number of samples in the stratum, so a bout
  # with 8 samples outranked the same density in a bout with 3. The sum stays
  # in the CSV under a name that carries its denominator.
  output$taxonCountPlot <- renderPlotly({
    shape <- taxon_chart_shape("taxonCountPlot")
    taxa <- selected_taxa()
    if (!nrow(taxa)) return(note_plot("No positive taxon records in this stratum."))
    taxa <- inv_taxon_density_rows(taxa)
    if (!nrow(taxa)) return(note_plot(
      "No sample in this stratum has a usable area, so no density is shown."
    ))
    n_total <- nrow(taxa)
    taxa <- head(taxa, shape$n)
    taxa$hover_label <- sprintf(
      "%s<br>in %s of %s count-eligible samples<br>density over %s samples with a usable area",
      taxa$taxon_label, inv_value(taxa$n_samples_present),
      inv_value(taxa$n_count_eligible_samples),
      inv_value(taxa$n_density_eligible_samples)
    )
    axis_labels <- taxon_axis_labels(taxa$taxon_label, shape$narrow)
    taxa$taxon_label <- factor(axis_labels, levels = rev(axis_labels))
    plotly::plot_ly(
      taxa, x = ~mean_sample_density_m2, y = ~taxon_label,
      type = "bar", orientation = "h", marker = list(color = DDL$gold),
      text = ~hover_label, textposition = "none",
      hovertemplate = paste0(
        "%{text}<br>mean %{x:,.1f} individuals / m²<br>",
        "collection density, not a population estimate<extra></extra>"
      )
    ) %>%
      plotly_theme(legend = FALSE, left = 220L) %>%
      taxon_chart_layout(n_total, nrow(taxa), shape$narrow, list(
        title = "Mean density (individuals / m²)", rangemode = "tozero"
      ))
  })

  taxa_display <- reactive({
    taxa <- selected_taxa()
    keep <- c(
      "scientificName", "taxonRank", "acceptedTaxonID", "order", "family",
      "is_ept", "order_classified", "n_count_eligible_samples",
      "n_density_eligible_samples", "n_samples_present", "support_pct",
      "mean_sample_density_m2", "median_sample_density_m2"
    )
    taxa[, keep, drop = FALSE]
  })
  output$taxaTable <- DT::renderDT(dt(taxa_display(), page_length = 12L))
  output$taxaCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "taxon-stratum"),
    content = function(file) write.csv(inv_taxa_csv(selected_taxa()), file,
                                       row.names = FALSE, na = "")
  )

  # ---- network effort and records ---------------------------------------
  network_data <- reactive({
    req(SITE_INDEX)
    x <- input$networkX %||% "n_opportunities"
    y <- input$networkY %||% "n_count_samples"
    if (!x %in% names(inv_comparison_choices)) x <- "n_opportunities"
    if (!y %in% names(inv_comparison_choices)) y <- "n_count_samples"
    data <- SITE_INDEX
    data$name <- site_name_vec(data$site)
    # Colour by the water type NEON recorded. The index lists every value seen,
    # so a site with one untyped field row reads "(not recorded) | stream";
    # that level had no colour and SYCA and TOOK were drawn transparent. The
    # table and CSV keep the index value as it is.
    recorded <- lapply(strsplit(as.character(data$aquaticSiteType), " | ", fixed = TRUE),
                       function(x) setdiff(trimws(x), c("(not recorded)", "")))
    type <- vapply(recorded, function(x) if (length(x) == 1L) x else NA_character_,
                   character(1))
    data$type_label <- ifelse(!is.na(type) & type %in% names(TYPE_LAB),
                              unname(TYPE_LAB[type]), "Not recorded")
    data$x_value <- num(data[[x]])
    data$y_value <- num(data[[y]])
    attr(data, "x_key") <- x
    attr(data, "y_key") <- y
    data
  })

  output$networkBoundary <- renderUI({
    data <- network_data()
    keys <- c(attr(data, "x_key"), attr(data, "y_key"))
    div(
      class = "denominator-note compact-note", bs_icon("shield-check"),
      tags$span(paste0(
        sprintf(
          "%s versus %s. These are sampling-effort and record counts. A site's position does not show its ecological condition.",
          inv_comparison_label(keys[[1L]]), inv_comparison_label(keys[[2L]])
        ),
        if ("n_taxa_recorded" %in% keys) paste(
          "", "Taxa recorded pools all years, habitats, and samplers, mixes",
          "identification levels, and is not adjusted for how much each site",
          "was sampled, so it is not a richness comparison between sites."
        ) else ""
      ))
    )
  })

  output$networkPlot <- renderPlotly({
    data <- network_data()
    x_key <- attr(data, "x_key")
    y_key <- attr(data, "y_key")
    sizes <- 10 + 14 * sqrt(pmax(0, data$n_opportunities) /
                            max(1, data$n_opportunities, na.rm = TRUE))
    type_colors <- c(stats::setNames(unname(TYPE_COL), unname(TYPE_LAB[names(TYPE_COL)])),
                     "Not recorded" = "#94a7ad")
    data$type_label <- factor(data$type_label,
                              levels = intersect(names(type_colors), data$type_label))
    plotly::plot_ly(
      data, x = ~x_value, y = ~y_value, type = "scatter", mode = "markers",
      color = ~type_label, colors = type_colors,
      marker = list(size = sizes, opacity = 0.82,
                    line = list(color = "#ffffff", width = 1)),
      text = ~paste0(
        "<b>", site, " · ", name, "</b><br>",
        inv_comparison_label(x_key), ": ", x_value, "<br>",
        inv_comparison_label(y_key), ": ", y_value, "<br>",
        "Water type: ", aquaticSiteType
      ),
      hovertemplate = "%{text}<extra></extra>"
    ) %>%
      plotly_theme() %>%
      plotly::layout(
        xaxis = list(title = inv_comparison_label(x_key), rangemode = "tozero"),
        yaxis = list(title = inv_comparison_label(y_key), rangemode = "tozero")
      )
  })

  network_display <- reactive({
    data <- SITE_INDEX
    data$name <- site_name_vec(data$site)
    data[, INV_NETWORK_EXPORT_COLUMNS, drop = FALSE]
  })
  output$networkTable <- DT::renderDT(dt(network_display(), page_length = 15L))
  output$networkCsv <- downloadHandler(
    filename = "neon-inverts-network-effort-records.csv",
    content = function(file) write.csv(network_display(), file, row.names = FALSE,
                                       na = "")
  )

  observe({
    updateSelectizeInput(
      session, "searchTaxon",
      choices = c(stats::setNames("", ""), search_taxon_choices()),
      selected = "", server = TRUE
    )
  })

  network_taxon <- reactive({
    name <- input$searchTaxon %||% ""
    if (!nzchar(name) || is.null(SEARCH_TAXA)) return(NULL)
    rows <- SEARCH_TAXA[SEARCH_TAXA$scientificName == name, , drop = FALSE]
    if (!nrow(rows)) return(rows)
    rows$site_name <- site_name_vec(rows$siteID)
    rows$taxon_label <- inv_taxon_label(rows$scientificName, rows$taxonRank,
                                        rows$is_ept)
    rows[order(rows$siteID, rows$eventID, rows$aquaticSiteType,
               rows$habitatType, rows$samplerType), , drop = FALSE]
  })

  output$networkTaxonNote <- renderUI({
    name <- input$searchTaxon %||% ""
    if (!nzchar(name)) return(div(
      class = "search-empty", bs_icon("search"),
      " Choose a taxon to see the exact strata where a positive count was recorded."
    ))
    rows <- network_taxon()
    if (is.null(rows) || !nrow(rows)) return(div(
      class = "search-empty", " No exact-stratum records are indexed for this name."
    ))
    div(
      class = "denominator-note compact-note", bs_icon("info-circle"),
      tags$span(sprintf(
        "%s exact-stratum records across %s sites. Support denominators stay attached to each row; rows are not combined into a site ranking.",
        inv_value(nrow(rows)), inv_value(length(unique(rows$siteID)))
      ))
    )
  })

  output$networkTaxonTable <- DT::renderDT({
    # No taxon chosen, or none indexed: the note above says so.
    rows <- network_taxon()
    req(rows, nrow(rows) > 0L)
    keep <- c(
      "siteID", "site_name", "eventID", "aquaticSiteType", "habitatType",
      "samplerType", "scientificName", "taxonRank", "order",
      "n_count_eligible_samples", "n_samples_present", "support_pct"
    )
    dt(rows[, keep, drop = FALSE], page_length = 15L)
  })

  # ---- QC and provenance -------------------------------------------------
  output$statusDefinitions <- DT::renderDT({
    req(rv$opportunities)
    ledger <- inv_status_ledger(rv$opportunities)
    dt(ledger[c("label", "n", "meaning", "count_denominator",
                "density_denominator")], page_length = 10L, search = TRUE)
  })

  output$qcReconciliation <- renderUI({
    req(rv$bundle)
    reconciliation <- rv$bundle$qc$reconciliation %||% list()
    if (!length(reconciliation)) return(div(
      class = "qa-empty", "Reconciliation receipt unavailable."
    ))
    receipt_item <- function(label, value) {
      display <- if (is.logical(value) && length(value) == 1L) {
        if (isTRUE(value)) "Yes" else "No"
      } else inv_value(value)
      div(class = "qc-reconciliation-item", tags$b(display), span(label))
    }
    scalar_names <- setdiff(names(reconciliation), "source_qc_rows_retained")
    retained <- reconciliation$source_qc_rows_retained
    retained_labels <- c(
      field = "retained field QC rows",
      per_sample = "retained per-sample QC rows",
      taxonomy_processed = "retained taxonomy QC rows",
      issue_log = "retained issue-log rows"
    )
    source_rows <- rv$bundle$qc$source_rows
    source_labels <- c(
      collection_field_rows = "collection field rows",
      metabarcode_field_rows = "metabarcoding field rows",
      per_sample_rows = "per-sample rows",
      taxonomy_processed_rows = "taxonomy rows",
      issue_log_rows = "source issue-log rows"
    )
    div(
      class = "qc-reconciliation-wrap",
      div(
        class = "qc-reconciliation-grid",
        lapply(scalar_names, function(name) {
          receipt_item(gsub("_", " ", name), reconciliation[[name]])
        })
      ),
      h5(class = "qc-reconciliation-section-title", "Source-row receipt"),
      div(
        class = "qc-reconciliation-grid",
        lapply(names(source_labels), function(name) {
          receipt_item(source_labels[[name]], source_rows[[name]][[1L]])
        })
      ),
      h5(class = "qc-reconciliation-section-title",
         "Quality evidence retained verbatim"),
      div(
        class = "qc-reconciliation-grid",
        lapply(names(retained_labels), function(name) {
          receipt_item(retained_labels[[name]], retained[[name]])
        })
      )
    )
  })

  selected_qc_rows <- reactive({
    req(rv$bundle)
    layer <- input$qcLayer %||% "field"
    if (identical(layer, "issue_log")) {
      issues <- rv$bundle$qc$issue_log
      return(if (is.data.frame(issues)) issues else NULL)
    }
    source_quality <- rv$bundle$qc$source_quality
    if (!is.list(source_quality) || !layer %in% names(source_quality) ||
        !is.data.frame(source_quality[[layer]])) return(NULL)
    source_quality[[layer]]
  })

  output$qcSourceNote <- renderUI({
    req(rv$bundle)
    source_quality <- rv$bundle$qc$source_quality
    source_count <- if (is.list(source_quality)) {
      sum(vapply(source_quality, function(x) if (is.data.frame(x)) nrow(x) else 0L,
                 integer(1)))
    } else 0L
    issues <- rv$bundle$qc$issue_log
    issue_count <- if (is.data.frame(issues)) nrow(issues) else 0L
    div(
      class = "denominator-note", bs_icon("flag"),
      tags$span(HTML(sprintf(
        paste0(
          "The source-quality inventory contains <b>%s</b> entries and the contextual issue log contains <b>%s</b> rows. ",
          "Field/per-sample <code>dataQF</code>, sorting checks, PDE/PTD, and taxonomy <code>qcChecked</code> are evidence to review, not rules that remove rows."
        ),
        inv_value(source_count), inv_value(issue_count)
      )))
    )
  })

  output$qcIssueTable <- DT::renderDT({
    rows <- selected_qc_rows()
    if (is.null(rows) || !nrow(rows)) return(dt(data.frame(
      Note = paste(
        "This quality evidence layer is absent or empty in the loaded bundle.",
        "No exclusion is inferred from that absence."
      ),
      stringsAsFactors = FALSE
    )))
    # NEON's pseudonymous technician hash stays in the bundle and contract; it
    # is only left out of this on-screen table.
    if (identical(input$qcLayer %||% "field", "per_sample")) {
      rows <- rows[, setdiff(names(rows), "qcSortedBy"), drop = FALSE]
    }
    dt(rows, page_length = 12L, search = TRUE)
  })

  # ---- processing-status flags (display, retain, explain) ----------------
  # Each chip is one primary status at this site. Selecting a chip lists and
  # downloads those field rows; no flag ever removes a row from any view.
  qc_status_pick <- reactiveVal(NULL)
  observeEvent(rv$site, qc_status_pick(NULL), ignoreNULL = FALSE)
  observeEvent(input$qcStatusPick, {
    pick <- as.character(input$qcStatusPick)
    if (length(pick) != 1L || !pick %in% INV_RECORD_STATUS_LEVELS) return()
    qc_status_pick(if (identical(qc_status_pick(), pick)) NULL else pick)
  })

  output$qcFlagChips <- renderUI({
    req(rv$opportunities)
    ledger <- inv_status_ledger(rv$opportunities)
    ledger$n[is.na(ledger$n)] <- 0L
    review <- ledger[!ledger$record_status %in%
                       c("quantified_community", "reported_zero_count"), ]
    if (!any(review$n > 0L)) {
      return(div(
        class = "qc-flag qc-flag-ok", role = "status", bs_icon("shield-check"),
        tags$span("No processing-status flags at this site: every field row has usable counts.")
      ))
    }
    chips <- ledger[ledger$n > 0L &
                      ledger$record_status != "quantified_community", ]
    selected <- qc_status_pick()
    div(
      class = "qc-flag-row", role = "group",
      `aria-label` = "Processing-status flags",
      lapply(seq_len(nrow(chips)), function(i) {
        status <- chips$record_status[[i]]
        on <- identical(selected, status)
        tags$button(
          type = "button",
          class = paste0("qc-flag qc-flag-", chips$qc_level[[i]],
                         " qc-flag-click", if (on) " is-selected" else ""),
          `data-status` = status,
          `aria-pressed` = if (on) "true" else "false",
          title = if (identical(status, "unstratifiable")) {
            "Mostly samples that could not be collected (no sampler was recorded)."
          } else chips$meaning[[i]],
          tags$span(class = "qcf-title", chips$label[[i]]),
          tags$span(class = "qcf-n", inv_value(chips$n[[i]]))
        )
      })
    )
  })

  qc_status_rows <- reactive({
    req(rv$opportunities)
    status <- qc_status_pick()
    if (is.null(status)) return(NULL)
    rows <- inv_opportunity_export(rv$opportunities)
    rows[as.character(rows$record_status) %in% status, , drop = FALSE]
  })

  output$qcStatusNote <- renderUI({
    status <- qc_status_pick()
    if (is.null(status)) {
      req(rv$opportunities)
      # Same test as the chips: no review status at this site, no chips, no hint.
      ledger <- inv_status_ledger(rv$opportunities)
      n <- ledger$n
      n[is.na(n)] <- 0L
      review <- !ledger$record_status %in%
        c("quantified_community", "reported_zero_count")
      if (!any(n[review] > 0L)) return(NULL)
      return(div(
        class = "search-empty", bs_icon("info-circle"),
        " Select a flag above to list its field rows here and download them."
      ))
    }
    meta <- INV_STATUS_META[INV_STATUS_META$record_status == status, ]
    rows <- qc_status_rows()
    div(
      class = "denominator-note compact-note", bs_icon("info-circle"),
      tags$span(sprintf(
        "%s: %s field rows. %s They stay in the ledger and in every download; a flag never removes a row.",
        meta$label, inv_value(if (is.null(rows)) 0L else nrow(rows)),
        meta$meaning
      ))
    )
  })

  output$qcStatusTable <- DT::renderDT({
    # Nothing selected: the note above says what to do; no placeholder table.
    rows <- qc_status_rows()
    req(rows)
    dt(rows, page_length = 10L, search = TRUE)
  })

  output$qcStatusCsv <- downloadHandler(
    filename = function() inv_safe_filename(
      rv$site %||% "site", paste0("status-", qc_status_pick() %||% "none")
    ),
    content = function(file) {
      rows <- qc_status_rows()
      if (is.null(rows)) rows <- inv_opportunity_export(rv$opportunities)[0, ]
      write.csv(rows, file, row.names = FALSE, na = "")
    }
  )
  # The per-status download appears once a flag is picked; before that it
  # would be a header-only CSV. Hidden rather than disabled: Shiny's download
  # binding drops the "disabled" class, so a disabled link still looked live.
  observe(shinyjs::toggle("qcStatusCsv", condition = !is.null(qc_status_pick())))

  # Every opportunity that is not a quantified community or that carries any
  # overlapping support flag, with its review tier attached.
  qc_report_rows <- reactive({
    req(rv$opportunities)
    rows <- inv_opportunity_export(rv$opportunities)
    flag_columns <- intersect(c(
      "processing_unknown", "taxonomy_count_unavailable", "count_issue",
      "density_issue", "reported_zero_count",
      "displayed_zero_percent_authoritative_estimate"
    ), names(rows))
    flag_hit <- rep(FALSE, nrow(rows))
    for (column in flag_columns) {
      value <- rows[[column]]
      hit <- if (is.logical(value)) value %in% TRUE else
        !is.na(value) & nzchar(trimws(as.character(value))) &
          !toupper(trimws(as.character(value))) %in% c("FALSE", "0")
      flag_hit <- flag_hit | hit
    }
    status <- as.character(rows$record_status)
    out <- rows[status != "quantified_community" | flag_hit, , drop = FALSE]
    out$qc_level <- INV_STATUS_META$qc_level[
      match(as.character(out$record_status), INV_STATUS_META$record_status)
    ]
    out
  })

  output$qcReportCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "qc-report"),
    content = function(file) write.csv(qc_report_rows(), file,
                                       row.names = FALSE, na = "")
  )

  output$opportunityTable <- DT::renderDT({
    req(rv$opportunities)
    dt(inv_opportunity_export(rv$opportunities), page_length = 15L,
       search = TRUE)
  })

  output$metricContractTable <- DT::renderDT({
    req(rv$bundle)
    dt(rv$bundle$metric_contract, page_length = 14L)
  })

  output$provenanceTable <- DT::renderDT({
    req(rv$bundle)
    dt(inv_provenance_table(rv$bundle), page_length = 10L)
  })

  output$opportunityCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "opportunities"),
    content = function(file) write.csv(inv_opportunity_export(rv$opportunities),
                                       file, row.names = FALSE, na = "")
  )
  output$codebookCsv <- downloadHandler(
    filename = "neon-inverts-field-first-codebook.csv",
    content = function(file) write.csv(inv_codebook(), file, row.names = FALSE,
                                       na = "")
  )

  # ---- map ---------------------------------------------------------------
  output$nationalPicker <- leaflet::renderLeaflet({
    if (isTRUE(NO_DATA) || !nrow(site_table)) {
      return(leaflet::leaflet() %>%
        add_suite_basemap("CartoDB.Positron") %>%
        leaflet::setView(lng = -98, lat = 39, zoom = 3))
    }
    sizes <- 8 + 14 * sqrt(pmax(0, num(site_table$n_opportunities)) /
                           max(1, num(site_table$n_opportunities), na.rm = TRUE))
    # Popup HTML is a raw string, so every interpolated value is escaped here.
    # The buttons carry data-* only; the delegated listener in www/app.js acts.
    esc <- function(x) htmltools::htmlEscape(as.character(x %||% ""), attribute = TRUE)
    popup <- vapply(seq_len(nrow(site_table)), function(i) {
      row <- site_table[i, , drop = FALSE]
      type_lab <- unname(TYPE_LAB[row$type])
      if (!length(type_lab) || is.na(type_lab)) type_lab <- row$type
      sprintf(
        paste0(
          "<div class='picker-popup'><b>%s · %s</b><br>",
          "%s · NEON %s · %s<br>",
          "<b>%s</b> field opportunities · <b>%s</b> count-eligible<br>",
          "<b>%s</b> events · <b>%s</b> exact strata",
          "<div class='picker-popup-actions'>",
          "<button type='button' class='btn btn-primary picker-explore' ",
          "data-site='%s' data-label='%s'>Explore this site</button>",
          "<button type='button' class='btn btn-outline-secondary picker-about' ",
          "data-site='%s'>About this site</button></div></div>"
        ),
        esc(row$site), esc(row$name), esc(type_lab), esc(row$domain),
        esc(row$state), inv_value(row$n_opportunities), inv_value(row$n_count_samples),
        inv_value(row$n_events), inv_value(row$n_strata),
        esc(row$site), esc(sprintf("%s · %s", row$site, row$name)), esc(row$site)
      )
    }, character(1))
    leaflet::leaflet(site_table) %>%
      add_suite_basemap("CartoDB.Positron") %>%
      leaflet::addCircleMarkers(
        lng = ~lng, lat = ~lat, radius = sizes,
        color = ~type_col(type), fillColor = ~type_col(type),
        fillOpacity = 0.75, weight = 2, opacity = 0.95,
        popup = popup, label = ~paste(site, name),
        # keepInView must stay FALSE: TRUE fights the cluster layer and loops
        # the pan forever (a blank map in sibling apps).
        popupOptions = leaflet::popupOptions(
          maxWidth = 300, minWidth = 230, autoPan = TRUE, keepInView = FALSE,
          closeOnClick = FALSE
        ),
        clusterOptions = leaflet::markerClusterOptions(
          showCoverageOnHover = FALSE, maxClusterRadius = 38
        )
      ) %>%
      leaflet::addLegend(
        position = "bottomright", colors = unname(TYPE_COL),
        labels = unname(TYPE_LAB[names(TYPE_COL)]), title = "Aquatic site type",
        opacity = 0.9
      ) %>%
      leaflet::fitBounds(lng1 = -170, lat1 = 17, lng2 = -64, lat2 = 72)
  })

  # ---- reports -----------------------------------------------------------
  output$reportPdf <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site",
                                             "field-first-report", "pdf"),
    content = function(file) inv_report_pdf(file, rv$bundle, rv$site, rv$label)
  )

  output$reportCsv <- downloadHandler(
    filename = function() inv_safe_filename(rv$site %||% "site", "site-summary"),
    content = function(file) {
      req(rv$bundle)
      summary <- rv$bundle$site_summary
      provenance <- inv_provenance_table(rv$bundle)
      # Taxa recorded pools these years, every habitat and sampler, and mixed
      # identification ranks; the span travels with the number.
      summary$taxa_recorded_years <- inv_taxa_recorded_years(rv$taxa, rv$strata)
      summary$source_release <- rv$bundle$provenance$source$release %||% NA_character_
      summary$source_sha256 <- rv$bundle$provenance$source$artifact_sha256 %||%
        NA_character_
      write.csv(summary, file, row.names = FALSE, na = "")
    }
  )

  # ---- about -------------------------------------------------------------
  output$aboutPanel <- renderUI({
    source <- if (!is.null(rv$bundle)) rv$bundle$provenance$source else
      SEARCH_INDEX$source %||% list()
    esc <- function(x) htmltools::htmlEscape(as.character(x))
    field <- function(x) {
      if (is.null(x) || !length(x) || is.na(x[[1L]]) || !nzchar(x[[1L]])) NULL
      else as.character(x[[1L]])
    }
    release <- field(source$release) %||% NEON_RELEASE
    doi <- field(source$doi) %||% NEON_DOI
    doi_url <- field(source$doi_url) %||% paste0("https://doi.org/", doi)
    fetched <- field(source$fetched_at_utc)
    div(
      class = "about-wrap field-first-about",
      h3("My Little Inverts"),
      p(paste(
        "An unofficial explorer for the aquatic invertebrates in NEON's",
        "Macroinvertebrate collection (DP1.20120.001). NEON, the National",
        "Ecological Observatory Network, samples the same streams, rivers, and",
        "lakes year after year. The app keeps every planned sample, its",
        "processing status, the exact sampling method, and each identification",
        "rank visible."
      )),
      div(
        class = "honesty-box",
        h4(bs_icon("shield-check"), " Interpretation boundaries"),
        tags$ul(
          tags$li("A field opportunity is retained even when sampling is impractical or taxonomy is unavailable."),
          tags$li("A reported zero is a usable laboratory expanded total of zero; it is not a field-verified absence."),
          tags$li("Density is descriptive collection density within one exact event stratum, not a population estimate."),
          tags$li("Taxon support uses zero-fill only across count-valid processed samples in the same exact stratum."),
          tags$li("EPT composition is descriptive. Unknown-order counts stay in its denominator."),
          tags$li("Network views compare effort and records only; they do not rank ecological condition.")
        )
      ),
      h4("Source and release"),
      p(HTML(paste0(
        "Public NEON <a href='https://data.neonscience.org/data-products/DP1.20120.001' ",
        "target='_blank' rel='noopener'>DP1.20120.001</a> · release <b>", esc(release),
        "</b> · DOI <a href='", esc(doi_url), "' target='_blank' rel='noopener'>",
        esc(doi), "</a> · provisional data <b>",
        if (isTRUE(source$include_provisional)) "included" else "not included",
        "</b> · publication through <b>",
        esc(field(source$publication_date_max) %||% "Unavailable"), "</b>",
        if (!is.na(DATA_THROUGH))
          paste0(" · records through <b>", esc(DATA_THROUGH), "</b>"),
        "."
      ))),
      p(class = "about-cite", HTML(paste0(
        "Cite the data as: NEON (National Ecological Observatory Network). ",
        "Macroinvertebrate collection (DP1.20120.001), ", esc(release), ". ",
        "<a href='https://doi.org/", esc(doi), "' target='_blank' rel='noopener'>",
        "https://doi.org/", esc(doi), "</a>. ",
        "Dataset accessed from ",
        "<a href='https://data.neonscience.org' target='_blank' rel='noopener'>",
        "https://data.neonscience.org</a>",
        if (!is.null(fetched)) paste0(" on ", esc(substr(fetched, 1L, 10L))),
        "."
      ))),
      h4("Explore the NEON series"),
      # Each card: the main link opens the live app, a small secondary link
      # opens its cover. Two sibling links, never one nested inside the other.
      div(class = "sibling-grid", lapply(SUITE_REGISTRY, function(item) {
        self <- identical(item$dpid, NEON_DPID)
        div(
          class = paste("sib-card", if (self) "is-self" else ""),
          if (self) {
            div(class = "sib-main",
                div(class = "sib-emoji", item$emoji),
                div(div(class = "sib-name", item$name),
                    div(class = "sib-tag", item$tag)))
          } else {
            tags$a(
              class = "sib-main", href = item$app %||% item$url,
              target = "_blank", rel = "noopener",
              div(class = "sib-emoji", item$emoji),
              div(div(class = "sib-name", item$name),
                  div(class = "sib-tag", item$tag))
            )
          },
          if (self) {
            tags$span(class = "sib-note", "You are here")
          } else {
            tags$a(class = "sib-about", href = item$url, target = "_blank",
                   rel = "noopener",
                   `aria-label` = paste("About page:", item$name),
                   "About page")
          }
        )
      }))
    )
  })
}
