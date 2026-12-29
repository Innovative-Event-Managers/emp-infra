#!/usr/bin/env bash
# Checks all layers on the PC. It does not connect to the cluster and changes nothing.
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in kustomize kubeconform; do
  command -v "$tool" >/dev/null || { echo "Missing tool: $tool"; exit 1; }
done

fail() { echo "FAIL: $*"; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "1. Build and check the schema of each layer"
kustomize build clusters/vps > "$tmp/cluster.yaml"
for file in clusters/vps/0*.yaml; do
  path=$(sed -n 's/^  path: \.\///p' "$file")
  [ -d "$path" ] || fail "$file points to '$path', which is not a folder"
  kustomize build "$path" > "$tmp/$(basename "$file")"
done
kubeconform -strict -summary -kubernetes-version 1.37.0 \
  -schema-location default \
  -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
  "$tmp"/*.yaml

echo "2. Each dependsOn name is a real layer"
for file in clusters/vps/0*.yaml; do
  for dep in $(sed -n '/^  dependsOn:/,/^  [a-z]/s/^    - name: //p' "$file"); do
    [ -f "clusters/vps/$dep.yaml" ] || fail "$file depends on '$dep', which does not exist"
  done
done

echo "3. pg-prod is protected"
grep -q '^  prune: false$' clusters/vps/04-databases-prod.yaml || fail "04-databases-prod must have prune: false"
grep -q 'prune: disabled' databases/prod/cluster.yaml || fail "pg-prod has no prune: disabled annotation"
grep -q 'storageClass: local-path-retain' databases/prod/cluster.yaml || fail "pg-prod must use local-path-retain"
grep -q '^reclaimPolicy: Retain$' infrastructure/configs/storage/local-path-retain.yaml || fail "local-path-retain must have Retain"
grep -A6 '^  name: prod$' infrastructure/configs/namespaces/namespaces.yaml | grep -q 'prune: disabled' || fail "namespace prod has no prune: disabled annotation"

echo "4. No Secret objects and no known token formats"
if grep -rnE '^kind: Secret$' --include='*.yaml' .; then fail "a Secret object is in the repository"; fi
if grep -rnE 'dp\.(st|pt|sa)\.[A-Za-z0-9]|gh[pousr]_[A-Za-z0-9]{20}|github_pat_|BEGIN [A-Z ]*PRIVATE KEY' --include='*' --exclude-dir=.git --exclude=validate.sh .; then
  fail "a token or a private key is in the repository"
fi

echo "OK: all checks passed"
