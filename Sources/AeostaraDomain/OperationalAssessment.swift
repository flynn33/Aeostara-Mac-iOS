// Copyright 2026 James Daley, DBA: Raven Forge Software. See LICENSE for license terms.
import Foundation

private typealias ASH = NativeAshBindingProvider

private func checkFields(_ value: JSONValue, _ keys: Set<String>) throws {
    guard let members = value.objectMembers, members.count == keys.count,
          Set(members.map(\.name)) == keys else { throw SemanticInputFault.malformedEvidence }
}

private func signatures(_ value: JSONValue?) throws -> [String] {
    guard let values = value?.arrayValues else { throw SemanticInputFault.malformedEvidence }
    let strings = try values.map { item -> String in
        guard let text = item.stringValue, ASH.bits(text) != nil else { throw SemanticInputFault.malformedEvidence }
        return text
    }
    guard Set(strings).count == strings.count else { throw SemanticInputFault.malformedEvidence }
    return strings
}

private func nonempty(_ value: JSONValue?) throws -> String {
    guard let text = value?.stringValue, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw SemanticInputFault.malformedEvidence
    }
    return text
}

public extension AeostaraContract {
    enum RuntimeMode: String, Codable { case NORMAL, CONTAINED, FAILED, SAFE_HALT }

    /// The complete application decision context. The digest includes the order of supplied evidence.
    struct OperationalContext: CanonicalContract {
        public static let contractName = "OperationalContext"
        public let jsonValue: JSONValue
        public let contextID: String
        public let allowedStableStates: [String]
        public let preferredState: String?
        public let fallbackPolicyID: String
        public let digest: String
        fileprivate let orderedReplacements: [String]

        public init(contextID: String, allowedStableStates: [String], preferredState: String? = nil,
                    fallbackPolicyID: String = "FALLBACK-STATE-999", candidates: [JSONValue] = []) throws {
            try self.init(jsonValue: .object([
                JSONMember("context_id", .string(contextID)), JSONMember("context_version", .string("1")),
                JSONMember("registry_versions", .object([JSONMember("aps", .string("2.0"))])),
                JSONMember("propagation_risk_policy", .string("block")), JSONMember("containment_policy", .string("restrict")),
                JSONMember("halt_policy", .string("terminal")),
                JSONMember("allowed_stable_states", .array(allowedStableStates.map(JSONValue.string))),
                JSONMember("preferred_state", preferredState.map(JSONValue.string) ?? .null),
                JSONMember("fallback_policy_instance", .object([JSONMember("policy_id", .string(fallbackPolicyID)),
                                                                 JSONMember("candidates", .array(candidates))]))
            ]))
        }

        public init(jsonValue value: JSONValue) throws {
            try checkFields(value, ["context_id", "context_version", "registry_versions", "propagation_risk_policy",
                                    "containment_policy", "halt_policy", "allowed_stable_states", "preferred_state",
                                    "fallback_policy_instance"])
            let allowed = try signatures(value.member("allowed_stable_states"))
            let preferred = value.member("preferred_state")?.stringValue
            guard !allowed.isEmpty,
                  value.member("preferred_state") == .null || preferred.map(allowed.contains) == true,
                  value.member("context_version") == .string("1"),
                  value.member("registry_versions") == .object([JSONMember("aps", .string("2.0"))]),
                  value.member("propagation_risk_policy") == .string("block"),
                  value.member("containment_policy") == .string("restrict"),
                  value.member("halt_policy") == .string("terminal"),
                  let instance = value.member("fallback_policy_instance"),
                  let policy = instance.member("policy_id")?.stringValue,
                  let candidates = instance.member("candidates")?.arrayValues else { throw SemanticInputFault.malformedEvidence }
            try checkFields(instance, ["policy_id", "candidates"])
            let field: String
            switch policy {
            case "FALLBACK-STATE-001": field = "configured_rank"
            case "FALLBACK-STATE-002": field = "verification_sequence"
            case "FALLBACK-STATE-999" where candidates.isEmpty: field = ""
            default: throw SemanticInputFault.malformedEvidence
            }
            var ranked: [String: Int] = [:]
            for candidate in candidates {
                try checkFields(candidate, ["state", "evidence", field])
                _ = try nonempty(candidate.member("evidence"))
                guard let target = candidate.member("state")?.stringValue, ASH.bits(target) != nil,
                      ranked[target] == nil, let rank = candidate.member(field)?.integerValue, rank >= 0 else {
                    throw SemanticInputFault.malformedEvidence
                }
                ranked[target] = rank
            }
            orderedReplacements = ranked.sorted { a, b in
                if a.value == b.value { return a.key < b.key }
                return policy == "FALLBACK-STATE-002" ? a.value > b.value : a.value < b.value
            }.map(\.key)
            contextID = try nonempty(value.member("context_id"))
            allowedStableStates = allowed
            preferredState = preferred
            fallbackPolicyID = policy
            jsonValue = value
            digest = try CanonicalJSON.hash(value)
        }
    }

