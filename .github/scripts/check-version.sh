#!/bin/bash
## Checks that the version in configs/etf2l.cfg is higher and newer than the latest release.
## Writes "version" and "latest_tag" to $GITHUB_OUTPUT when run in a workflow.
set -euo pipefail
cd "$(dirname "$0")/../.."

version_line='^say ETF2L config version ([0-9]+\.[0-9]+\.[0-9]+) \(([0-9]{4}-[0-9]{2}-[0-9]{2})\)[[:space:]]*$'

fail() {
  echo "::error::$1"
  exit 1
}

# Reads an etf2l.cfg on stdin, prints "<version> <date>".
parse_version_line() {
  local matches
  matches=$(grep -E "$version_line" || true)
  if [ -z "$matches" ] || [ "$(wc -l <<<"$matches")" -ne 1 ]; then
    return 1
  fi
  sed -E "s/$version_line/\1 \2/" <<<"$matches"
}

latest_tag=$(gh release view --json tagName --jq .tagName)

read -r version date < <(parse_version_line < configs/etf2l.cfg) \
  || fail "configs/etf2l.cfg needs exactly one line 'say ETF2L config version X.Y.Z (YYYY-MM-DD)'."
read -r latest_version latest_date < <(git show "refs/tags/$latest_tag:configs/etf2l.cfg" | parse_version_line) \
  || fail "No version line found in configs/etf2l.cfg of the latest release $latest_tag."

highest=$(printf '%s\n' "$latest_version" "$version" | sort -V | tail -n 1)
if [ "$version" = "$latest_version" ] || [ "$highest" != "$version" ]; then
  fail "Version $version in configs/etf2l.cfg is not higher than the latest release $latest_version. Bump it first."
fi
if git rev-parse --quiet --verify "refs/tags/$version" >/dev/null; then
  fail "A tag $version already exists."
fi
if gh release view "$version" >/dev/null 2>&1; then
  fail "A release or draft $version already exists. Publish or delete it first."
fi

# ISO dates compare correctly as strings.
latest_day_on_earth=$(TZ=Etc/GMT-14 date +%F)
if [ "$(date -u -d "$date" +%F 2>/dev/null)" != "$date" ]; then
  fail "The date $date in the version line is not a valid date."
fi
if [[ ! "$date" > "$latest_date" ]]; then
  fail "The date $date in the version line is not newer than $latest_date of release $latest_version. Update it."
fi
if [[ "$date" > "$latest_day_on_earth" ]]; then
  fail "The date $date in the version line is in the future."
fi

echo "Releasing $version ($date), previous release $latest_tag."
{
  echo "version=$version"
  echo "latest_tag=$latest_tag"
} >> "${GITHUB_OUTPUT:-/dev/null}"
