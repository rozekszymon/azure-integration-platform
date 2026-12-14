# Security guardrails

Secure defaults are only half of it: something has to stop a regression. Four layers, each catching what the one
before can miss.

![Security guardrails](../diagrams/security-guardrails.png)

| Layer | What | Where |
| --- | --- | --- |
| Code | Module defaults (no keys, deny by default, exact roles, OAuth app roles) and `terraform test` asserts on the posture | modules, `tests/` |
| Pull request | `scripts/security-scan.sh`: gitleaks (files + history), Checkov (Terraform + workflows), actions pinned to commit SHAs, provider lock files | `.github/workflows/terraform.yml` job `security`, `.checkov.yaml`, `.gitleaksignore` |
| Pipeline | plan identity Terraform Plan Reader, deploy identity Contributor on its resource groups, RBAC Administrator condition, `prd` only from `main`, `-lockfile=readonly` | [pipeline identities](pipeline-identities.md), [role assignments](role-assignments.md) |
| Azure | built-in Azure Policy definitions, Audit first, then Deny | next release, after its live test |

## Run it locally

```bash
./scripts/security-scan.sh      # needs gitleaks >= 8.19 and checkov on PATH
```

A new Checkov finding fails the build. Either fix it or add the check to `.checkov.yaml` with a one-line reason;
a skip without a reason is not merged. A gitleaks false positive goes into `.gitleaksignore` (fingerprint) after
review; a real leak is rotated first, then removed.

## Supply chain

- Every action is pinned to a full commit SHA with the version as a comment; Dependabot (`.github/dependabot.yml`)
  proposes updates weekly. A moved or hijacked tag cannot change what runs.
- Root configurations (`terraform/examples/*`, `terraform/platform/*`) commit `.terraform.lock.hcl` with hashes for
  linux, windows and macOS; pipelines run `terraform init -lockfile=readonly`. Update with
  `terraform providers lock -platform=linux_amd64 -platform=windows_amd64 -platform=darwin_arm64 -platform=darwin_amd64`.
- CI installs gitleaks from a pinned release with a checksum check and Checkov at a pinned version.

## Azure Policy (next release)

The fourth layer assigns built-in Azure Policy definitions (Service Bus and Event Grid local auth off, Storage shared
key off, Key Vault RBAC, purge protection and firewall, Application Insights Entra ingestion), Audit first and Deny
once compliant. It ships after its own live test on a real subscription; until then the first three layers apply.

## Microsoft docs

- [Security hardening for GitHub Actions: pin actions to a full-length commit SHA](https://docs.github.com/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#using-third-party-actions)
- [Dependency lock file](https://developer.hashicorp.com/terraform/language/files/dependency-lock)
- [Azure Policy built-in definitions](https://learn.microsoft.com/azure/governance/policy/samples/built-in-policies)
- [Microsoft cloud security benchmark](https://learn.microsoft.com/security/benchmark/azure/introduction)
- [Assign a policy with Azure CLI](https://learn.microsoft.com/azure/governance/policy/assign-policy-azurecli)
