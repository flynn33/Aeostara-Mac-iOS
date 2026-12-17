# Aeostara native iOS SDK 0.1.0-rc.2

This permanent `platform/ios` branch owns the native iOS implementation. Applications supply explicit semantics, policy, resources and lifecycle. The binary Swift package exposes two products.

| Product | Closure |
|---|---|
| `AeostaraDomain` | Domain only |
| `AeostaraServices` | Services and `AeostaraDomain` |

The SDK requires iOS 16 or later and Swift tools 5.9. Start with [SDK integration](SDK/Documentation/Integration.md). Review [migration from RC1](SDK/Documentation/Migration.md) before reusing state or transition records.

## SDK consumption boundary

Use only the named public SDK products and their declared dependency closure. Do not copy, vendor, submodule, recursively import, or link this entire repository into an application. Architecture/specification sources are authorities to read; tests and corpora are verification material; examples are references. Application templates, when explicitly designated, become application-owned code. These roles do not make the repository a runtime dependency. The macOS CLI is a separate executable. The iOS app shell is not the SDK and is not designated a production template. Package-manager source fetching alone is not whole-repository incorporation: actual product selection, linkage, resources, and source ownership determine the boundary.

## Authorities and verification

Aeostara is a downstream ASH-based native realization. The [development baseline](AEOSTARA_BASELINE_REFERENCE.md) binds Aeostara `22cf8e5d15f8738ac39abfed1b0337fd135dd12a` to APS `72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123` and ASH-Model 1.1.0. The doubly even binary [9,4,4] code has 16 masks. The eighth coordinate stays fixed during a transition. All 512 observations remain valid as states. See the [native trace](Docs/Conformance_Trace.md) for the operational boundary.

[Verification steps](Docs/SDK/CONFORMANCE.md) cover the version and authority checks, source tests and archive requirements. The RC2 source update carries no binary or publication qualification.

## Repository and license

The native implementation branches do not merge into each other or coordination `main`. No new third-party runtime dependency is present. Copyright 2026 James Daley. Licensed under the Apache License, Version 2.0 in [LICENSE](LICENSE). Commercial use is allowed. Retain the LICENSE and NOTICE, credit James Daley for this project, and mark changes so provenance stays intact. Outside contributions are not accepted; the owner's maintenance policy controls this repository.

You must give credit to James Daley, DBA: Raven Forge Software, for Aeostara for iOS. Keep that credit with every copy or product that uses this work. Keep the LICENSE and NOTICE files, keep the copyright lines in the source, and state the changes you make.
