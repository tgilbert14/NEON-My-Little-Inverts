#!/usr/bin/env bash
# This app's own tests. check.yml runs this after the packages are installed;
# run it yourself with `bash ci/test.sh` before you push.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The browser and the server must agree on message names, and the cover page
# and in-app Living Poster must keep their agreed content.
node scripts/check_custom_message_handlers.mjs
node scripts/check_cover.mjs

# The RELEASE-2026 source, science and producer contracts, the release
# verifier, and the loaded app's static contract. All offline.
Rscript --vanilla scripts/test_inv_source_contract.R
Rscript --vanilla scripts/test_inv_science_contract.R
Rscript --vanilla scripts/test_inv_producer.R
Rscript --vanilla scripts/test_inv_release_verifier.R
Rscript --vanilla scripts/check_loaded_app_contract.R

# The committed bundles: the exact 34-site roster, the frozen headline
# oracles and the manifest's package provenance.
# shellcheck disable=SC2016
Rscript --vanilla -e 'source("scripts/inv_release_verifier.R"); summary <- inv_verify_release_data("."); stopifnot(identical(summary$sites, 34L))'
Rscript --vanilla scripts/verify_refresh_candidate.R

# The committed data family is exactly the publication allowlist: 34 site
# bundles, the release contract and source receipt, three indexes, the demo
# bundle, the yearly feed behind the climate card, and the climate layer's
# weather file, driver table and aquatic settings. The refresh validator
# packages the same list; a stray file fails here.
expected_sites=(ARIK BARC BIGC BLDE BLUE BLWA CARI COMO CRAM CUPE FLNT GUIL HOPB KING LECO LEWI LIRO MART MAYF MCDI MCRA OKSR POSE PRIN PRLA PRPO REDB SUGG SYCA TECR TOMB TOOK WALK WLOU)
expected_data=$({
  printf 'data/sites/%s.rds\n' "${expected_sites[@]}"
  printf '%s\n' data/release_contract.rds data/source_receipt.json data/site_index.rds \
    data/cross_site.rds data/search_index.rds data-sample/demo.rds \
    data/annual_signals.rds data/climate_aquatic.rds data/driver_priors.csv \
    data/aquatic_settings.csv
} | LC_ALL=C sort)
actual_data=$(git ls-files -- data data-sample | LC_ALL=C sort)
if [[ "$actual_data" != "$expected_data" ]]; then
  echo "The committed data files differ from the publication allowlist:" >&2
  diff <(printf '%s\n' "$expected_data") <(printf '%s\n' "$actual_data") >&2 || true
  exit 1
fi
echo "data inventory ok: $(printf '%s\n' "$actual_data" | wc -l | tr -d ' ') files match the publication allowlist"

# The committed site index, cross-site index, search index and demo bundle
# must be what the committed site bundles produce.
Rscript --vanilla scripts/check_derived_drift.R

# The climate driver card: the shared climate layer (version 2026-12-3) passes
# its own tests and is published whole; the yearly feed it reads is what the
# committed bundles give; and the feed and the card keep their rules.
Rscript --vanilla scripts/test_climate.R
Rscript --vanilla -e 'source("R/climate.R"); climate_ci_check("data", "aquatic", c("inv_density", "inv_ept_share"))'
feed_tmp="$(mktemp -d)/annual_signals.rds"
Rscript --vanilla scripts/build_annual_signals.R "$feed_tmp" >"${feed_tmp%.rds}.log"
Rscript --vanilla scripts/check_annual_signals.R "$feed_tmp"
Rscript --vanilla scripts/test_annual_signals.R
# The NEON boutNumber block the refresh run writes to its job summary and to
# the review issue or pull request comment: its fixtures, and the block for the
# build just above.
bash scripts/test_bout_number_summary.sh "${feed_tmp%.rds}.log"

# The release identity: its writer and the post-deploy probe pass their own
# fixtures, and the committed identity and Pages receipt match the committed
# files and manifest.
Rscript --vanilla scripts/test_release_identity.R
bash scripts/test_post_deploy_smoke.sh
INV_RELEASE_IDENTITY_MODE=verify INV_WRITE_PAGES_RELEASE=1 \
  Rscript --vanilla scripts/write_release_identity.R
cmp -s release/production-identity.json docs/release.json

# The local rewrite that `node ci/manifest.mjs fix` runs must reproduce the
# committed identity exactly and put manifest.json back unchanged.
identity_files=(release/production-identity.json docs/release.json manifest.json)
before=$(git hash-object "${identity_files[@]}")
Rscript --vanilla scripts/regen_release_identity.R >/dev/null
after=$(git hash-object "${identity_files[@]}")
if [[ "$before" != "$after" ]]; then
  echo "scripts/regen_release_identity.R changed the committed identity or manifest." >&2
  exit 1
fi
echo "identity rewrite ok: a local rewrite reproduces the committed identity"
