# Public API

`AeostaraDomain` owns immutable contracts, canonical JSON, explicit semantic context, ASH binding and lifecycle planning. `AeostaraContract` represents 61 base schemas, including `OperationalContext` and `StateAssessment`. Platform-owned coding boundaries validate required fields and enum/type constraints; missing evidence is a typed failure, not a fabricated diagnostic or proof. Contract JSON member names follow the pinned schemas, independently of Swift spelling. `AuditEvent.eventSequence` uses `JSONInteger` to preserve the schema’s unbounded integer range; `intValue` is optional when a caller needs a machine-sized integer. Coordinates and masks require literal integer bits. General integer fields admit mathematically integral decimal values.

The canonical JSON layer retains raw UTF-8 key identity, ordered arrays, Boolean versus number, null versus missing, and JSON Pointer token boundaries. Document identities use SHA-256 over canonical bytes. Provide source references with observed snapshots and desired intent. Do not bridge arbitrary configuration through lossy dotted paths or infer meaning from `NSNumber`.

`SemanticContext` registers caller-owned mappings and known-valid facts. A mapping must have one defined result and a matching source-bearing rule; absent or ambiguous context fails before mutation. A valid state alone cannot authorize correction.

## States, masks and assessment

Every nine-bit signature identifies a realm, including odd-weight observations. The doubly even binary [9,4,4] code has 16 masks with weight distribution 1 at zero, 14 at four and 1 at eight. The ascending XOR span of `111100000`, `110011000`, `101010100` and `100110001` defines the mask ranks. XOR preserves the eighth coordinate (b7) and parity. The action partitions the 512 states into 32 orbits of 16.

`NativeAshBindingProvider.assess` returns a structural result without a class or recovery category if context or runtime mode is absent. With both present it applies the operating mode and the application's stable-state set. This example selects an explicit target among two reachable candidates.

```swift
import AeostaraDomain

let context = try AeostaraContract.OperationalContext(
    contextID: "user-preferences",
    allowedStableStates: ["000000000", "001100101"],
    preferredState: "000000000"
)
let assessment = try NativeAshBindingProvider.assess(
    candidate: .string("100110001"), context: context, runtime: .NORMAL
)
```

The result is `CORRECTABLE` via `APS-CW-09`. Omitting the preference yields `UNSTABLE` and `TARGET_RESOLUTION_REQUIRED`. The caller must resolve that ambiguity before correction. An allowed state is `STABLE`. An observation with no reachable stable target is `DEGRADED` and needs fallback. Restricted modes preserve their restrictions. `verifyCorrection` replays the assessment with the current context and checks a fresh observation of the selected stable target. Assessment and verification perform no writes.

## Execution and diagnostics

`AeostaraServices` supplies native filesystem/resource adapters used by Domain’s public `NativeHealingEngine` orchestration. Dry-run/planning is observation-only. Healing evaluates supplied policy, acquires a resource lease, persists mandatory audit, creates and verifies an exclusive backup, executes the prebuilt plan, and verifies actual resulting bytes. Recovery receipts distinguish successful mutation, exact rollback, fallback, containment and halt. A failed restore must not be reported as successful rollback.

The diagnostic API is a separate typed contract in Domain: closed stages/outcomes/fault codes, UUID identities, causal links, limits, immutable snapshots and health counters. Services supplies `ReleaseDiagnosticRecorder` and `DiagnosticExporter`. The rich development recorder is an internal source target and is absent from both public products and framework targets. No `@testable import` is needed by the binary consumers.

See [Migration](Migration.md) for necessary safety changes and the source branch `Docs/Conformance_Trace.md` for exact implementation/test mappings. The source tests and binary consumer tests are separate evidence classes, recorded in the coordinated release guide.

Topology profiles support depths zero through six. Depth zero represents one root and no edges. The default `aps-structural-2.0` profile describes ordered paths. The optional `ash-model-1.1.0` profile assigns states and weights from an even-parity root.
