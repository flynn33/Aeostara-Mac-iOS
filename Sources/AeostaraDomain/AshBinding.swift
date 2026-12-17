import Foundation

public struct AshValidityEvidence {
    public let inputState: [Int]
    public let assessment: AeostaraContract.StateAssessment
    public let stateClass: AeostaraContract.SystemStateClass
    public let orbit: [[Int]]
    public let recognizedInOrbit: [[Int]]
    public let knownCorrection: SpecificCorrectionProof?
    public let fallbackAvailable: Bool
}
public struct SpecificCorrectionProof {
    public let transitionID: String
    public let inputState: [Int]
    public let codeword: [Int]
    public let targetState: [Int]
}

public final class NativeAshBindingProvider {
    public static let codewordSetID = "ash-model-1.1.0-aps-2.0.0-dev.1"
    public static let codewordSource = "specs/ash_baseline/canonical_codeword_set_binding.md"
    static let generators = [480, 408, 340, 305]
    private static let masks: [Int] = {
        var words = [0]
        for row in generators { words += words.map { $0 ^ row } }
        return words.sorted()
    }()
    static func coordinates(_ index: Int) -> [Int] { (0..<9).map { (index >> (8 - $0)) & 1 } }
    static func index(_ bits: [Int]) -> Int { bits.reduce(0) { ($0 << 1) | $1 } }
    public static let canonicalCodewords = masks.map(coordinates)
    private static let orbitIDs: [String] = {
        let representatives = (0..<512).map { x in masks.reduce(x) { min($0, x ^ $1) } }
        let ordered = Set(representatives).sorted()
        return representatives.map { String(format: "APS-ORBIT-%02d", ordered.firstIndex(of: $0)!) }
    }()
    static func orbitID(_ bits: [Int]) -> String { orbitIDs[index(bits)] }
    static func realmID(_ bits: [Int]) -> String { String(format: "APS-REALM-%03d", index(bits)) }
    static func transitionID(_ rank: Int) -> String { String(format: "APS-TRANSITION-CW-%02d", rank) }
    static func codewordID(_ rank: Int) -> String { String(format: "APS-CW-%02d", rank) }
    static func stateHash(_ bits: [Int]) throws -> String {
        try CanonicalJSON.hash(.array(bits.map { .number(.integer(String($0))) }))
    }
    /// A structural state may be any of the 512 realms, independent of application health.
    public static func state(_ bits: [Int], sourceReference: String) throws -> AeostaraContract.AshState {
        guard bits.count == 9, bits.allSatisfy({ $0 == 0 || $0 == 1 }) else { throw SemanticInputFault.malformedEvidence }
        return try .init(stateID: realmID(bits), coordinates: bits, sourceReference: sourceReference, canonicalHash: stateHash(bits))
    }
    public static let authorityReference = "ASH-Pattern-System@72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123/specs/core/codeword-set.pseudo.md"
    public static func source(for rule: String) throws -> String {
        let path: String
        switch rule {
        case "ASH-STATE-STRUCTURE-001": path = "core/ash-state-space.pseudo.md"
        case "ASH-STATE-VALIDITY-001": path = "core/state-validity-diagnostics.pseudo.md"
        case "ASH-CODEWORD-STRUCTURE-001": path = "core/codeword-set.pseudo.md"
        case "ASH-ADMISSIBILITY-CLASSIFICATION-001": path = "core/state-admissibility.pseudo.md"
        case "ASH-CLASSIFICATION-MAPPING-001": path = "core/system-state-classification.pseudo.md"
        case "ASH-RECOVERY-ACTION-001": path = "core/recoverability-semantics.pseudo.md"
        case "ASH-FALLBACK-SELECTION-001": path = "algorithms/recovery-fallback-semantics.pseudo.md"
        case "ASH-CONTAINMENT-TRIGGER-001", "ASH-HALT-TRIGGER-001": path = "algorithms/containment-safe-failure-semantics.pseudo.md"
        default: throw SemanticInputFault.malformedEvidence
        }
        return "ASH-Pattern-System@72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123/specs/" + path
    }
    public let context: SemanticContext
    public let operations: AshOperationContext?
    let suppliedDiagnostics: NativeDiagnosticRegistry?
    let provenanceLock = NSLock()
    var issuedDiagnosticChains: [AeostaraContract.DiagnosticChain] = []
    public init(context: SemanticContext, operations: AshOperationContext? = nil, diagnosticRegistry: NativeDiagnosticRegistry? = nil) {
        self.context = context;self.operations = operations;self.suppliedDiagnostics = diagnosticRegistry
    }
    public func diagnosticRegistry() throws -> NativeDiagnosticRegistry {
        provenanceLock.lock();let issued = issuedDiagnosticChains;provenanceLock.unlock()
        return try NativeDiagnosticRegistry(chains:context.inputDiagnosticChains + (suppliedDiagnostics?.chains ?? []) + issued)
    }
    func retain(_ ledger: SemanticLedger) throws {
        let immutable = try ledger.diagnosticChain()
        provenanceLock.lock();defer { provenanceLock.unlock() }
        _ = try NativeDiagnosticRegistry(chains:context.inputDiagnosticChains + (suppliedDiagnostics?.chains ?? []) + issuedDiagnosticChains + [immutable])
        if !issuedDiagnosticChains.contains(where:{$0 == immutable}) { issuedDiagnosticChains.append(immutable) }
    }
    public static func xor(_ state: [Int], _ codeword: [Int]) throws -> [Int] {
        guard state.count == 9, state.allSatisfy({ $0 == 0 || $0 == 1 }), canonicalCodewords.contains(codeword)
        else { throw SemanticInputFault.malformedEvidence }
        return zip(state, codeword).map { $0 ^ $1 }
    }
    public func orbit(of coordinates: [Int]) throws -> [[Int]] { try Self.canonicalCodewords.map { try Self.xor(coordinates, $0) }.sorted { $0.lexicographicallyPrecedes($1) } }
    public func diagnose(_ coordinates: [Int], eligibleTargets: [[Int]],
                         runtime: AeostaraContract.RuntimeMode = .NORMAL) throws -> AshValidityEvidence {
        let orbit = try self.orbit(of: coordinates)
        let assessment = try Self.assess(candidate: .string(Self.signature(coordinates)),
                                         context: context.operationalContext, runtime: runtime)
        guard let stateClass = assessment.stateClass else { throw SemanticInputFault.missingEvidence }
        var proof: SpecificCorrectionProof?
        if let selected = assessment.selectedTarget, let target = Self.bits(selected),
           let delta = assessment.delta, let codeword = Self.bits(delta),
           let rank = Self.canonicalCodewords.firstIndex(of: codeword) {
            let id = Self.transitionID(rank)
            // A unique mathematical target never bypasses any additional application predicate.
            if let definition = context.transitions.definitions.first(where: { $0.transitionID == id }) {
                for condition in definition.preconditions {
                    guard try context.predicates.evaluate(condition, observed: coordinates, target: target)
                    else { throw SemanticInputFault.missingEvidence }
                }
            }
            proof = SpecificCorrectionProof(transitionID: id, inputState: coordinates, codeword: codeword, targetState: target)
        }
        let known = context.knownValidStates.recognizedStates.map(\.coordinates)
        let fallback = stateClass == .DEGRADED ? try eligibleFallbacks(for: coordinates, eligibleTargets: eligibleTargets) : []
        return AshValidityEvidence(inputState: coordinates, assessment: assessment, stateClass: stateClass, orbit: orbit,
                                   recognizedInOrbit: known.filter(orbit.contains), knownCorrection: proof,
                                   fallbackAvailable: !fallback.isEmpty)
    }

