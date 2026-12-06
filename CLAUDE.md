# Working in azure-integration-platform

- Terraform modules: follow `.claude/skills/azure-terraform-module/SKILL.md`.
- Bicep modules: follow `.claude/skills/azure-bicep-module/SKILL.md`.
- Validate with `./scripts/validate.sh` and regenerate docs with `./scripts/docs.sh` before opening a PR. Never push to main.
- Diagrams: draw.io only, with Azure (and Terraform/GitHub) icons. Commit the `.drawio` and a PNG export to `docs/diagrams/`; see `scripts/diagrams/README.md`.
- This repository is public: no client names, client code, IP ranges, tenant, subscription or group IDs.

## What belongs here

This is the published, open-source repository. It holds finished, verified work only: modules, pipelines,
samples, skills and docs. Changes arrive as squashed pull requests that are green in CI and, for anything
that deploys, tested on a real Azure subscription first. Lessons learned are written as rules in
`docs/lessons/` and the module docs, never as a log of failed attempts. Every release adds an entry to
`CHANGELOG.md`. No devlogs, drafts or experiment notes.
