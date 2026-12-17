import Foundation
import XCTest
import AeostaraMacDomain

/// Examples from Aeostara 22cf8e5. Contract checks do not replace recovery or policy qualification.
final class NativeContractCodecTests: XCTestCase {
    private func fixture(_ name: String) throws -> Data {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name + ".example", withExtension: "json", subdirectory: "Fixtures/ContractExamples"))
        return try Data(contentsOf: url)
    }

    private func check<T: ContractValue & Equatable>(_ type: T.Type, _ name: String) throws {
        let data = try fixture(name), raw = try JSONValue.parse(data)
        let value = try ContractCoding.canonicalDecode(type, from: data)
        let output = try ContractCoding.canonicalEncode(value)
        XCTAssertEqual(try JSONValue.parse(output), raw, name)
        XCTAssertEqual(try ContractCoding.canonicalDecode(type, from: output), value, name)
        if case .object(let fields) = raw {
            let extra = try JSONValue.object(fields + [JSONMember("unknownContractField", .bool(true))]).canonicalData()
            XCTAssertThrowsError(try ContractCoding.canonicalDecode(type, from: extra), name)
        }
        if let root = ProcessInfo.processInfo.environment["AEOSTARA_DTO_EVIDENCE_ROOT"] {
            try output.write(to: URL(fileURLWithPath: root).appendingPathComponent(name + ".json"), options: .withoutOverwriting)
        }
    }
    func testAll61DTOExamplesRoundTripStrictly() throws {
        try check(AeostaraContract.AdmissibilityResult.self, "AdmissibilityResult")
        try check(AeostaraContract.ArtifactEmissionPlan.self, "ArtifactEmissionPlan")
        try check(AeostaraContract.AshSemanticState.self, "AshSemanticState")
        try check(AeostaraContract.AshState.self, "AshState")
        try check(AeostaraContract.AuditChain.self, "AuditChain")
        try check(AeostaraContract.AuditEvent.self, "AuditEvent")
        try check(AeostaraContract.AxiomDiagnostic.self, "AxiomDiagnostic")
        try check(AeostaraContract.BackupRecord.self, "BackupRecord")
        try check(AeostaraContract.BackupResult.self, "BackupResult")
        try check(AeostaraContract.CanonicalCodewordSet.self, "CanonicalCodewordSet")
        try check(AeostaraContract.CodewordTransformation.self, "CodewordTransformation")
        try check(AeostaraContract.ContainmentDecision.self, "ContainmentDecision")
        try check(AeostaraContract.DesiredState.self, "DesiredState")
        try check(AeostaraContract.DesiredSystemIntent.self, "DesiredSystemIntent")
        try check(AeostaraContract.DiagnosticChain.self, "DiagnosticChain")
        try check(AeostaraContract.DiagnosticEnvelope.self, "DiagnosticEnvelope")
        try check(AeostaraContract.DiagnosticReference.self, "DiagnosticReference")
        try check(AeostaraContract.DriftEvent.self, "DriftEvent")
        try check(AeostaraContract.DryRunResult.self, "DryRunResult")
        try check(AeostaraContract.EncodedState.self, "EncodedState")
        try check(AeostaraContract.EscalationDecision.self, "EscalationDecision")
        try check(AeostaraContract.ExecutionContext.self, "ExecutionContext")
        try check(AeostaraContract.ExecutionStepResult.self, "ExecutionStepResult")
        try check(AeostaraContract.FallbackDecision.self, "FallbackDecision")
        try check(AeostaraContract.GenerationPlan.self, "GenerationPlan")
        try check(AeostaraContract.HealResult.self, "HealResult")
        try check(AeostaraContract.Invariant.self, "Invariant")
        try check(AeostaraContract.JsonCanonicalizationRule.self, "JsonCanonicalizationRule")
        try check(AeostaraContract.JsonDocumentReference.self, "JsonDocumentReference")
        try check(AeostaraContract.JsonMutationOperation.self, "JsonMutationOperation")
        try check(AeostaraContract.JsonPointer.self, "JsonPointer")
        try check(AeostaraContract.MappingAmbiguity.self, "MappingAmbiguity")
        try check(AeostaraContract.MappingResult.self, "MappingResult")
        try check(AeostaraContract.ModuleManifest.self, "ModuleManifest")
        try check(AeostaraContract.ObservedState.self, "ObservedState")
        try check(AeostaraContract.ObservedSystemState.self, "ObservedSystemState")
        try check(AeostaraContract.OperationalContext.self, "OperationalContext")
        try check(AeostaraContract.PolicyBundle.self, "PolicyBundle")
        try check(AeostaraContract.PolicyDecision.self, "PolicyDecision")
        try check(AeostaraContract.RealmIdentity.self, "RealmIdentity")
        try check(AeostaraContract.RecoveryCategory.self, "RecoveryCategory")
        try check(AeostaraContract.RecoveryOutcome.self, "RecoveryOutcome")
        try check(AeostaraContract.RecoveryPlan.self, "RecoveryPlan")
        try check(AeostaraContract.RecoveryStep.self, "RecoveryStep")
        try check(AeostaraContract.RepairAction.self, "RepairAction")
        try check(AeostaraContract.RepairPlan.self, "RepairPlan")
        try check(AeostaraContract.RollbackPlan.self, "RollbackPlan")
        try check(AeostaraContract.RollbackResult.self, "RollbackResult")
        try check(AeostaraContract.RuleReference.self, "RuleReference")
        try check(AeostaraContract.SafeHaltDecision.self, "SafeHaltDecision")
        try check(AeostaraContract.SemanticDimensionBinding.self, "SemanticDimensionBinding")
        try check(AeostaraContract.SemanticProjectionSpec.self, "SemanticProjectionSpec")
        try check(AeostaraContract.StateAssessment.self, "StateAssessment")
        try check(AeostaraContract.StateValidityDiagnostic.self, "StateValidityDiagnostic")
        try check(AeostaraContract.SurfaceDifference.self, "SurfaceDifference")
        try check(AeostaraContract.SystemStateClass.self, "SystemStateClass")
        try check(AeostaraContract.TopologyPlan.self, "TopologyPlan")
        try check(AeostaraContract.TransitionDefinition.self, "TransitionDefinition")
        try check(AeostaraContract.TransitionResult.self, "TransitionResult")
        try check(AeostaraContract.VerificationPlan.self, "VerificationPlan")
        try check(AeostaraContract.VerificationResult.self, "VerificationResult")
    }

    func testAPSRequiresIntegerTokensBeforeCheckingDigestsAndCorrectionProofs() throws {
        func verify<T: ContractValue>(_ type: T.Type, _ name: String, _ pointer: String, _ token: String) throws {
            let raw = try JSONValue.parse(fixture(name))
            let changed = try raw.applying(.init(op: .replace, pointer: pointer, value: .real(token)))
            XCTAssertThrowsError(try T(contractJSON: changed), pointer)
            XCTAssertThrowsError(try ContractCoding.canonicalDecode(type, from: changed.canonicalData()), pointer)
        }
        try verify(AeostaraContract.StateAssessment.self, "StateAssessment", "/state/bits/0", "1.0")
        try verify(AeostaraContract.StateAssessment.self, "StateAssessment", "/state/realm_index", "305.0")
        try verify(AeostaraContract.CanonicalCodewordSet.self, "CanonicalCodewordSet", "/codewords/9/0", "1.0")
        try verify(AeostaraContract.CodewordTransformation.self, "CodewordTransformation", "/codeword/0", "1.0")
        try verify(AeostaraContract.AshState.self, "AshState", "/coordinates/0", "-0.0")
        try verify(AeostaraContract.MappingAmbiguity.self, "MappingAmbiguity", "/candidateValues/0", "0.0")
        try verify(AeostaraContract.TopologyPlan.self, "TopologyPlan", "/lineage/depth", "1.0")

        // Exercise raw tokens without canonicalizing the spelling before admission.
        let raw = try JSONValue.parse(fixture("StateAssessment")).canonicalText()
        let prefix = #""bits":[1,0,"#
        XCTAssertTrue(raw.contains(prefix))
        for token in ["1.0", "10e-1", "1E+0", "true", #""1""#] {
            let altered = raw.replacingOccurrences(of: prefix, with: "\"bits\":[\(token),0,")
            XCTAssertThrowsError(try ContractCoding.canonicalDecode(AeostaraContract.StateAssessment.self, from: Data(altered.utf8)), token)
        }
        let zero = raw.replacingOccurrences(of: prefix, with: #""bits":[1,-0,"#)
        let admitted = try ContractCoding.canonicalDecode(AeostaraContract.StateAssessment.self, from: Data(zero.utf8))
        XCTAssertEqual(try admitted.contractJSON.canonicalText(), raw)

        for key in ["configured_rank", "verification_sequence"] {
            func candidate(_ token: String) throws -> AeostaraContract.OperationalContext.Candidate {
                let source = #"{"state":"000000000","evidence":"test","\#(key)":\#(token)}"#
                return try ContractCoding.canonicalDecode(AeostaraContract.OperationalContext.Candidate.self, from: Data(source.utf8))
            }
            XCTAssertEqual(try candidate("-0"), try candidate("0"))
            for token in ["1.0", "-0.0", "0e0", "10e-1", "false", "-1"] {
                XCTAssertThrowsError(try candidate(token), key + " " + token)
            }
        }
    }

    func testCanonicalMasksAgreeWithRuntimeAndRejectOldCoordinateOrder() throws {
        let code = try ContractCoding.canonicalDecode(AeostaraContract.CanonicalCodewordSet.self, from: fixture("CanonicalCodewordSet"))
        XCTAssertEqual(code.codewords, NativeAshBindingProvider.codewords)
        let words = code.codewords
        XCTAssertEqual(words.count, 16)
        XCTAssertEqual(Set(words).count, 16)
        XCTAssertEqual(words[9], [1,0,0,1,1,0,0,0,1])
        XCTAssertEqual(words.map { $0.reduce(0, +) }.sorted(), [0] + [Int](repeating: 4, count: 14) + [8])
        for a in words {
            XCTAssertEqual(a.count, 9)
            XCTAssertEqual(a[7], 0)
            for b in words {
                let difference = zip(a, b).map { $0 ^ $1 }
                XCTAssertTrue(words.contains(difference))
                if a != b { XCTAssertTrue(difference.reduce(0, +) >= 4) }
            }
        }
        var old = words
        for i in old.indices { old[i].swapAt(7, 8) }
        XCTAssertThrowsError(try AeostaraContract.CanonicalCodewordSet(
            codewordSetID: code.codewordSetID, codewords: old, sourceReference: code.sourceReference, canonicalHash: code.canonicalHash))
        let transformation = try ContractCoding.canonicalDecode(AeostaraContract.CodewordTransformation.self, from: fixture("CodewordTransformation"))
        XCTAssertThrowsError(try AeostaraContract.CodewordTransformation(
            transformationID: transformation.transformationID, inputState: transformation.inputState,
            codeword: old[9], outputState: transformation.outputState, diagnosticReference: transformation.diagnosticReference))
        XCTAssertThrowsError(try AeostaraContract.CodewordTransformation(
            transformationID: transformation.transformationID, inputState: transformation.inputState,
            codeword: words[0], outputState: transformation.outputState, diagnosticReference: transformation.diagnosticReference))
    }

    func testAssessmentReplaysAgainstContextAndRejectsContradictoryEvidence() throws {
        let context = try ContractCoding.canonicalDecode(AeostaraContract.OperationalContext.self, from: fixture("OperationalContext"))
        let record = try ContractCoding.canonicalDecode(AeostaraContract.StateAssessment.self, from: fixture("StateAssessment"))
        let binding = NativeAshBindingProvider()
        XCTAssertEqual(try binding.assess(state: [1,0,0,1,1,0,0,0,1], context: context, runtime: .normal), record)
        XCTAssertEqual(record.contextDigest, try context.contractJSON.canonicalHash())
        for (pointer, value) in [("/state/realm_id", "APS-REALM-306"), ("/state/orbit_id", "APS-ORBIT-01"),
                                 ("/category", "NO_ACTION"), ("/delta", "100110010"), ("/codeword_id", "APS-CW-10"),
                                 ("/selected_target", "000000001"), ("/runtime_mode", "SAFE_HALT")] {
            let invalid = try record.contractJSON.applying(.init(op: .replace, pointer: pointer, value: .string(value)))
            XCTAssertThrowsError(try AeostaraContract.StateAssessment(contractJSON: invalid), pointer)
        }
        let blocked = try binding.assess(state: [1,0], context: context, runtime: .normal)
        XCTAssertTrue(blocked.assessmentBlocked)
        XCTAssertEqual(try AeostaraContract.StateAssessment(contractJSON: blocked.contractJSON), blocked)
        XCTAssertThrowsError(try AeostaraContract.OperationalContext(
            contextID: context.contextID, allowedStableStates: ["000000000"], preferredState: "100110001",
            fallbackPolicyInstance: context.fallbackPolicyInstance))
        let row = try AeostaraContract.OperationalContext.Candidate(state: "000000000", evidence: "test", configuredRank: 1)
        XCTAssertThrowsError(try AeostaraContract.OperationalContext.FallbackPolicy(policyID: "FALLBACK-STATE-002", candidates: [row]))
        XCTAssertThrowsError(try AeostaraContract.OperationalContext.FallbackPolicy(policyID: "FALLBACK-STATE-001", candidates: [row, row]))
    }

    func testMappingOmitsFailedProjectionAndRequiresOrderedEvidence() throws {
        let raw = try JSONValue.parse(fixture("MappingResult"))
        let failed = try raw.applying(.init(op: .replace, pointer: "/status", value: .string("FAILED")))
        XCTAssertThrowsError(try AeostaraContract.MappingResult(contractJSON: failed))
        let absent = try failed.applying(.init(op: .remove, pointer: "/projectedState"))
        XCTAssertEqual(try AeostaraContract.MappingResult(contractJSON: absent).contractJSON, absent)
        let reordered = try raw.applying(.init(op: .replace, pointer: "/dimensionBindings/0/dimensionID", value: .string("b8")))
        XCTAssertThrowsError(try AeostaraContract.MappingResult(contractJSON: reordered))
    }

    func testRecoveryAssessmentVectors() throws {
        // Use the source evidence as the oracle. Compute the observed result entirely through the public SDK.
        let url = try XCTUnwrap(Bundle.module.url(forResource: "recovery_escalation_vectors", withExtension: "json", subdirectory: "Fixtures/Conformance"))
        let corpus = try JSONValue.parse(Data(contentsOf: url))
        guard case .array(let vectors) = try corpus.resolve(pointer: "/vectors") else {
            throw CanonicalJSONError.invalidContract("recovery vectors")
        }
        XCTAssertEqual(vectors.count, 15)
        let binding = NativeAshBindingProvider()
        let reference = try ContractCoding.canonicalDecode(AeostaraContract.DiagnosticReference.self, from: fixture("DiagnosticReference"))
        for vector in vectors {
            guard case .string(let id) = try vector.resolve(pointer: "/fixtureID"),
                  case .string(let candidate) = try vector.resolve(pointer: "/input/candidate"),
                  let mode = try vector.resolve(pointer: "/input/runtime"),
                  case .object(let result) = try vector.resolve(pointer: "/expected/requiredSchemaOutputs/0/instance/evidence/result") else {
                throw CanonicalJSONError.invalidContract("recovery vector fields")
            }
            let expected = JSONValue.object(result)
            let context = try vector.resolve(pointer: "/input/context").flatMap { try? AeostaraContract.OperationalContext(contractJSON: $0) }
            let assessed = try binding.assess(state: candidate.utf8.map { Int($0) - 48 }, context: context,
                                              runtime: .init(contractJSON: mode))
            let assessmentFields = result.filter { !["outcome", "next_category", "fallback"].contains($0.name) }
            XCTAssertEqual(assessed.contractJSON, .object(assessmentFields), id)
            XCTAssertEqual(try AeostaraContract.StateAssessment(contractJSON: .object(assessmentFields)), assessed, id)
            if assessed.stateClass == .correctable {
                guard let context, case .string(let observed) = try vector.resolve(pointer: "/input/observed") else {
                    throw CanonicalJSONError.invalidContract("missing correction observation")
                }
                let verified = try binding.verifyCorrection(assessed, context: context, observed: observed.utf8.map { Int($0) - 48 })
                XCTAssertEqual(try expected.resolve(pointer: "/outcome"), .string(verified ? "RECOVERED" : "RECOVERY_FAILED"), id)
            } else if assessed.stateClass == .degraded {
                guard let context else { throw CanonicalJSONError.invalidContract("missing fallback context") }
                let decision = try binding.evaluateFallback(assessed, context: context, reference: reference)
                XCTAssertEqual(try expected.resolve(pointer: "/fallback/outcome"), decision.status.contractJSON, id)
                XCTAssertEqual(try expected.resolve(pointer: "/fallback/reassessment"), decision.reassessment?.contractJSON ?? .null, id)
                let replacement = try expected.resolve(pointer: "/fallback/replacement")
                if case .string(let signature) = replacement {
                    let realmID = try NativeAshBindingProvider.realmID(signature.utf8.map { Int($0) - 48 })
                    XCTAssertEqual(decision.selectedCandidateID, realmID, id)
                } else {
                    XCTAssertEqual(replacement, .null, id)
                    XCTAssertEqual(decision.selectedCandidateID, nil, id)
                }
            }
        }
    }
}
