#!/usr/bin/env bash
# terraform fmt + init/validate for every module and example, then the example plan tests.
set -euo pipefail
cd "$(dirname "$0")/.."
terraform fmt -check -recursive
for dir in $(find terraform -name versions.tf -not -path '*/.terraform/*' -exec dirname {} \; | sort); do
  echo "==> $dir"
  terraform -chdir="$dir" init -backend=false -input=false >/dev/null
  terraform -chdir="$dir" validate
done
for dir in $(find terraform/examples -name '*.tftest.hcl' -not -path '*/.terraform/*' -exec dirname {} \; | xargs -n1 dirname | sort -u); do
  echo "==> test $dir"
  terraform -chdir="$dir" test
done