    func diagnosticEvidence(_ value: AshValidityEvidence, state: AeostaraContract.AshState) -> JSONValue {
        .object([JSONMember("state", state.jsonValue), JSONMember("assessment", value.assessment.jsonValue),
                 JSONMember("context_digest", .string(context.operationalContext.digest)),
                 JSONMember("codeword_set", .string(Self.codewordSetID)), JSONMember("fallback_available", .bool(value.fallbackAvailable))])
    }

    public func classify(_ diagnostic: AshValidityEvidence) -> AeostaraContract.SystemStateClass { diagnostic.stateClass }

    public func recoveryCategory(for stateClass: AeostaraContract.SystemStateClass) -> AeostaraContract.RecoveryCategory {
        Self.category(for: stateClass)
    }
    static func category(for stateClass: AeostaraContract.SystemStateClass) -> AeostaraContract.RecoveryCategory {
        switch stateClass {
        case .STABLE: return .NO_ACTION
        case .UNSTABLE: return .TARGET_RESOLUTION_REQUIRED
        case .CORRECTABLE: return .APPLY_CORRECTION
        case .DEGRADED: return .FALLBACK_REQUIRED
        case .CONTAINED: return .CONTAINMENT_ACTIVE
        case .FAILED: return .EXTERNAL_ESCALATION_REQUIRED
        case .SAFE_HALT: return .TERMINAL_NO_RECOVERY
        }
    }
    public func eligibleFallbacks(for coordinates: [Int], eligibleTargets: [[Int]]) throws -> [(FallbackPolicy, AeostaraContract.AshState)] {
        var results: [(FallbackPolicy, AeostaraContract.AshState)] = []
        // APS revalidates the first ordered candidate. Failure escalates without selecting a lower priority row.
        for policy in context.fallbackPolicies.entries.prefix(1) {
            guard let target = context.knownValidStates.recognizedStates.first(where: { $0.stateID.utf8.elementsEqual(policy.candidateStateReference.utf8) }), eligibleTargets.contains(target.coordinates) else { continue }
            var matches = true
            for predicate in policy.applicabilityConditions where matches { matches = try context.predicates.evaluate(predicate, observed: coordinates, target: target.coordinates) }
            guard matches else { continue }
            for predicate in policy.validationRequirements where matches { matches = try context.predicates.evaluate(predicate, observed: coordinates, target: target.coordinates) }
            if matches { results.append((policy, target)) }
        }
        return results
    }
    public func canonicalCodewordSet() throws -> AeostaraContract.CanonicalCodewordSet {
        let array = JSONValue.array(Self.canonicalCodewords.map { .array($0.map { .number(.integer(String($0))) }) })
        return try AeostaraContract.CanonicalCodewordSet(codewordSetID: Self.codewordSetID, codewords: Self.canonicalCodewords, sourceReference: Self.codewordSource, canonicalHash: CanonicalJSON.hash(array))
    }
    public func resolveRealmIdentity(state: AeostaraContract.AshState, diagnostic: AeostaraContract.DiagnosticReference) throws -> AeostaraContract.RealmIdentity {
        _ = try diagnosticRegistry().resolve(diagnostic)
        return try AeostaraContract.RealmIdentity(realmID: state.stateID, stateReference: Self.signature(state.coordinates),
                                                  encoding: "F2^9-binary-vector", diagnosticReference: diagnostic)
    }
}
