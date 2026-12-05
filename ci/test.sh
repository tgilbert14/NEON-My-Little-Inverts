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

# The committed site index, cross-site index, search index and demo bundle
# must be what the committed site bundles produce.
Rscript --vanilla scripts/check_derived_drift.R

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
