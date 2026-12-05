#!/usr/bin/env bash
# After a push to the watched branch, wait until Connect and the Pages cover
# serve this commit. Both print the release identity committed in
# release/production-identity.json; scripts/post_deploy_smoke.sh polls (up to
# 15 minutes) until the served identity equals it. Then a real browser opens
# both surfaces and makes one round trip through the Shiny server.
# The check workflow proves on the same push that the committed identity
# matches the committed files, so this script needs no R.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
bash scripts/post_deploy_smoke.sh
npm ci --ignore-scripts --no-audit --no-fund
./node_modules/.bin/playwright install --with-deps chromium
node scripts/post_deploy_browser.mjs
