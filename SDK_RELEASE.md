# Apple SDK 0.1.0-rc.2 source candidate

The [source manifest](SDK_RELEASE.json) identifies the two independent platform commits, their configuration hashes and the host test environment. RC2 binary packages are pending. Use the [prior release](https://github.com/flynn33/Aeostara-Mac-iOS/releases/tag/sdk/apple/v0.1.0-rc.1) only with its original versioned records.

## Migration

The doubly even [9,4,4] code now uses the ASH-Model 1.1.0 coordinate convention. Rank 09 changes from mask 306 to 305. Realm 306 remains a valid observation. Preserve observed inputs, rebuild actions from verified versioned evidence and reassess before authorizing writes. Multiple reachable targets require a decision when no eligible preference is present.

Read the platform guides for [macOS](https://github.com/flynn33/Aeostara-Mac-iOS/blob/b98e76dd596254a84a35672c5f54d743b5a0312a/SDK/Documentation/Migration.md) and [iOS](https://github.com/flynn33/Aeostara-Mac-iOS/blob/05cf75da508d356fa2435dedf931b759e8385268/SDK/Documentation/Migration.md). Both branches carry their own implementation, contract tests and SDK packaging configuration.

## Qualification

Both SwiftPM release builds and the Debug and optimized source suites passed on an arm64 macOS host. See the [platform matrix](PLATFORM_STATUS_MATRIX.md). Separate clients using ordinary imports loaded the public Swift interfaces for Domain and Services and verified the rank 09 assessment on the host. A full Xcode installation is required for the framework archives and simulator qualification. Package each branch at its recorded clean commit using its own Tools/SDK scripts. Verify framework membership, linkage, consumer behavior, archives and asset hashes before publishing a coordinated prerelease. Source ZIPs cannot substitute for the binary SDKs.

Retain the [license](LICENSE), [notice](NOTICE) and credit to James Daley, Raven Forge Software.
