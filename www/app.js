/* =========================================================================
   app.js — count-up stat counters + loading overlay + persisted site state +
   the multi-frame map "kick" (re-fit a Leaflet map that initialised hidden).
   adapted from NEON-Mosquito-Pulse@461a9e2 (Mosquito Pulse v2 chrome, 2026-06-22).
   ========================================================================= */

// When a tab becomes visible, nudge a resize so widgets that rendered while the
// tab was hidden (Leaflet maps, plotly charts) re-fit to their real size — the
// classic "0-sized widget in a hidden bootstrap tab" fix.
document.addEventListener("shown.bs.tab", function () {
  setTimeout(function () { window.dispatchEvent(new Event("resize")); }, 60);
});

// ---- animated count-up for the hero stat band ----------------------------
function animateCount(el) {
  if (el.dataset.animated === "1") return;
  el.dataset.animated = "1";
  // The counter only counts. It used to dismiss the loading overlay as soon as
  // it rendered, but it renders partway through the flush that also carries the
  // server's tab switch, so a tab chosen then was switched back. Only the
  // server's loadDone, sent after that flush, says ready.
  const target = parseFloat(el.getAttribute("data-target")) || 0;
  const suffix = el.dataset.suffix || "";
  const isFloat = !Number.isInteger(target);
  const fmt = (v) => (isFloat ? v.toFixed(1) : Math.round(v).toLocaleString()) + suffix;
  if (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    el.textContent = fmt(target); return;
  }
  const dur = 900;
  const start = performance.now();
  function tick(now) {
    const t = Math.min(1, (now - start) / dur);
    const eased = 1 - Math.pow(1 - t, 3); // easeOutCubic
    el.textContent = fmt(target * eased);
    if (t < 1) requestAnimationFrame(tick);
    else el.textContent = fmt(target);
  }
  requestAnimationFrame(tick);
}
function runCounters() {
  document.querySelectorAll(".count-up").forEach(animateCount);
}
const heroObserver = new MutationObserver(() => runCounters());
// Attach immediately when possible (this file can execute AFTER DOMContentLoaded,
// in which case a DOMContentLoaded listener would never fire). document.body is
// available by the time a head-loaded deferred-dependency script runs.
function invObserveCounters() {
  if (document.body) { heroObserver.observe(document.body, { childList: true, subtree: true }); runCounters(); }
  else document.addEventListener("DOMContentLoaded", invObserveCounters);
}
invObserveCounters();

// ---- restore-last-site + recents (ONE localStorage namespace) --------------
// On (re)connect, hand the server the saved last-site code and the recents ring
// so the one-shot startup resolver and the recents strip can read them. Same
// localStorage namespace is used for both values. Keys:
//   invLastSite  : the single most-recent site code (the resume target)
//   invRecents   : a comma-joined ring of the last few codes (newest first)
// Both are WRITTEN in one place — the 'invSaveSite' handler below — so there is
// a single source of truth for the persisted state.
function invSendStored() {
  if (!window.Shiny || !Shiny.setInputValue) return;
  try { Shiny.setInputValue("invLastSite", localStorage.getItem("invLastSite") || "", { priority: "event" }); }
  catch (e) { Shiny.setInputValue("invLastSite", "", { priority: "event" }); }
  try { Shiny.setInputValue("invRecents", localStorage.getItem("invRecents") || "", { priority: "event" }); }
  catch (e) { Shiny.setInputValue("invRecents", "", { priority: "event" }); }
}
// Shiny dispatches shiny:connected as a JQUERY event (a native addEventListener
// does NOT catch it). Bind through jQuery, and keep the handler trivial + fully
// guarded: a throw inside a shiny:connected handler bound before shiny.js's own
// can abort Shiny's connect wiring (the input channel never gets set up). The
// try/catch keeps that from ever happening.
if (window.jQuery) jQuery(document).on("shiny:connected", function () {
  try { invSendStored(); } catch (e) {}
});

