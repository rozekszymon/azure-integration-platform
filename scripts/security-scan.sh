#!/usr/bin/env bash
# Security guardrails, run locally and in CI (.github/workflows/terraform.yml, job "security"):
#   1. gitleaks: no secrets in the working tree or the git history (.gitleaksignore lists reviewed false positives)
#   2. Checkov: IaC and workflow misconfigurations (.checkov.yaml lists skipped checks with their reasons)
#   3. Every GitHub Action is pinned to a full commit SHA (a moved tag cannot change what runs)
#   4. Root configurations commit their provider lock file
# Needs gitleaks (>= 8.19) and checkov on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> gitleaks (working tree)"
gitleaks dir --no-banner --redact .
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "==> gitleaks (history)"
  gitleaks git --no-banner --redact .
fi

echo "==> checkov"
checkov --config-file .checkov.yaml

echo "==> actions pinned to a commit SHA"
unpinned=$(grep -rhoE 'uses:[[:space:]]*[^ #]+' .github/workflows | sed -E 's/uses:[[:space:]]*//' |
  grep -vE '^\./' | grep -vE '@[0-9a-f]{40}$' || true)
if [ -n "$unpinned" ]; then
  echo "Not pinned to a full commit SHA:" >&2
  echo "$unpinned" >&2
  exit 1
fi

echo "==> provider lock files of root configurations"
for dir in terraform/examples/* terraform/platform/*; do
  [ -f "$dir/versions.tf" ] || continue
  [ -f "$dir/.terraform.lock.hcl" ] || { echo "Missing $dir/.terraform.lock.hcl (terraform providers lock -platform=linux_amd64 -platform=windows_amd64 -platform=darwin_arm64 -platform=darwin_amd64)" >&2; exit 1; }
done

echo "Security scan OK."
