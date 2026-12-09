# Working in azure-integration-platform

- Terraform modules: follow `skills/azure-terraform-module/SKILL.md`.
- Bicep modules: follow `skills/azure-bicep-module/SKILL.md`.
- Validate with `./scripts/validate.sh` and regenerate docs with `./scripts/docs.sh` before opening a PR. Never push to main.
- Diagrams: draw.io only, with Azure (and Terraform/GitHub) icons. Commit the `.drawio` and a PNG export to `docs/diagrams/`; see `scripts/diagrams/README.md`.
- This repository is public: no client names, client code, IP ranges, tenant, subscription or group IDs.
- Role assignments: only roles from `terraform/modules/basic/role_catalogue/roles.json`, only to `Group` or
  `ServicePrincipal`; a new role goes into the catalogue and the pipeline condition first
  (`docs/security/role-assignments.md`). Production (`prd`) deploys only from `main`.

## What belongs here

This is the published, open-source repository. It holds finished, verified work only: modules, pipelines,
samples, skills and docs. Changes arrive as squashed pull requests that are green in CI and, for anything
that deploys, tested on a real Azure subscription first. Lessons learned are written as rules in
`docs/lessons/` and the module docs, never as a log of failed attempts. Every release adds an entry to
`CHANGELOG.md`. No devlogs, drafts or experiment notes.
