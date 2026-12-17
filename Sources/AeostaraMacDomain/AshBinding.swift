import Foundation

/// A validated operational assessment. Parsing a realm alone never authorizes recovery.
public struct AshValidityEvidence {
    public let coordinates: [Int]
    public let assessment: AeostaraContract.StateAssessment
    public let stateClass: AeostaraContract.SystemStateClass
    public let recoveryCategory: AeostaraContract.RecoveryCategory
    public let orbit: [[Int]]
    public let knownCorrection: RegisteredTransition?
    public let fallback: NativeFallbackPolicy?
}

public final class NativeAshBindingProvider: AeostaraContract.IAshBindingProvider {
    public static let sourceReference = "ASH-Pattern-System@72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123"
    public static let baseReference = "aeostara@22cf8e5d15f8738ac39abfed1b0337fd135dd12a"
    public static let codewords: [[Int]] = [
        "000000000", "000011101", "001100101", "001111000", "010101001", "010110100", "011001100", "011010001",
        "100101100", "100110001", "101001001", "101010100", "110000101", "110011000", "111100000", "111111101"
    ].map { $0.map { $0 == "1" ? 1 : 0 } }

    static func index(_ bits: [Int]) -> Int { bits.reduce(0) { 2 * $0 + $1 } }
    static func signature(_ bits: [Int]) -> String { bits.map(String.init).joined() }
    static func bits(_ signature: String) throws -> [Int] {
        let bits = signature.utf8.map { Int($0) - 48 }
        try validate(bits)
        return bits
    }
    static func rankID(_ rank: Int) -> String { String(format: "APS-CW-%02d", rank) }
    static func transitionID(_ rank: Int) -> String { String(format: "APS-TRANSITION-CW-%02d", rank) }
    public static func realmID(_ coordinates: [Int]) throws -> String {
        try validate(coordinates)
        return String(format: "APS-REALM-%03d", index(coordinates))
    }
    private static let orbits: [String] = {
        let masks = codewords.map(index)
        let representatives = (0..<512).map { x in masks.reduce(x) { min($0, x ^ $1) } }
        let ranks = Dictionary(uniqueKeysWithValues: Set(representatives).sorted().enumerated().map {
            ($0.element, String(format: "APS-ORBIT-%02d", $0.offset))
        })
        return representatives.map { ranks[$0]! }
    }()
    public static func orbitID(_ coordinates: [Int]) throws -> String {
        try validate(coordinates)
        return orbits[index(coordinates)]
    }
    let boundContext: SemanticContext?
    let boundObserved: JSONSnapshot?
    let boundDesired: JSONSnapshot?
    let axiomSubject: NativeAxiomSubject?
    let generationContext: NativeGenerationContext?
    let diagnosticLock = NSLock()
    var emittedChains: [AeostaraContract.DiagnosticChain] = []
    public init(context: SemanticContext? = nil, observed: JSONSnapshot? = nil, desired: JSONSnapshot? = nil,
                axiomSubject: NativeAxiomSubject? = nil, generationContext: NativeGenerationContext? = nil) {
        boundContext = context; boundObserved = observed; boundDesired = desired
        self.axiomSubject = axiomSubject; self.generationContext = generationContext
    }
    public static func validate(_ coordinates: [Int]) throws {
        guard coordinates.count == 9, coordinates.allSatisfy({ $0 == 0 || $0 == 1 }) else { throw ProjectionProblem.malformedEvidence }
    }
    public func transform(_ state: [Int], codeword: [Int]) throws -> [Int] {
        try Self.validate(state); try Self.validate(codeword)
        guard Self.codewords.contains(codeword) else { throw ProjectionProblem.invalidContext }
        return zip(state, codeword).map { $0 ^ $1 }
    }
    public func orbit(of state: [Int]) throws -> [[Int]] {
        try Self.validate(state)
        return try Self.codewords.map { try transform(state, codeword: $0) }.sorted { $0.lexicographicallyPrecedes($1) }
    }
    /// All 512 nine-bit signatures are structurally well formed, including odd parity and non-masks.
    public func admissibility(of state: [Int]) -> AeostaraContract.AdmissibilityResult.Status {
        (try? Self.validate(state)) == nil ? .malformedInput : .wellFormedRealm
    }