// ---- loading overlay (opaque, indeterminate) -----------------------------
var smtSafetyTimer = null;
function smtLoadStart(label) {
  // Every load route closes the picker popup before the splash hides.
  invClosePickerPopup();
  var ov = document.getElementById("loadOverlay");
  if (!ov) return;
  var siteText = label || "";
  if (!siteText) {
    var sel = document.getElementById("site");
    if (sel && sel.options && sel.selectedIndex >= 0) siteText = sel.options[sel.selectedIndex].text;
  }
  var siteEl = document.getElementById("loadSite");
  if (siteEl) siteEl.textContent = siteText;
  // Every load opens with the note the page was built with. The first start
  // keeps that text in data-base and each start puts it back, so a load never
  // opens with an earlier load's 90 s note (as in Plant Phenology's
  // smtLoadStart()).
  var note = document.querySelector(".load-note");
  if (note) { if (!note.dataset.base) note.dataset.base = note.textContent; note.textContent = note.dataset.base; }
  ov.style.display = "flex";
  if (navigator.vibrate && navigator.userActivation && navigator.userActivation.isActive) {
    try { navigator.vibrate(12); } catch (e) {}
  }
  // Safety net so it can never stick: a note at 90 s, then the lift 5 s later.
  // Each step stores its timer in smtSafetyTimer, so smtLoadDone() and the next
  // smtLoadStart() clear whichever step is pending and an earlier load's lift
  // cannot close a later load's overlay (as in Small Mammal's smtLoadStart()).
  clearTimeout(smtSafetyTimer);
  smtSafetyTimer = setTimeout(function () {
    if (note) note.textContent = "Still working. A large site can take a moment.";
    smtSafetyTimer = setTimeout(smtLoadDone, 5000);
  }, 90000);
}
function smtLoadDone() {
  clearTimeout(smtSafetyTimer);
  var ov = document.getElementById("loadOverlay");
  if (ov) ov.style.display = "none";
}

// ---- after a load that opened a site: focus on the hero band ---------------
// from tgilbert14/NEON-Mosquito-Pulse@aa0426a www/app.js (smtFocusHeroBand,
// smtFocusHeroOnNextRender), with the guard from
// tgilbert14/NEON-WaterChemistry-Analyte-Viewer-App@0adbb69 app.R (wcFocusBand).
// The loadDone handler calls this only when the server says {ok: true}, so a
// refused load moves no focus. A person already on a visible control outside
// the splash and the map popup keeps their focus and their place on the page.
// The band takes focus without scrolling; only when its top is off screen (a
// picker load leaves the page where the map was) does the page go to the top,
// where the band sits under the top bar. A scroll still running at that moment
// is stopped first: with scroll-behavior: smooth, the browser's own scroll
// toward the picker button carried a band that was on screen at ready (and so
// focused in place) off screen after it took focus.
function smtFocusHeroBand() {
  var band = document.querySelector("#heroStats .hero-band");
  if (!band) return false;
  var a = document.activeElement;
  var inUse = !!a && a !== document.body && a !== document.documentElement && a !== band &&
    document.contains(a) && a.getClientRects().length > 0 &&
    !(a.closest && (a.closest("#splash") || a.closest(".leaflet-popup")));
  if (inUse) return true;
  try { window.scrollTo({ top: window.scrollY, left: window.scrollX, behavior: "instant" }); } catch (err) {}
  var top = band.getBoundingClientRect().top;
  band.setAttribute("tabindex", "-1");
  try { band.focus({ preventScroll: true }); } catch (err) { band.focus(); }
  if (top < 0 || top >= window.innerHeight) window.scrollTo(0, 0);
  return true;
}
// The server sends loadDone after the flush that renders the hero, so the band
// is normally in place; if it is not, the focus waits for the hero's next render.
var smtHeroFocusOff = null;
function smtFocusHeroOnNextRender() {
  if (!window.jQuery) return;
  if (smtHeroFocusOff) smtHeroFocusOff();
  var expiry = null;
  var handler = function (e) {
    if (e.name !== "heroStats") return;
    smtHeroFocusOff();
    // shiny:value fires before the new HTML is in the DOM; wait one frame
    setTimeout(smtFocusHeroBand, 0);
  };
  smtHeroFocusOff = function () {
    jQuery(document).off("shiny:value", handler);
    clearTimeout(expiry);
    smtHeroFocusOff = null;
  };
  jQuery(document).on("shiny:value", handler);
  // one-shot: if the hero never re-renders for this load, stop listening
  expiry = setTimeout(function () { if (smtHeroFocusOff) smtHeroFocusOff(); }, 15000);
}

