# Native iOS baseline and authority

This permanent `platform/ios` branch owns the Swift implementation in `AeostaraDomain` and `AeostaraServices`, plus the existing producer-only `AeostaraApp` shell and tests. The Apple SDK public library boundary is Domain and Services. Platform histories remain separate; native implementation is never merged into main or the macOS branch.

ASH canonical semantics at `72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123` govern the Aeostara base at `22cf8e5d15f8738ac39abfed1b0337fd135dd12a`. The [baseline reference](../AEOSTARA_BASELINE_REFERENCE.md) pins APS 2.0.0-dev.1 and ASH-Model 1.1.0. The [migration provenance](../MIGRATION_PROVENANCE.md) records the original import. ASH controls semantic conflicts. The base defines the complete observation, projection, diagnosis, classification, recoverability, planning, policy, backup, controlled execution, verification and recovery contracts. This branch owns native mechanics and must demonstrate their actual conformance.

The `specs/` files retained here document legacy native API shapes and test references. They are subordinate compatibility material. The old generic healing algorithms and architecture descriptions were retired because they described a different branch model and allowed behavior inconsistent with the bound lifecycle. Original content remains in the native Git history beginning at the migration records; its removal does not change that history.

Run the [native verification steps](SDK/CONFORMANCE.md) against this candidate. Source and binary evidence apply only to the exact tested revision. The SDK has no runtime dependency on external authority repositories or Forsetti.

SDK runtime packages include only the named public compiled frameworks and their relative binary package metadata. App shell, tests, legacy specifications, development collectors, authority repositories and raw diagnostics remain outside distribution. Current release qualification is reported in the reviewed SDK conformance and release records when those records exist; this baseline note asserts no passing release gate.