    public func assess(state: [Int], context: AeostaraContract.OperationalContext?,
                       runtime: AeostaraContract.StateAssessment.RuntimeMode?) throws -> AeostaraContract.StateAssessment {
        let status = admissibility(of: state)
        let valid = status == .wellFormedRealm
        let realm: AeostaraContract.StateAssessment.State? = valid ? try .init(
            bits: state, stateSignature: Self.signature(state), realmIndex: Self.index(state),
            realmID: Self.realmID(state), orbitID: Self.orbitID(state)) : nil
        guard let realm, let context, let runtime else {
            return try .init(inputStatus: valid ? .wellFormed : .malformed, status: status, state: realm, assessmentBlocked: true,
                stateClass: nil, category: nil, candidateTargets: [], selectedTarget: nil, codewordID: nil, delta: nil,
                operationalContextID: nil, contextDigest: nil, runtimeMode: nil)
        }
        var candidates: [String] = []
        var selected: String?
        var delta: String?
        var wordID: String?
        let classification: AeostaraContract.SystemStateClass
        switch runtime {
        case .safeHalt: classification = .safeHalt
        case .contained: classification = .contained
        case .failed: classification = .failed
        case .normal:
            if context.allowedStableStates.contains(realm.stateSignature) {
                classification = .stable
            } else {
                let reachable = Set(try orbit(of: state).map(Self.signature))
                candidates = context.allowedStableStates.filter(reachable.contains).sorted()
                if candidates.isEmpty {
                    classification = .degraded
                } else if candidates.count == 1 {
                    classification = .correctable
                    selected = candidates[0]
                } else if let preference = context.preferredState, candidates.contains(preference) {
                    classification = .correctable
                    selected = preference
                } else {
                    classification = .unstable
                }
            }
        }
        if let selected {
            let mask = zip(state, try Self.bits(selected)).map { $0 ^ $1 }
            guard let rank = Self.codewords.firstIndex(of: mask) else { throw ProjectionProblem.invalidContext }
            wordID = Self.rankID(rank)
            delta = Self.signature(mask)
        }
        return try .init(inputStatus: .wellFormed, status: status, state: realm, assessmentBlocked: false,
            stateClass: classification, category: recoverability(classification), candidateTargets: candidates,
            selectedTarget: selected, codewordID: wordID, delta: delta, operationalContextID: context.contextID,
            contextDigest: context.contractJSON.canonicalHash(), runtimeMode: runtime)
    }

    /// A stored assessment can only certify a correction under its original context and independently observed outcome.
    public func verifyCorrection(_ assessment: AeostaraContract.StateAssessment,
                                 context: AeostaraContract.OperationalContext, observed: [Int]) throws -> Bool {
        guard assessment.stateClass == .correctable, let current = assessment.state?.bits,
              assessment == (try assess(state: current, context: context, runtime: .normal)),
              let delta = assessment.delta, let target = assessment.selectedTarget,
              try transform(current, codeword: Self.bits(delta)) == observed,
              Self.signature(observed) == target else { return false }
        return try assess(state: observed, context: context, runtime: .normal).stateClass == .stable
    }

    /// Evaluate the first ranked replacement exactly once. A failed reassessment never skips to another candidate.
    public func evaluateFallback(_ assessment: AeostaraContract.StateAssessment,
                                 context: AeostaraContract.OperationalContext,
                                 reference: AeostaraContract.DiagnosticReference) throws -> AeostaraContract.FallbackDecision {
        let policy = context.fallbackPolicyInstance
        guard assessment.stateClass == .degraded else { throw ProjectionProblem.invalidContext }
        var candidate: String?
        var reassessment: AeostaraContract.SystemStateClass?
        if let state = assessment.state?.bits, assessment == (try assess(state: state, context: context, runtime: .normal)),
           let selected = policy.candidates.min(by: { a, b in
               if let left = a.configuredRank, let right = b.configuredRank, left != right { return left < right }
               if let left = a.verificationSequence, let right = b.verificationSequence, left != right { return left > right }
               return a.state < b.state
           }) {
            let result = try assess(state: Self.bits(selected.state), context: context, runtime: .normal)
            reassessment = result.stateClass
            if reassessment == .stable || reassessment == .correctable || reassessment == .unstable {
                candidate = result.state?.realmID
            }
        }
        return try .init(fallbackDecisionID: "fallback-" + assessment.contractJSON.canonicalHash(),
            registryReference: policy.policyID, selectedCandidateID: candidate,
            status: candidate == nil ? .escalateToContainment : .recoveredViaFallbackReplacement,
            diagnosticReference: reference, reassessment: reassessment)
    }