// ---- dismiss any open info popover (click-outside + Esc) -----------------
function smtClosePopovers() {
  document.querySelectorAll(".popover").forEach(function (pop) {
    var trig = pop.id ? document.querySelector('[aria-describedby="' + pop.id + '"]') : null;
    if (trig && window.bootstrap && bootstrap.Popover) {
      var inst = bootstrap.Popover.getInstance(trig);
      if (inst) { inst.hide(); return; }
    }
    pop.remove();
  });
}
document.addEventListener("click", function (e) {
  if (e.target.closest(".popover") || e.target.closest(".info-dot") ||
      e.target.closest("bslib-popover")) return;
  if (document.querySelector(".popover")) smtClosePopovers();
});
document.addEventListener("keydown", function (e) {
  if (e.key === "Escape") smtClosePopovers();
});

// ---- site picker: one delegated listener, no inline JS --------------------
// Map popup buttons, the "About this site" dialog's Explore button, the site
// cards, and the recents chips carry data-site / data-label. Explore routes
// close the popup, show the overlay, and hand the code to the server.
function invClosePickerPopup() {
  try {
    var w = window.HTMLWidgets && HTMLWidgets.find("#nationalPicker");
    var m = w && w.getMap && w.getMap();
    if (m) m.closePopup();
  } catch (e) {}
}
document.addEventListener("click", function (e) {
  var el = e.target.closest(
    ".picker-explore, .picker-about, .site-card[data-site], .recent-chip[data-site]");
  if (!el) return;
  e.preventDefault();
  var site = el.getAttribute("data-site") || "";
  if (!site || !window.Shiny || !Shiny.setInputValue) return;
  if (el.classList.contains("picker-about")) {
    Shiny.setInputValue("siteInfo", site, { priority: "event" });
    return;
  }
  var label = el.getAttribute("data-label") || site;
  smtLoadStart(label + " · loading…");
  var input = el.classList.contains("recent-chip") ? "recentPick" : "siteExplore";
  Shiny.setInputValue(input, site, { priority: "event" });
});

// ---- browser Back/Forward -------------------------------------------------
// Picking a site pushes ?site=CODE; Back pops it. Report the code the URL now
// holds (empty on the picker) and let the server load or return to the picker.
window.addEventListener("popstate", function () {
  if (!window.Shiny || !Shiny.setInputValue) return;
  var code = "";
  try { code = new URLSearchParams(location.search).get("site") || ""; } catch (e) {}
  Shiny.setInputValue("navSite", code, { priority: "event" });
});

