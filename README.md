# Aeostara Apple SDK 0.1.0-rc.2

This repository coordinates the independent macOS and iOS SDKs. RC2 is a source candidate. The host tests passed for both implementations. Xcode archives, simulator runs and binary consumer checks remain pending. The [RC1 packages](https://github.com/flynn33/Aeostara-Mac-iOS/releases/tag/sdk/apple/v0.1.0-rc.1) retain their original ASH version.

| Branch | Role | Public products |
|---|---|---|
| `main` | Coordination, governance and release metadata; no native runtime | None |
| `platform/macos` | Native macOS implementation, minimum macOS 13 | `AeostaraMacDomain`, `AeostaraMacServices` |
| `platform/ios` | Native iOS implementation, minimum iOS 16 | `AeostaraDomain`, `AeostaraServices` |

Domain-only selection links Domain. Services selection includes its platform Domain dependency. The implementations and permanent branch histories do not merge into each other or into `main`.

## SDK consumption boundary

Use only the named public SDK products and their declared dependency closure. Do not copy, vendor, submodule, recursively import, or link this entire repository into an application. Architecture/specification sources are authorities to read; tests and corpora are verification material; examples are references. Application templates, when explicitly designated, become application-owned code. These roles do not make the repository a runtime dependency. The macOS CLI is a separate executable. The iOS app shell is not the SDK and is not designated a production template. Package-manager source fetching alone is not whole-repository incorporation: actual product selection, linkage, resources, and source ownership determine the boundary.

For binary releases, install the extracted platform SDK as a local Swift package using its named products. Distribution includes platform SDK ZIPs, separate consumer-owned examples, an integration/qualification guide, a versioned release manifest, and `SHA256SUMS`. GitHub's automatically generated repository-source archives are not the SDK binaries. Platform-prefixed source tags record provenance rather than a shared conventional SwiftPM SemVer package index.

## Semantic authority

RC2 pins Aeostara `22cf8e5` and the ASH Pattern System `72b0a4e`. Both follow ASH-Model 1.1.0. Keep original observations intact, rebuild actions from trusted versioned records, and obtain a fresh decision before reusing a recovery plan. See [coordinated release record](SDK_RELEASE.md), [baseline reference](AEOSTARA_BASELINE_REFERENCE.md), [branch isolation](BRANCH_ISOLATION.md), and [platform status](PLATFORM_STATUS_MATRIX.md).

The application owns explicit semantic mappings, recognized valid states, desired intent, policies, authorized filesystem scope, consent and lifecycle. Optional lean diagnostics do not replace mandatory durable audit or verified backup/restoration. Rich development diagnostic targets, producer tests, the macOS CLI, the iOS app shell and external authority material are excluded from SDK runtime packages.

## License and maintenance

Copyright (c) 2026 James Daley, Raven Forge Software. Licensed under the Apache License, Version 2.0 in [LICENSE](LICENSE). Outside contributions are not accepted; see [CONTRIBUTING](CONTRIBUTING.md). Historical migration receipts preserve their original identities and do not constitute current SDK acceptance.

You must give credit to James Daley, Raven Forge Software, for Aeostara for Mac and iOS. Keep that credit with every copy or product that uses this work. Keep the LICENSE and NOTICE files, keep the copyright lines in the source, and state the changes you make.