    public func diagnose(state: [Int], context: SemanticContext, observed: JSONSnapshot, desired: JSONSnapshot) throws -> AshValidityEvidence {
        let assessment = try assess(state: state, context: context.operationalContext, runtime: context.runtimeMode)
        guard let classification = assessment.stateClass, let category = assessment.category else {
            throw ProjectionProblem.invalidContext
        }
        let correction = context.transitions.first { $0.definition.codewordReference == assessment.codewordID }
        let fallback = classification == .degraded ? try eligibleFallback(state: state, context: context, observed: observed, desired: desired) : nil
        return try AshValidityEvidence(coordinates: state, assessment: assessment, stateClass: classification,
            recoveryCategory: category, orbit: orbit(of: state), knownCorrection: correction, fallback: fallback)
    }
    public func recoverability(_ stateClass: AeostaraContract.SystemStateClass) -> AeostaraContract.RecoveryCategory {
        stateClass.requiredCategory
    }
    public func intentMatches(_ target: [Int], context: SemanticContext, desired: JSONSnapshot) throws -> Bool {
        try Self.validate(target)
        for binding in context.projectionSpec.dimensions {
            let selected = binding.sourcePointers.filter { pointer in context.intentConstraints.pointers.contains { $0.utf8.elementsEqual(pointer.pointer.utf8) } }
            if selected.isEmpty { continue }
            let evidence = try selected.map { PointerObservation(pointer: $0.pointer, value: try desired.value.resolve(pointer: $0.pointer)) }
            let values = try context.mapping(binding.mappingRule).candidates(binding: binding, evidence: evidence, desired: desired)
            guard !values.isEmpty, values.allSatisfy({ $0 == 0 || $0 == 1 }), Set(values).count == 1 else { throw ProjectionProblem.ambiguousEvidence }
            let index = context.projectionSpec.dimensions.sorted { $0.dimensionID.rawValue < $1.dimensionID.rawValue }.firstIndex { $0.dimensionID == binding.dimensionID }!
            if target[index] != values[0] { return false }
        }
        return true
    }
    public func eligibleFallback(state: [Int], context: SemanticContext, observed: JSONSnapshot, desired: JSONSnapshot) throws -> NativeFallbackPolicy? {
        try Self.validate(state)
        guard context.runtimeMode == .normal else { return nil }
        let entries = context.fallbackPolicies.sorted {
            if $0.orderingRank == $1.orderingRank { return $0.candidate.lexicographicallyPrecedes($1.candidate) }
            return context.fallbackRegistry == .verificationSequence ? $0.orderingRank > $1.orderingRank : $0.orderingRank < $1.orderingRank
        }
        for entry in entries {
            guard try context.predicatesPass(entry.applicabilityPredicates, input: state, target: entry.candidate, observed: observed, desired: desired),
                  try context.predicatesPass(entry.validationPredicates, input: state, target: entry.candidate, observed: observed, desired: desired) else { continue }
            // A filesystem write requires a complete, intent-compatible stable replacement.
            let assessment = try assess(state: entry.candidate, context: context.operationalContext, runtime: .normal)
            guard assessment.stateClass == .stable, try intentMatches(entry.candidate, context: context, desired: desired) else { return nil }
            return entry
        }
        return nil
    }

    func recoveryTarget(_ evidence: AshValidityEvidence, context: SemanticContext, observed: JSONSnapshot, desired: JSONSnapshot) throws -> [Int]? {
        guard evidence.assessment == (try assess(state: evidence.coordinates, context: context.operationalContext, runtime: context.runtimeMode)) else {
            throw ProjectionProblem.invalidContext
        }
        switch evidence.recoveryCategory {
        case .noAction: return evidence.coordinates
        case .applyCorrection:
            guard let delta = evidence.assessment.delta, let selected = evidence.assessment.selectedTarget else { throw ProjectionProblem.invalidContext }
            let target = try transform(evidence.coordinates, codeword: Self.bits(delta))
            guard Self.signature(target) == selected,
                  try verifyCorrection(evidence.assessment, context: context.operationalContext, observed: target),
                  try intentMatches(target, context: context, desired: desired) else { throw ProjectionProblem.intentIncompatible }
            if let correction = evidence.knownCorrection {
                guard try context.predicatesPass(correction.definition.preconditions, input: evidence.coordinates, target: target,
                                                  observed: observed, desired: desired) else { throw ProjectionProblem.invalidContext }
            }
            return target
        case .fallbackRequired: return evidence.fallback?.candidate
        case .targetResolutionRequired, .containmentActive, .externalEscalationRequired, .terminalNoRecovery: return nil
        }
    }
}
