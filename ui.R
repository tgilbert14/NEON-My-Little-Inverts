# ===========================================================================
# NEON My Little Inverts — field-first loaded experience
# ===========================================================================

inverts_poster <- function() {
  tags$section(
    class = "inverts-poster",
    `aria-labelledby` = "inverts-poster-title",
    div(class = "inv-poster-copy",
      div(class = "inv-poster-topline",
        div(class = "inv-poster-brand", "Desert Data Labs"),
        tags$nav(class = "inv-poster-nav", `aria-label` = "NEON Explorer Suite",
          tags$a(class = "inv-poster-suite-link",
            href = "https://tgilbert14.github.io/NEON-Driver-Cascade/",
            "Whole suite: ", tags$strong("NEON Cross-Product Response Atlas"),
            tags$span(`aria-hidden` = "true", "↗")))),
      div(class = "inv-poster-app", "NEON My Little Inverts · unofficial"),
      h1(id = "inverts-poster-title", `aria-label` = "What lives below the surface?",
        tags$span("What lives"), tags$em("below the surface?")),
      p(class = "inv-poster-promise",
        "Explore the aquatic invertebrates NEON recorded in stream, river, and lake-bottom samples."),
      tags$a(class = "inv-poster-cta", href = "#site-picker-start",
        onclick = "window.setTimeout(function(){var target=document.getElementById('site-picker-start');if(target){target.focus({preventScroll:true});}},0)",
        "Choose an aquatic site", tags$span(`aria-hidden` = "true", " ↓")),
      p(class = "inv-poster-note",
        "Public NEON DP1.20120.001 · collection records, not verified zeros, population counts, or water-quality scores.")),
    tags$figure(class = "inv-poster-art",
      tags$picture(
        tags$source(
          type = "image/webp",
          srcset = paste(
            paste0(asset_url("assets/inverts-living-poster-v2-840.webp"), " 840w,"),
            paste0(asset_url("assets/inverts-living-poster-v2.webp"), " 1672w")
          ),
          sizes = "(max-width: 700px) 100vw, 58vw"
        ),
        tags$img(
          src = asset_url("assets/inverts-living-poster-v2.png"),
          alt = paste(
            "Editorial screenprint of a mayfly nymph, a case-bearing caddisfly larva,",
            "a freshwater snail, and an aquatic crustacean among submerged stones",
            "and leaves beside field tags."
          ),
          width = "1672", height = "941", fetchpriority = "high",
          decoding = "async"
        )
      )
    )
  )
}

