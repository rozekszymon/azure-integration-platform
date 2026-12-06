#!/usr/bin/env bash
# Regenerates the terraform-docs section of every module README.
set -euo pipefail
cd "$(dirname "$0")/.."
find terraform/modules -name versions.tf -not -path '*/.terraform/*' -exec dirname {} \; | sort | while read -r dir; do
  terraform-docs --config .terraform-docs.yml "$dir"
done
