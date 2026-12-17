# Public API

`AeostaraMacDomain` owns immutable contracts, canonical JSON, explicit semantic context, ASH binding and lifecycle planning. `AeostaraContract` contains the 61 DTO shapes from the pinned base schemas. Platform-owned coding boundaries validate required fields and enum/type constraints; missing evidence is a typed failure, not a fabricated diagnostic or proof. Contract JSON member names follow the pinned schema, independently of Swift spelling. `AuditEvent.eventSequence` uses `ContractInteger` to preserve the schema’s unbounded integer range; `intValue` is optional when a caller needs a machine-sized integer. Integral decimal JSON values are admitted where the schema requires an integer.

The canonical JSON layer retains raw UTF-8 key identity, ordered arrays, Boolean versus number, null versus missing, and JSON Pointer token boundaries. Document identities use SHA-256 over canonical bytes. Provide source references with observed snapshots and desired intent. Do not bridge arbitrary configuration through lossy dotted paths or infer meaning from `NSNumber`.

`SemanticContext` registers caller-owned mappings and known-valid facts. A mapping must have one defined result and a matching source-bearing rule; absent or ambiguous context fails before mutation. ASH uses the verified nine-coordinate code, all 16 frozen codewords, and 32 orbits. Generation, topology, transition validation, classification, diagnostic chains and recovery selection use the pinned authorities. A state in an orbit alone does not establish an authorized correction.

`AeostaraMacServices` supplies native filesystem/resource adapters used by Domain’s public `NativeHealingService` orchestration. Dry-run/planning is observation-only. Healing evaluates supplied policy, acquires a resource lease, persists mandatory audit, creates and verifies an exclusive backup, executes the prebuilt plan, and verifies actual resulting bytes. Recovery receipts distinguish successful mutation, exact rollback, fallback, containment and halt. A failed restore must not be reported as successful rollback.

The diagnostic API is a separate typed contract in Domain: closed stages/outcomes/fault codes, UUID identities, causal links, limits, immutable snapshots and health counters. Services supplies `ReleaseDiagnosticRecorder` and `DiagnosticExporter`. The rich development recorder is an internal source target and is absent from both public products and framework targets. No `@testable import` is needed by the binary consumers.

See [Migration](Migration.md) for necessary safety changes and the source branch `Docs/Conformance_Trace.md` for exact implementation/test mappings. The source tests and binary consumer tests are separate evidence classes, recorded in the coordinated release guide.

The structural topology has one root and zero edges at depth zero. Depths 0 through 6 use ordered C/P/N paths. The optional ASH-Model topology profile supplies exact cumulative message weights on edges.

## Assessing a realm

```swift
import AeostaraMacDomain

func assessExample() throws -> AeostaraContract.StateAssessment {
    let context = try AeostaraContract.OperationalContext(
        contextID: "example",
        allowedStableStates: ["000000000"],
        preferredState: nil,
        fallbackPolicyInstance: .init(policyID: "FALLBACK-STATE-999", candidates: []))
    return try NativeAshBindingProvider().assess(
        state: [1,0,0,1,1,0,0,0,1], context: context, runtime: .normal)
}
```

This returns `CORRECTABLE` with `APS-CW-09` and target `000000000`. The assessment is a pure decision. Verify the same context, policy and independently observed post-state during recovery.
