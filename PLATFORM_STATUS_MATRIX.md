# SDK 0.1.0-rc.2 verification

| Source branch | Host Debug | Host optimized | Platform packaging |
|---|---:|---:|---|
| `platform/macos` | 134 passed | 133 passed | Xcode archive and packaged consumer verification pending |
| `platform/ios` | 135 passed | 131 passed | Simulator, device build, Xcode archive and packaged consumer verification pending |

Both suites ran on an arm64 macOS host using Swift 6.4 and the open-source Swift XCTest implementation. Each suite includes exhaustive checks over 512 states and 16 transitions. Debug-only checks account for the different totals. The [manifest](SDK_RELEASE.json) records the commits and framework configuration hashes. Coordination `main` contains no native implementation.

[RC1 results](https://github.com/flynn33/Aeostara-Mac-iOS/blob/sdk/apple/v0.1.0-rc.1/PLATFORM_STATUS_MATRIX.md) apply to the earlier release only.