ui <- bslib::page_fillable(
  theme = app_theme,
  title = "NEON My Little Inverts",
  lang = "en",
  tags$head(
    tags$meta(name = "ddl-app-ready", content = APP_RELEASE_MARKER),
    tags$meta(name = "ddl-release-instance", content = RELEASE_INSTANCE_ID),
    tags$link(rel = "preconnect", href = "https://fonts.googleapis.com"),
    tags$link(rel = "preconnect", href = "https://fonts.gstatic.com",
              crossorigin = NA),
    tags$link(
      rel = "stylesheet",
      href = paste0(
        "https://fonts.googleapis.com/css2?family=Rubik:",
        "wght@400;500;600;700;800&display=swap"
      )
    ),
    tags$link(rel = "stylesheet", href = asset_url("styles.css")),
    tags$link(rel = "stylesheet", href = asset_url("inverts.css")),
    tags$link(rel = "stylesheet", href = asset_url("poster.css")),
    tags$script(src = asset_url("app.js")),
    tags$script(src = asset_url("vendor/html-to-image/html-to-image.js")),
    tags$script(src = asset_url("pincards.js")),
    tags$script(src = asset_url("dialog-focus.js"))
  ),
  useShinyjs(),
  tags$a(class = "app-skip", href = "#site-picker-start",
         "Skip to aquatic site picker"),

  div(
    class = "top-bar",
    div(class = "top-bar-brand",
        tags$span(class = "tb-mark", "\U0001F990"),
        tags$span(class = "tb-title", "My Little Inverts")),
    div(class = "top-bar-actions",
        actionButton(
          "help", tagList(bs_icon("question-circle"),
                          tags$span(class = "tb-help-label", "How to read it")),
          class = "btn-outline-dark btn-sm tb-help",
          title = "How to read it", `aria-label` = "How to read it"
        ),
        div(class = "tb-theme",
            tags$span(class = "tb-theme-lab", bs_icon("circle-half")),
            input_dark_mode(id = "colorMode", mode = "light")))
  ),

  div(
    id = "loadOverlay", class = "load-overlay",
    div(
      class = "load-card",
      div(class = "load-spin mascot-spin", MASCOT_CRITTER),
      div(class = "load-title", "Loading site records"),
      div(id = "loadSite", class = "load-site"),
      div(class = "load-bar"),
      div(class = "load-note",
          "Loading samples and taxa.")
    )
  ),

  if (isTRUE(NO_DATA)) div(
    class = "synth-banner", bs_icon("exclamation-octagon-fill"),
    tags$span(HTML(paste0(
      "<b>No site data is available.</b> ",
      "This app needs the reviewed data bundle, which is missing."
    )))
  ),

  uiOutput("heroStats"),

  div(
    id = "splash",
    div(
      class = "splash splash-map",
      inverts_poster(),
      div(
        id = "site-picker-start", class = "picker-map-wrap", tabindex = "-1",
        `aria-label` = "Aquatic site picker",
        leafletOutput("nationalPicker", height = "440px")
      ),
      uiOutput("recentsStrip"),
      div(
        class = "select-panel",
        div(class = "sp-head", bs_icon("sliders"), " Or pick a site by name"),
        div(
          class = "sp-row",
          div(class = "sp-field",
              selectInput("stateSel", tagList(bs_icon("geo-alt-fill"), " State"),
                          choices = NULL, width = "100%")),
          div(class = "sp-field",
              selectInput("site", tagList(bs_icon("pin-map-fill"), " Site"),
                          choices = NULL, width = "100%"))
        ),
        uiOutput("siteBio"),
        actionButton(
          "loadBtn", tagList(bs_icon("water"), " Explore this site"),
          class = "btn-primary btn-lg load-btn sp-load",
          onclick = "smtLoadStart()"
        )
      ),
      tags$details(
        class = "site-browse",
        tags$summary(
          class = "site-browse-summary",
          tags$span(class = "sbs-label", bs_icon("list-ul"),
                    " Browse all 34 sites as a list"),
          tags$span(class = "sbs-chevron", bs_icon("chevron-down"))
        ),
        div(class = "site-browse-body", uiOutput("siteCards"))
      )
    )
  ),

  div(
    id = "mainTabsWrap", class = "main-tabs-wrap",
    div(
      class = "hero-caveat exact-grain-caveat", bs_icon("layers-half"),
      tags$span(HTML(paste0(
        "Every quantitative view keeps the exact <b>site × event × water type × ",
        "habitat × sampler</b> stratum visible. Missing, unknown, and reported ",
        "zero are separate. Density appears only with usable benthic area and is ",
        "never pooled into a cross-site biological ranking."
      )))
    ),
    navset_card_tab(
      id = "tabs",
      nav_panel(
        title = tagList(bs_icon("compass"), " Overview"), value = "overview",
        div(
          class = "home-nav field-first-nav",
          actionButton("goStrata", tagList(bs_icon("layers"),
            div("Event strata"), tags$small("same habitat + sampler")),
            class = "home-btn home-btn-star"),
          actionButton("goTaxa", tagList(bs_icon("bug-fill"),
            div("Taxon records"), tags$small("support + mixed rank")),
            class = "home-btn"),
          actionButton("goNetwork", tagList(bs_icon("globe-americas"),
            div("Network effort"), tags$small("opportunities + records")),
            class = "home-btn"),
          actionButton("goQA", tagList(bs_icon("clipboard-data"),
            div("QC + provenance"), tags$small("nothing silently dropped")),
            class = "home-btn")
        ),
        layout_columns(
          col_widths = breakpoints(sm = 12, lg = c(5, 7)),
          card(
            full_screen = TRUE,
            card_head("diagram-3", "Primary processing-status ledger",
              info_pop("One row per field record",
                p("Each NEON field record is one row, including planned samples that could not be collected (DNA samples are left out). Each row has one main status."),
                p("Support flags can overlap that status. For example, a sample that could not be collected usually has no sampler recorded, so it shows Stratum fields unavailable and still keeps its sampling-impractical flag."),
                p("A sample with no lab record, or with a lab record but no taxonomy, stays unknown. It is never counted as zero."))),
            inv_pin_toolbar("statusPin", "neon-inverts-status.png"),
            div(class = "smt-pinnable", id = "statusPin",
                spin(plotlyOutput("overviewStatusPlot", height = "410px")))
          ),
          card(
            full_screen = TRUE,
            card_head("calendar3", "Opportunities through time"),
            uiOutput("overviewTimelineNote"),
            inv_pin_toolbar("timelinePin", "neon-inverts-timeline.png"),
            div(class = "smt-pinnable", id = "timelinePin",
                spin(plotlyOutput("overviewTimeline", height = "360px")))
          )
        ),
        card(card_head("journal-text", "What this site record contains"),
             uiOutput("siteNarrative"))
      ),

      nav_panel(
        title = tagList(bs_icon("layers"), " Event strata"), value = "strata",
        div(class = "tab-head",
            div(class = "tab-head-text",
                h4("Compare like with like"),
                p(paste(
                  "Pick one water type, habitat, and sampler. Each point is one",
                  "collection event sampled that way; methods are never mixed and",
                  "sites are never pooled."
                )),
                span(class = "scope-chip scope-site", bs_icon("geo-alt-fill"),
                     " One site · one method family"))),
        # This site's stated climate driver for one yearly number. The switch
        # stays put while the server fills the lines and sets the rail colour,
        # so a keyboard user keeps focus on it (server.R, climate driver card).
        shinyjs::hidden(div(
          id = "climateCard", class = "ec ec-climate rail-weak",
          div(class = "ec-clim-top",
              div(class = "ec-eyebrow", bs_icon("cloud-sun"),
                  tags$span("this site's climate driver")),
              div(class = "ec-clim-switch",
                  radioButtons(
                    "climResponse",
                    tags$span(class = "visually-hidden", "Yearly number on this card"),
                    choices = stats::setNames(
                      names(INV_SIGNALS_CARD_WORDS),
                      vapply(INV_SIGNALS_CARD_WORDS, `[[`, "", "label")),
                    selected = "inv_density", inline = TRUE))),
          uiOutput("climateDriver"))),
        div(
          class = "stratum-filter-grid",
          selectInput("stratumAquaticType", "Water type", choices = NULL),
          selectInput("stratumHabitat", "Habitat", choices = NULL),
          selectInput("stratumSampler", "Sampler", choices = NULL)
        ),
        uiOutput("stratumDenominators"),
        layout_columns(
          col_widths = breakpoints(sm = 12, lg = c(6, 6)),
          card(
            full_screen = TRUE,
            card_head("rulers", "Collection density by event",
              info_pop("Density denominator",
                p("Each point is the arithmetic mean of density-eligible samples in one exact stratum."),
                p("Error bars show one sample standard error when at least two samples have a usable density; they are not population uncertainty."),
                p("Grey points rest on fewer than three such samples: one sample has no error bar, and an error bar from two samples is unreliable."))),
            inv_pin_toolbar("densityPin", "neon-inverts-density.png"),
            div(class = "smt-pinnable", id = "densityPin",
                spin(plotlyOutput("stratumDensityPlot", height = "390px"))),
            p(class = "chart-caption",
              "Individuals per m² in each bout's samples with a usable area; diamonds mark a NEON field flag, grey points rest on fewer than three samples. ",
              sampled_link("howSampledDensity"))
          ),
          card(
            full_screen = TRUE,
            card_head("pie-chart", "Descriptive EPT composition by event",
              info_pop("Composition denominator",
                p("The EPT share is averaged across positive-total count-eligible samples."),
                p("Animals with no assigned order still count in the total. Most were identified only to a broad group such as seed shrimp (ostracods), roundworms, flatworms, or mites; a few snails, mites, and worms have no order in NEON's taxonomy. In this release every insect has an order, so none of these can be EPT. The dotted line shows the share of counted animals assigned to an order."))),
            inv_pin_toolbar("compositionPin", "neon-inverts-composition.png"),
            div(class = "smt-pinnable", id = "compositionPin",
                spin(plotlyOutput("stratumCompositionPlot", height = "390px"))),
            p(class = "chart-caption",
              "Percent of each sample's counted animals, averaged over the bout; diamonds mark a NEON field flag. ",
              sampled_link("howSampledComposition"))
          )
        ),
        card(
          full_screen = TRUE,
          card_head("table", "Exact event-stratum rows"),
          div(class = "download-row",
              downloadButton("strataCsv", "Download selected strata (CSV)",
                             class = "btn-outline-dark btn-sm")),
          p(class = "chart-caption table-caption",
            "Taxa per sample counts the names in a sample, so it rises with the number of animals the lab identified; labs sort each sample to a target of at least 300."),
          dt_out("strataTable")
        )
      ),

      nav_panel(
        title = tagList(bs_icon("bug-fill"), " Taxon records"), value = "taxa",
        div(class = "tab-head",
            div(class = "tab-head-text",
                h4("Taxa inside one exact stratum"),
                p(paste(
                  "Support is zero-filled only across count-eligible processed samples.",
                  "Identification rank stays attached to every name."
                )),
                span(class = "scope-chip scope-site", bs_icon("layers"),
                     " No site-wide density pooling"))),
        selectizeInput(
          "taxonStratum", "Event · water type · habitat · sampler",
          choices = NULL, width = "100%",
          options = list(placeholder = "Choose an exact stratum")
        ),
        uiOutput("taxonDenominators"),
        layout_columns(
          col_widths = breakpoints(sm = 12, lg = c(6, 6)),
          card(
            full_screen = TRUE,
            card_head("record-circle", "Sample support by taxon"),
            spin(plotlyOutput("taxonSupportPlot", height = "560px"))
          ),
          card(
            full_screen = TRUE,
            card_head("rulers", "Collection density by taxon"),
            spin(plotlyOutput("taxonCountPlot", height = "560px")),
            p(class = "chart-caption",
              "Mean individuals per m² over the stratum's samples with a usable area, counting a sample without the taxon as zero. ",
              sampled_link("howSampledTaxa"))
          )
        ),
        card(
          full_screen = TRUE,
          card_head("table", "Taxon-stratum records"),
          div(class = "download-row",
              downloadButton("taxaCsv", "Download this stratum (CSV)",
                             class = "btn-outline-dark btn-sm")),
          dt_out("taxaTable")
        )
      ),

      nav_panel(
        title = tagList(bs_icon("globe-americas"), " Network effort"),
        value = "network",
        div(class = "tab-head",
            div(class = "tab-head-text",
                h4("Across NEON: effort and records only"),
                p(paste(
                  "Compare how much was attempted and processed.",
                  "No raw density or condition ranking is available in this view."
                )),
                span(class = "scope-chip scope-net", bs_icon("shield-check"),
                     " 34-site descriptive inventory"))),
        div(
          class = "network-axis-grid",
          selectInput("networkX", "Horizontal axis",
                      choices = stats::setNames(names(inv_comparison_choices),
                                                unname(inv_comparison_choices)),
                      selected = "n_opportunities"),
          selectInput("networkY", "Vertical axis",
                      choices = stats::setNames(names(inv_comparison_choices),
                                                unname(inv_comparison_choices)),
                      selected = "n_count_samples")
        ),
        card(
          full_screen = TRUE,
          card_head("graph-up", "Site effort and record counts"),
          uiOutput("networkBoundary"),
          spin(plotlyOutput("networkPlot", height = "500px"))
        ),
        card(
          full_screen = TRUE,
          card_head("table", "Network effort table"),
          div(class = "download-row",
              downloadButton("networkCsv", "Download network table (CSV)",
                             class = "btn-outline-dark btn-sm")),
          dt_out("networkTable")
        ),
        card(
          full_screen = TRUE,
          card_head("search", "Find a recorded taxon across exact strata"),
          selectizeInput("searchTaxon", "Taxon name", choices = NULL, width = "100%",
                         options = list(placeholder = "Type a taxon name")),
          uiOutput("networkTaxonNote"),
          dt_out("networkTaxonTable")
        )
      ),

      nav_panel(
        title = tagList(bs_icon("clipboard-data"), " QC + provenance"),
        value = "qa",
        div(class = "tab-head",
            div(class = "tab-head-text",
                h4("Audit the record behind every chart"),
                p(paste(
                  "Quality fields and processing states are contextual evidence.",
                  "They are displayed and retained; the app does not silently filter a row because a flag exists."
                )),
                span(class = "scope-chip scope-site", bs_icon("eye"),
                     " Display, retain, explain"))),
        card(
          full_screen = TRUE,
          card_head("flag", "Processing-status flags",
            info_pop("How to use the flags",
              p("Each chip is one primary status and its count at this site. Select a chip to list those field rows and download them."),
              p("Flags are evidence for review. The app never removes a row because of a flag."))),
          uiOutput("qcFlagChips"),
          uiOutput("qcStatusNote"),
          dt_out("qcStatusTable"),
          div(class = "download-row",
              downloadButton("qcStatusCsv", "Download selected status (CSV)",
                             class = "btn-outline-dark btn-sm"),
              downloadButton("qcReportCsv", "Download QC report (CSV)",
                             class = "btn-outline-dark btn-sm"))
        ),
        layout_columns(
          col_widths = breakpoints(sm = 12, lg = c(6, 6)),
          card(card_head("diagram-3", "Primary-status definitions"),
               dt_out("statusDefinitions")),
          card(card_head("check2-square", "Bundle reconciliation"),
               uiOutput("qcReconciliation"))
        ),
        card(
          full_screen = TRUE,
          card_head("flag", "Source quality context"),
          uiOutput("qcSourceNote"),
          selectInput(
            "qcLayer", "Quality evidence layer",
            choices = c(
              "Field quality fields" = "field",
              "Per-sample sorting and comparison fields" = "per_sample",
              "Taxonomy quality fields" = "taxonomy_processed",
              "Product issue log (contextual annotations)" = "issue_log"
            ),
            selected = "field", width = "100%"
          ),
          dt_out("qcIssueTable")
        ),
        card(
          full_screen = TRUE,
          card_head("list-check", "Complete opportunity ledger"),
          div(class = "download-row",
              downloadButton("opportunityCsv", "Download opportunities (CSV)",
                             class = "btn-outline-dark btn-sm"),
              downloadButton("codebookCsv", "Download codebook (CSV)",
                             class = "btn-outline-dark btn-sm")),
          dt_out("opportunityTable")
        ),
        layout_columns(
          col_widths = breakpoints(sm = 12, lg = c(7, 5)),
          card(card_head("braces", "Metric contract"),
               dt_out("metricContractTable")),
          card(card_head("fingerprint", "Source + build provenance"),
               dt_out("provenanceTable"))
        )
      ),

      nav_panel(
        title = tagList(bs_icon("info-circle"), " About"), value = "about",
        uiOutput("aboutPanel")
      )
    )
  ),

  div(
    class = "ddl-footer",
    div(tags$a(
      class = "custom-cta",
      href = paste0(
        "mailto:desertdatalabs@gmail.com?subject=",
        "NEON%20My%20Little%20Inverts"
      ),
      span(class = "hand", "\U0001F44B"),
      "Questions or feedback? Get in touch with Desert Data Labs."
    )),
    p(style = "margin-top:12px",
      HTML("Built by <strong>Desert Data Labs</strong> · Tucson, AZ · get in touch "),
      tags$a(
        href = paste0(
          "mailto:desertdatalabs@gmail.com?subject=",
          "NEON%20My%20Little%20Inverts"
        ),
        "desertdatalabs@gmail.com"
      )),
    p(style = "font-size:12px",
      HTML(paste(
        "Data: NEON (National Ecological Observatory Network) Macroinvertebrate",
        "collection (DP1.20120.001),",
        "<a href=\"https://creativecommons.org/licenses/by/4.0/\" target=\"_blank\"",
        "rel=\"noopener\">CC BY 4.0</a>.",
        "Not affiliated with NEON, Battelle, or the NSF.",
        "An educational data-exploration tool."
      ))),
    p(class = "ddl-provenance", style = "font-size:12px",
      HTML(paste0(
        if (!is.na(DATA_THROUGH))
          paste0("NEON data through ", htmltools::htmlEscape(DATA_THROUGH), " · release ")
        else "Release ",
        htmltools::htmlEscape(NEON_RELEASE), " · DOI ",
        "<a href=\"https://doi.org/", NEON_DOI, "\" target=\"_blank\" rel=\"noopener\">",
        htmltools::htmlEscape(NEON_DOI), "</a>"
      )))
  )
)