    /// Transport is immutable. A received assessment must be replayed against the current context before use.
    struct StateAssessment: CanonicalContract {
        public static let contractName = "StateAssessment"
        public let jsonValue: JSONValue
        public let signature: String?
        public let stateClass: SystemStateClass?
        public let category: RecoveryCategory?
        public let candidateTargets: [String]
        public let selectedTarget: String?
        public let delta: String?
        public var blocked: Bool { stateClass == nil }
        public var codewordID: String? { jsonValue.member("codeword_id")?.stringValue }

        public init(jsonValue value: JSONValue) throws {
            try checkFields(value, ["input_status","status","state","assessment_blocked","state_class","category",
                                    "operational_context_id","context_digest","runtime_mode","candidate_targets",
                                    "selected_target","codeword_id","delta"])
            guard let state = value.member("state"), let blocked = value.member("assessment_blocked")?.boolValue else {
                throw SemanticInputFault.malformedEvidence
            }
            let current = state.member("state_signature")?.stringValue
            guard state == ASH.stateRecord(current),
                  value.member("input_status") == .string(current == nil ? "MALFORMED" : "WELL_FORMED"),
                  value.member("status") == .string(current == nil ? "MALFORMED_INPUT" : "WELL_FORMED_REALM") else {
                throw SemanticInputFault.malformedEvidence
            }
            let targets = try signatures(value.member("candidate_targets"))
            let cls = value.member("state_class")?.stringValue.flatMap(SystemStateClass.init(rawValue:))
            let target = value.member("selected_target")?.stringValue
            let mask = value.member("delta")?.stringValue
            if blocked {
                guard ["state_class","category","operational_context_id","context_digest","runtime_mode"].allSatisfy({
                    value.member($0) == .null
                }) else { throw SemanticInputFault.malformedEvidence }
            } else {
                _ = try nonempty(value.member("operational_context_id"))
                guard let current, let cls, let mode = value.member("runtime_mode")?.stringValue.flatMap(RuntimeMode.init(rawValue:)),
                      mode == .NORMAL ? ![.FAILED, .CONTAINED, .SAFE_HALT].contains(cls) : mode.rawValue == cls.rawValue,
                      value.member("category") == ASH.category(for: cls).jsonValue,
                      let hash = value.member("context_digest")?.stringValue, hash.utf8.count == 64,
                      hash.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
                      targets == targets.sorted(), targets.allSatisfy({ $0 != current && ASH.rank(from: current, to: $0) != nil })
                else { throw SemanticInputFault.malformedEvidence }
            }
            if cls == .CORRECTABLE {
                guard let current, let target, targets.contains(target), let rank = ASH.rank(from: current, to: target),
                      mask == ASH.signature(ASH.canonicalCodewords[rank]),
                      value.member("codeword_id") == .string(ASH.codewordID(rank)) else { throw SemanticInputFault.malformedEvidence }
            } else {
                guard (cls == .UNSTABLE ? targets.count > 1 : targets.isEmpty),
                      ["selected_target","codeword_id","delta"].allSatisfy({ value.member($0) == .null }) else {
                    throw SemanticInputFault.malformedEvidence
                }
            }
            jsonValue = value
            signature = current
            stateClass = cls
            category = cls.map(ASH.category(for:))
            candidateTargets = targets
            selectedTarget = target
            delta = mask
        }
    }
}

extension NativeAshBindingProvider {
    static func signature(_ bits: [Int]) -> String { bits.map(String.init).joined() }

    static func bits(_ signature: String) -> [Int]? {
        guard signature.utf8.count == 9, signature.utf8.allSatisfy({ $0 == 48 || $0 == 49 }) else { return nil }
        return signature.utf8.map { Int($0 - 48) }
    }

    private static func signature(of candidate: JSONValue) -> String? {
        if let text = candidate.stringValue, bits(text) != nil { return text }
        guard let array = candidate.arrayValues, array.count == 9,
              array.allSatisfy({ $0 == .number(.integer("0")) || $0 == .number(.integer("1")) }) else { return nil }
        return signature(array.compactMap(\.integerValue))
    }

    static func stateRecord(_ signature: String?) -> JSONValue {
        guard let signature, let bits = bits(signature) else { return .null }
        return .object([
            JSONMember("bits", .array(bits.map { .number(.integer(String($0))) })),
            JSONMember("state_signature", .string(signature)), JSONMember("realm_index", .number(.integer(String(index(bits))))),
            JSONMember("realm_id", .string(realmID(bits))), JSONMember("orbit_id", .string(orbitID(bits)))
        ])
    }

