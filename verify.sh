#!/usr/bin/env bash
# Refuses the npm-cli artifact unless alienplatform's npm-cli.yml built it: SHA256SUMS covers tarballs.txt and the
# five tarballs, and the attestation npm-cli.yml made (npm-cli.sigstore.json) names each of them, SHA256SUMS too.
#   verify.sh <npm-cli dir> [<git ref the run built, e.g. refs/heads/main>]
# It goes to the root of the public repository, whose npm-publish.yml runs it before publishing; npm-cli.yml
# runs this copy on its own artifact. The check reads only the bundle and the trusted roots gh fetches without
# signing in (Sigstore's and GitHub's): it needs no token, though the repository that built it is private.
set -euo pipefail

fail() {
  printf 'npm verify: %s\n' "$*" >&2
  exit 1
}

dir="${1:?usage: verify.sh <npm-cli dir> [<git ref>]}"
ref="${2:-}"
cd "$dir"
[[ -f npm-cli.sigstore.json ]] || fail "$dir has no npm-cli.sigstore.json"
sha256sum --check --strict --quiet SHA256SUMS || fail "a file does not match SHA256SUMS"
mapfile -t tarballs <tarballs.txt
[[ ${#tarballs[@]} -eq 5 ]] || fail "tarballs.txt names ${#tarballs[@]} tarballs, not 5"
for tarball in "${tarballs[@]}"; do
  grep -q "  $tarball\$" SHA256SUMS || fail "SHA256SUMS does not cover $tarball"
done

args=(--bundle npm-cli.sigstore.json --owner alienplatform
  --cert-identity-regex '^https://github\.com/alienplatform/[^/]+/\.github/workflows/npm-cli\.yml@.+$'
  --deny-self-hosted-runners)
if [[ -n $ref ]]; then args+=(--source-ref "$ref"); fi
for file in SHA256SUMS tarballs.txt "${tarballs[@]}"; do
  gh attestation verify "$file" "${args[@]}" >/dev/null || fail "$file has no attestation from npm-cli.yml${ref:+ at $ref}"
  printf 'npm verify: %s: attested by npm-cli.yml%s\n' "$file" "${ref:+ at $ref}"
done
