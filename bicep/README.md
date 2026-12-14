# Bicep modules

Bicep modules follow the same split as the Terraform ones:

```text
bicep/
  modules/
    basic/       one Azure resource per module
    composite/   combined modules (shared, workload and application layers)
  examples/
```

Available now:

- [`modules/basic/naming`](modules/basic/naming/README.md): naming functions with the same output as the
  Terraform naming module (checked by `scripts/check-naming-parity.sh`).
