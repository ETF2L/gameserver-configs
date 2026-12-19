#!/bin/bash
## Builds both archives with generate_configs.sh and checks that the committed
## whitelists match the ones it downloaded from whitelist.tf.
set -euo pipefail
cd "$(dirname "$0")/../.."

bash -e ./generate_configs.sh

# The first line of a download is its timestamp; everything else must match the commit.
stale=$(git diff -I'^// Whitelist generated at ' -- configs)
if [ -n "$stale" ]; then
  echo "$stale" | head -n 200
  echo "::error::The committed whitelists differ from whitelist.tf. Run generate_configs.sh and commit the result."
  exit 1
fi
