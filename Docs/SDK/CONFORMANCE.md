# iOS SDK verification

The [native trace](../Conformance_Trace.md) maps the source operations to tests. The [development baseline](../../AEOSTARA_BASELINE_REFERENCE.md) identifies the exact inputs for `0.1.0-rc.2`. Run from the iOS checkout.

```sh
python3 -B Tools/SDK/release_configuration.py
python3 -B ci/branch_alignment_checker.py . --profile platform_ios
python3 -B ci/compliance_checker.py .
swift test
swift test -c release
```

Compare the source version and authority pins before generating the Xcode project. To refresh the native framework membership after adding a source file, run `python3 -B Tools/SDK/generate_framework_project.py --platform ios --source . --output SDK` and review the diff. Final builds regenerate the project in an external directory and check it against the committed project. Packaging verifies the build identity, codeword digest and framework inventory.

Source tests, simulator execution, device compilation, extracted binary consumers and distribution checks have separate scopes. Final archives require a clean commit and external build receipts. The RC1 guide, simulator results and archived consumer tests describe the earlier candidate only. This document provides reproduction steps and makes no RC2 qualification claim.
