# Migration to 0.1.0-rc.2

## Updating an RC1 application

RC2 binds ASH-Model 1.1.0 and APS 2.0.0-dev.1. The coordinate convention, identities and operational contracts changed. Upgrade both iOS products together.

1. Save the old package, application configuration and evidence. Retain raw observations in their original coordinate order. Do not swap the last two bits of an observed state.
2. Rebuild the 16-mask table from the current authority. The old fourth generator `100110010` (306) is still a valid observation. The new fourth generator `100110001` (305) is mask `APS-CW-09` for message `0001`. Reconstruct stored actions from a trusted message or rank with known provenance. Block ambiguous legacy records until the application can supply original intent.
3. Regenerate realm IDs, orbit membership, transition definitions, hashes, projections and cached plans. For example, `APS-TRANSITION-CW-09` takes `APS-REALM-000` to `APS-REALM-305`. Use nine integer bits for coordinates. Hash the compact UTF-8 JSON array without a trailing newline. Omit `projectedState` unless mapping returned `MAPPED`.
4. Reassess using the current application context and runtime mode. Resolve multiple reachable targets with an explicit preference. Replace legacy normalization decisions with a fresh assessment. Revalidate policy, audit and backup before any write.
5. Rebuild and test the application against the extracted iOS package. Roll back the application, SDK and stores together if validation fails.

## Application responsibilities

The Apple SDKs use separate compiled packages. Keep native macOS and iOS module names and implementations separate. Select the platform's extracted binary package and its named product. The macOS CLI and iOS demonstration app remain source development consumers; neither ships in an SDK runtime ZIP.

Provide explicit source-bearing semantic mappings, known-valid facts, intent constraints, real referenced diagnostic chains, registered policies and native resource ownership. Historical context-free healing constructors remain available where compatible, but invocation without the required context now fails before I/O. Arbitrary JSON structural drift is not a substitute for ASH projection or correction proof. Update caller composition rather than suppressing this failure.

Request policy files deliberately. Missing, malformed or violated provided policy fails closed, including no-action paths. Mandatory audit is independent of optional diagnostics. Choose fresh backup destinations: existing backups are never overwritten. A failed or unverified restore no longer reports successful rollback. Terminal containment/halt requires application-owned lifecycle handling.

Canonical JSON and pointer semantics replace lossy dotted-key and Boolean/number comparisons in healing paths. Review any caller that relied on conflating null/missing, flattening arrays or silently accepting unavailable evidence. Use the current `AeostaraContract` types for the baseline interface.

Public release diagnostics are bounded, lean and optional. Rich diagnostic components are development-only. Do not link the internal development target into production, invent SDK provenance in consumer metadata, or place sensitive payloads in telemetry. Export into a private caller-owned directory and handle structured partial failures.

First-party Apple source and SDK binaries are licensed under the Apache License, Version 2.0 in `LICENSE`. Copyright remains with James Daley, DBA: Raven Forge Software. Commercial use is allowed. Retain the LICENSE and NOTICE, credit James Daley for this project, and mark changes so provenance stays intact. External authorities and third-party materials retain their own controlling terms. See `LICENSE` and any applicable notice. Historical reports remain records of their original work and are not current SDK acceptance.
