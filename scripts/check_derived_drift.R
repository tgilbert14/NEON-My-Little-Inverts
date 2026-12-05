# The committed derived files must be what the committed site bundles produce.
# Rebuild site_index, cross_site and search_index from the hash-pinned bundles
# in a scratch folder and compare content, not bytes: an .rds file records the
# R version that wrote it, so equal content can still differ in bytes. A bundle
# change without a rebuild, or a derived file edited by hand, fails here.
# The refresh workflow's validator made the same rebuild and compared bytes.
source("scripts/inv_producer.R", local = TRUE)

src <- normalizePath(".")
work <- file.path(tempdir(), "derived-drift")
unlink(work, recursive = TRUE)
dir.create(file.path(work, "data", "sites"), recursive = TRUE)
dir.create(file.path(work, "data-sample"))
inputs <- c("data/release_contract.rds",
            file.path("data/sites", list.files(file.path(src, "data/sites"), "[.]rds$")))
stopifnot(all(file.copy(file.path(src, inputs), file.path(work, inputs))))

inv_rebuild_derived_from_bundles(work, build_search = TRUE)

bad <- 0L
for (f in c("data/site_index.rds", "data/cross_site.rds", "data/search_index.rds",
            "data-sample/demo.rds")) {
  committed <- readRDS(file.path(src, f))
  rebuilt <- readRDS(file.path(work, f))
  if (identical(committed, rebuilt)) {
    cat(sprintf("derived ok: %s\n", f))
  } else {
    bad <- bad + 1L
    eq <- all.equal(committed, rebuilt)
    cat(sprintf("::error title=Derived drift::%s differs from a rebuild: %s\n", f,
                paste(utils::head(if (isTRUE(eq)) "attributes or types differ" else eq, 5L),
                      collapse = "; ")))
  }
}
unlink(work, recursive = TRUE)
if (bad) stop(sprintf("%d committed derived file(s) drifted from their bundles", bad), call. = FALSE)