    static func rank(from: String, to: String) -> Int? {
        guard let a = bits(from), let b = bits(to) else { return nil }
        // Both operands are realms. Only their difference needs to be a legal action.
        return canonicalCodewords.firstIndex(of: coordinates(index(a) ^ index(b)))
    }

    public static func assess(candidate: JSONValue, context: AeostaraContract.OperationalContext?,
                              runtime: AeostaraContract.RuntimeMode?) throws -> AeostaraContract.StateAssessment {
        let current = signature(of: candidate)
        var cls: AeostaraContract.SystemStateClass?
        var targets = [String]()
        var selected: String?
        var rank: Int?
        if let current, let context, let runtime {
            switch runtime {
            case .CONTAINED: cls = .CONTAINED
            case .FAILED: cls = .FAILED
            case .SAFE_HALT: cls = .SAFE_HALT
            case .NORMAL:
                if context.allowedStableStates.contains(current) {
                    cls = .STABLE
                } else {
                    targets = context.allowedStableStates.filter { Self.rank(from: current, to: $0) != nil }.sorted()
                    selected = targets.count == 1 ? targets[0] : context.preferredState.flatMap { targets.contains($0) ? $0 : nil }
                    rank = selected.flatMap { Self.rank(from: current, to: $0) }
                    cls = targets.isEmpty ? .DEGRADED : (selected == nil ? .UNSTABLE : .CORRECTABLE)
                }
            }
        }
        let blocked = cls == nil
        let fields: [JSONMember] = [
            JSONMember("state", stateRecord(current)),
            JSONMember("input_status", .string(current == nil ? "MALFORMED" : "WELL_FORMED")),
            JSONMember("status", .string(current == nil ? "MALFORMED_INPUT" : "WELL_FORMED_REALM")),
            JSONMember("assessment_blocked", .bool(blocked)),
            JSONMember("state_class", cls?.jsonValue ?? .null),
            JSONMember("category", cls.map { category(for: $0).jsonValue } ?? .null),
            JSONMember("operational_context_id", blocked ? .null : context.map { .string($0.contextID) } ?? .null),
            JSONMember("context_digest", blocked ? .null : context.map { .string($0.digest) } ?? .null),
            JSONMember("runtime_mode", blocked ? .null : runtime.map { .string($0.rawValue) } ?? .null),
            JSONMember("candidate_targets", .array(targets.map(JSONValue.string))),
            JSONMember("selected_target", selected.map(JSONValue.string) ?? .null),
            JSONMember("codeword_id", rank.map { .string(codewordID($0)) } ?? .null),
            JSONMember("delta", rank.map { .string(signature(canonicalCodewords[$0])) } ?? .null)
        ]
        return try .init(jsonValue: .object(fields))
    }

    /// Verify a fresh observation. This pure check never performs a write.
    public static func verifyCorrection(_ result: AeostaraContract.StateAssessment,
                                        context: AeostaraContract.OperationalContext, observed: JSONValue) throws -> Bool {
        guard result.stateClass == .CORRECTABLE, let current = result.signature,
              try result == assess(candidate: .string(current), context: context, runtime: .NORMAL),
              signature(of: observed) == result.selectedTarget else { return false }
        return try assess(candidate: observed, context: context, runtime: .NORMAL).stateClass == .STABLE
    }

    public static func fallback(_ result: AeostaraContract.StateAssessment, context: AeostaraContract.OperationalContext,
                                diagnostic: AeostaraContract.DiagnosticReference) throws -> AeostaraContract.FallbackDecision {
        guard result.stateClass == .DEGRADED, let current = result.signature else { throw SemanticInputFault.malformedEvidence }
        var replacement: String?
        var reassessment: AeostaraContract.SystemStateClass?
        if try result == assess(candidate: .string(current), context: context, runtime: .NORMAL),
           let first = context.orderedReplacements.first, let bits = bits(first) {
            reassessment = try assess(candidate: .string(first), context: context, runtime: .NORMAL).stateClass
            if reassessment == .STABLE || reassessment == .UNSTABLE || reassessment == .CORRECTABLE {
                replacement = realmID(bits)
            }
        }
        return try .init(fallbackDecisionID: "fallback-" + CanonicalJSON.hash(result.jsonValue) + "-" + context.digest,
                         registryReference: context.fallbackPolicyID, selectedCandidateID: replacement,
                         status: replacement == nil ? .ESCALATE_TO_CONTAINMENT : .RECOVERED_VIA_FALLBACK_REPLACEMENT,
                         diagnosticReference: diagnostic, reassessment: reassessment)
    }
}
