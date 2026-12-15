#!/usr/bin/env bash
# Refuses the npm-cli artifact unless npm-cli.yml in alienplatform's build repository built it: SHA256SUMS covers
# tarballs.txt and the five tarballs, and the attestation npm-cli.yml made (npm-cli.sigstore.json) names each of
# them, SHA256SUMS too.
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
# The owner and path alone match npm-cli.yml in any of the owner's repositories, so the certificate's repository id
# must be the build repository's: an id stays with a renamed repository and is never given to another one.
repository_id=1489730499 # the build repository's id
args+=(--format json --jq '[.[].verificationResult.signature.certificate.sourceRepositoryIdentifier | tostring] | unique | join(",")')
for file in SHA256SUMS tarballs.txt "${tarballs[@]}"; do
  ids="$(gh attestation verify "$file" "${args[@]}")" || fail "$file has no attestation from npm-cli.yml${ref:+ at $ref}"
  [[ $ids == "$repository_id" ]] || fail "$file was attested by npm-cli.yml in repository ${ids:-(none)}, not $repository_id"
  printf 'npm verify: %s: attested by npm-cli.yml in repository %s%s\n' "$file" "$repository_id" "${ref:+ at $ref}"
done
