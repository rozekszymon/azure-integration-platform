# Contributing

Thanks for helping. Issues and pull requests are welcome, from a typo fix to a new module.

## Good first issues

Issues labelled [`good first issue`](https://github.com/rozekszymon/azure-integration-platform/labels/good%20first%20issue)
are small and self-contained, and say which files to touch. Comment on one to take it.

## Before you open a pull request

1. Follow the conventions in [skills/azure-terraform-module/SKILL.md](skills/azure-terraform-module/SKILL.md)
   (Terraform) or [skills/azure-bicep-module/SKILL.md](skills/azure-bicep-module/SKILL.md) (Bicep). Claude Code
   loads them automatically in this repository.
2. Run the checks. They need no Azure credentials:

   ```bash
   ./scripts/validate.sh   # terraform fmt -check, init + validate every module, terraform test for the examples
   ./scripts/docs.sh       # regenerate the inputs/outputs tables with terraform-docs
   ```

3. Add a line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md).

The [terraform workflow](.github/workflows/terraform.yml) runs the same checks on every pull request.

## Rules

- No client names, IP ranges, tenant, subscription or group IDs in code, docs or screenshots.
- Diagrams are drawn in draw.io with the Azure icons; commit the `.drawio` file and a PNG export to `docs/diagrams/`.
- Lessons are written as rules with the reason and the evidence, in [docs/lessons](docs/lessons/README.md).

By contributing you agree that your work is released under the [MIT license](LICENSE).