// ---- Shiny custom message handlers ---------------------------------------
// Register the Shiny custom-message handlers. IMPORTANT: do NOT gate this on
// DOMContentLoaded — htmlwidget/bslib dependency scripts can push this file's
// execution past the DOMContentLoaded event, in which case a
// `addEventListener("DOMContentLoaded", …)` callback never fires and EVERY
// handler below would silently fail to register (this is exactly the bug that
// left invSaveSite/kickMaps dead). Instead register as soon as `Shiny` exists,
// polling briefly until it does.
// Shiny's addCustomMessageHandler THROWS if a name is already registered, which
// would abort the whole batch (leaving later handlers — invSaveSite, kickMaps —
// unregistered). Guard each one so a duplicate is a no-op, and so the registration
// is safe to run more than once across init events.
function invAddH(name, fn) {
  if (!window.Shiny || !Shiny.addCustomMessageHandler) return;
  try { Shiny.addCustomMessageHandler(name, fn); } catch (e) { /* already registered */ }
}
function invRegisterHandlers() {
  if (!window.Shiny || !Shiny.addCustomMessageHandler) return false;
  window.__invHandlers = true;     // marker (not a guard; invAddH is per-handler idempotent)
  {
    invAddH("countUp", function (_msg) {
      setTimeout(runCounters, 60);
    });
    // Persist the loaded site: writes BOTH localStorage keys (last-site + the
    // recents ring) in this ONE place. The server fires it on every successful
    // load; never on the splash. The ring keeps the last 4 distinct codes,
    // newest first, the loaded code promoted to the front.
    invAddH("invSaveSite", function (msg) {
      try {
        var code = msg && msg.site;
        if (!code) return;
        localStorage.setItem("invLastSite", code);
        var raw = localStorage.getItem("invRecents") || "";
        var ring = raw.split(",").map(function (s) { return s.trim(); })
                      .filter(function (s) { return s.length; });
        ring = ring.filter(function (s) { return s !== code; }); // de-dupe
        ring.unshift(code);                                      // newest first
        ring = ring.slice(0, 4);                                 // cap at 4
        localStorage.setItem("invRecents", ring.join(","));
        // hand the refreshed ring back so the splash strip re-renders live
        Shiny.setInputValue("invRecents", ring.join(","), { priority: "event" });
      } catch (e) {}
    });
    // Ready: lift the overlay. After a load that opened a site ({ok: true}),
    // focus moves to the hero band; a refused load sends no ok and moves none.
    invAddH("loadDone", function (msg) {
      smtLoadDone();
      if (msg && msg.ok) {
        if (smtHeroFocusOff) smtHeroFocusOff();
        if (!smtFocusHeroBand()) smtFocusHeroOnNextRender();
      }
    });
    invAddH("smtLoadStart", function (msg) {
      smtLoadStart(msg && msg.label);
    });
    // A Leaflet map that initialised inside a hidden container (the within-site
    // Map tab, or the picker map re-shown after "change site") can paint blank
    // until it recomputes its size. Dispatching 'resize' over several frames
    // makes every Leaflet map invalidateSize. The server kicks this after
    // re-showing the splash and on relevant tab shows.
    invAddH("kickMaps", function (_msg) {
      var kick = function () {
        try { window.dispatchEvent(new Event("resize")); } catch (e) {}
        try {
          if (window.HTMLWidgets && HTMLWidgets.findAll) {
            HTMLWidgets.findAll(".leaflet").forEach(function (w) {
              var m = w.getMap && w.getMap();
              if (m && m.getContainer && m.getContainer().clientWidth > 0) m.invalidateSize();
            });
          }
        } catch (e) {}
        // Leaflet holds back a render that reached the picker while it was
        // hidden (a ?site= load hides the splash) and draws it only when the
        // widget's own resize() runs; a window resize does not call it. Without
        // this, "change site" showed zoom buttons and no map.
        try {
          var el = document.getElementById("nationalPicker"),
              w = el && window.HTMLWidgets && HTMLWidgets.find("#nationalPicker");
          if (w && w.resize && el.clientWidth > 0) w.resize(el.clientWidth, el.clientHeight);
        } catch (e) {}
      };
      requestAnimationFrame(kick);
      [80, 250, 500, 900].forEach(function (t) { setTimeout(kick, t); });
    });
  }
  return true;
}
// Register the custom-message handlers. Learned the hard way:
//   1) DO NOT bind invRegisterHandlers to shiny:connected — a handler bound there
//      (before shiny.js binds its own) that runs first can abort Shiny's connect
//      wiring, stalling the whole input channel (no shiny:busy/idle ever fires).
//   2) A pre-connect / top-level registration is DROPPED: Shiny (re)initialises
//      its handler registry during connection, so anything added before the
//      session settles never receives messages.
//   3) Shiny's addCustomMessageHandler THROWS on a duplicate name, so re-running
//      registration must be per-handler guarded (invAddH) or the batch aborts.
// Robust recipe: register only AFTER init, on shiny:sessioninitialized and on the
// first shiny:idle (registry settled by then; not in the connect-wiring chain).
// invAddH makes each call idempotent, so running it on both events is safe and the
// later run is what actually sticks onto the settled registry.
if (window.jQuery) {
  jQuery(document).on("shiny:sessioninitialized", invRegisterHandlers);
  jQuery(document).one("shiny:idle", invRegisterHandlers);
}

// ---- 2026-10 audit: QC processing-status flag chips ----------------------
// One delegated handler for the QC flag chips rendered by output$qcFlagChips.
// Chips are native buttons, so Enter and Space already fire click; the keydown
// path covers any non-button .qc-flag-click element. The server validates the
// value against the known status levels and toggles the selection.
(function () {
  function pickQcStatus(el) {
    if (!el || !window.Shiny || !Shiny.setInputValue) return;
    var status = el.getAttribute("data-status");
    if (!status) return;
    Shiny.setInputValue("qcStatusPick", status, { priority: "event" });
  }
  document.addEventListener("click", function (e) {
    var el = e.target.closest && e.target.closest(".qc-flag-click");
    if (el) pickQcStatus(el);
  });
  document.addEventListener("keydown", function (e) {
    if (e.key !== "Enter" && e.key !== " ") return;
    var el = e.target.closest && e.target.closest(".qc-flag-click");
    if (!el || el.tagName === "BUTTON") return;
    e.preventDefault();
    pickQcStatus(el);
  });
})();
