import Foundation
import XCTest
import AeostaraDomain

final class NativeAshOperationsTests: XCTestCase {
    private func state(_ bits: [Int]) throws -> AeostaraContract.AshState {
        try NativeAshBindingProvider.state(bits, sourceReference: "explicit-test-state")
    }
    private func context(known: [[Int]] = [[Int](repeating:0,count:9)],transition: Bool = false,fallback: Bool = false) throws -> SemanticContext {
        let base = try NativeSliceContext.make(),states = try known.map(state)
        let predicate = try RegisteredStatePredicate(identifier:"TEST-ACTUAL-PRECONDITION",sourceReferences:["explicit-test-coordinate-rule"],evaluate:{ observed,target in observed[8] == 0 && target[8] == 0 })
        let any = try RegisteredStatePredicate(identifier:"TEST-FALLBACK-EVIDENCE",sourceReferences:["explicit-test-fallback-eligibility"],evaluate:{_,_ in true})
        let rule = try AeostaraContract.RuleReference(ruleID:"ASH-CODEWORD-STRUCTURE-001",sourceReference:NativeAshBindingProvider.source(for:"ASH-CODEWORD-STRUCTURE-001"),ruleFamily:"CODEWORD")
        let definition = try AeostaraContract.TransitionDefinition(transitionID:"APS-TRANSITION-CW-14",codewordReference:"APS-CW-14",preconditions:[predicate.identifier],diagnosticRules:[rule])
        let fallbackPolicies = try fallback ? [FallbackPolicy(policyID:"FALLBACK-STATE-001",applicabilityConditions:[any.identifier],candidateStateReference:states[0].stateID,orderingRank:0,validationRequirements:[any.identifier],escalationOnFailure:.ESCALATE_TO_CONTAINMENT,sourceReferences:["explicit-test-fallback"])] : []
        return try .init(applicationScopeID:base.applicationScopeID,projectionSpec:base.projectionSpec,intentConstraints:base.intentConstraints,knownValidStates:KnownValidStateContext(applicationScopeID:base.applicationScopeID,recognizedStates:states,sourceReferences:["explicit-test-known-valid"]),mappingRules:base.mappingRules,transitions:TransitionRegistry(transition ? [definition] : []),predicates:PredicateRuleRegistry([predicate,any]),fallbackPolicies:FallbackPolicyRegistry(fallbackPolicies),inputDiagnosticChains:base.inputDiagnosticChains)
    }
    func testEveryRegisteredActionAgainstIndependentGeneratorSpan() throws {
        func vector(_ n: Int) -> [Int] { (0..<9).map { (n >> (8 - $0)) & 1 } }
        let rows = [0b111100000, 0b110011000, 0b101010100, 0b100110001]
        let masks = (0..<16).map { message in
            rows.enumerated().reduce(0) { $0 ^ ((message >> $1.offset) & 1 == 1 ? $1.element : 0) }
        }.sorted()
        XCTAssertEqual(Set(masks).count, 16)
        XCTAssertEqual(masks.filter { $0.nonzeroBitCount == 4 }.count, 14)
        XCTAssertEqual(masks.filter { $0.nonzeroBitCount == 8 }.count, 1)
        XCTAssertFalse(masks.contains(306))
        XCTAssertThrowsError(try NativeAshBindingProvider.xor(vector(0), vector(306)))
        XCTAssertEqual(try NativeAshBindingProvider.xor(vector(306), vector(305)), vector(3))
        let base = try context()
        let declared = try NativeAshBindingProvider(context: base).canonicalCodewordSet()
        XCTAssertEqual(declared.codewords, masks.map(vector))
        XCTAssertEqual(declared.canonicalHash, "75e5d01a2a6909c36295a08733c2a89feb6dfd76944a75e3ec70fdbd20c6de65")
        let states = try (0..<512).map { try state(vector($0)) }
        let representatives = Array(Set((0..<512).map { x in masks.map { x ^ $0 }.min()! })).sorted()
        XCTAssertEqual(representatives.count, 32)
        for x in states.indices {
            let provider = NativeAshBindingProvider(context: base)
            let result = try provider.evaluateAdmissibility(state: states[x])
            XCTAssertEqual(result.status, .WELL_FORMED_REALM)
            XCTAssertEqual(states[x].stateID, String(format: "APS-REALM-%03d", x))
            let representative = masks.map { x ^ $0 }.min()!
            XCTAssertEqual(result.orbitReference, String(format: "APS-ORBIT-%02d", representatives.firstIndex(of: representative)!))
            for (rank, mask) in masks.enumerated() {
                let transform = try AeostaraContract.CodewordTransformation(
                    transformationID: "test-\(x)-\(mask)", inputState: states[x], codeword: vector(mask),
                    outputState: states[x ^ mask], diagnosticReference: result.diagnosticReference)
                let applied = try provider.applyCodewordTransformation(transformation: transform)
                XCTAssertEqual(applied.transitionID, String(format: "APS-TRANSITION-CW-%02d", rank))
                XCTAssertEqual(applied.outputState, states[x ^ mask])
                XCTAssertEqual(applied.outputState.coordinates[7], states[x].coordinates[7])
            }
        }
    }

    func testAssessmentReplayAndFallbackPolicies() throws {
        typealias ASH = NativeAshBindingProvider
        let source = JSONValue.string("100110001")
        let original = try AeostaraContract.OperationalContext(contextID: "aeostara-fixture", allowedStableStates: ["000000000"])
        let result = try ASH.assess(candidate: source, context: original, runtime: .NORMAL)
        XCTAssertEqual(original.digest, "1d36c10701764f865c15ddcbea7cd243dec2eae5f994cd32a15f657b1df9c555")
        XCTAssertEqual(result.stateClass, .CORRECTABLE)
        XCTAssertEqual(result.codewordID, "APS-CW-09")
        XCTAssertEqual(result.delta, "100110001")
        XCTAssertTrue(try ASH.verifyCorrection(result, context: original, observed: .string("000000000")))
        XCTAssertFalse(try ASH.verifyCorrection(result, context: original, observed: source))
        let new = try AeostaraContract.OperationalContext(contextID: "changed", allowedStableStates: ["000000000"])
        XCTAssertFalse(try ASH.verifyCorrection(result, context: new, observed: .string("000000000")))
        XCTAssertTrue(try ASH.assess(candidate: source, context: nil, runtime: .NORMAL).blocked)
        XCTAssertTrue(try ASH.assess(candidate: source, context: new, runtime: nil).blocked)
        XCTAssertTrue(try ASH.assess(candidate: .array(Array(repeating: .bool(false), count: 9)), context: new, runtime: .NORMAL).blocked)
        XCTAssertThrowsError(try AeostaraContract.OperationalContext(contextID: "x", allowedStableStates: ["000000000", "000000000"]))
        XCTAssertThrowsError(try AeostaraContract.OperationalContext(contextID: "x", allowedStableStates: ["000000000"], preferredState: "100110001"))
        for mode in [AeostaraContract.RuntimeMode.CONTAINED, .FAILED, .SAFE_HALT] {
            XCTAssertEqual(try ASH.assess(candidate: .string("000000000"), context: new, runtime: mode).stateClass?.rawValue, mode.rawValue)
        }
        let diagnostic = try ASH(context: context()).evaluateAdmissibility(state: state([Int](repeating: 0, count: 9))).diagnosticReference
        for (id, expected) in [("001", "APS-REALM-000"), ("002", "APS-REALM-305"), ("999", nil)] {
            func row(_ state: String, _ order: Int) -> JSONValue {
                .object([JSONMember("state", .string(state)), JSONMember("evidence", .string("test")),
                         JSONMember(id == "001" ? "configured_rank" : "verification_sequence", .number(.integer(String(order))))])
            }
            let policy = try AeostaraContract.OperationalContext(contextID: "policy", allowedStableStates: ["000000000"],
                fallbackPolicyID: "FALLBACK-STATE-" + id, candidates: id == "999" ? [] : [row("100110001", 2), row("000000000", 1)])
            let degraded = try ASH.assess(candidate: .string("000000001"), context: policy, runtime: .NORMAL)
            XCTAssertEqual(degraded.stateClass, .DEGRADED)
            let decision = try ASH.fallback(degraded, context: policy, diagnostic: diagnostic)
            XCTAssertEqual(decision.selectedCandidateID, expected)
            XCTAssertEqual(try ASH.fallback(degraded, context: new, diagnostic: diagnostic).status, .ESCALATE_TO_CONTAINMENT)
        }
    }

    func testAssignedTopologyUsesExactMessageMass() throws {
        let topology = try NativeTopologyRequest(depth: 4, seedToken: "R", profile: .model)
        let provider = NativeAshBindingProvider(context: try context(), operations: try AshOperationContext(topology: topology))
        let plan = try provider.generateTopology(state: state([Int](repeating: 0, count: 9)))
        XCTAssertEqual(plan.nodes.count, 121)
        var mass = Array(repeating: 0, count: 16)
        for edge in plan.edges.suffix(81) {
            let message = try XCTUnwrap(edge.member("message")?.stringValue)
            let index = try XCTUnwrap(Int(message, radix: 2))
            let weight = try XCTUnwrap(edge.member("weight")?.arrayValues)
            mass[index] += 256 / (try XCTUnwrap(weight.last?.integerValue))
        }
        XCTAssertEqual(mass, [34,24,24,14,24,18,14,8,24,14,18,8,14,8,8,2])
        XCTAssertThrowsError(try provider.generateTopology(state: state([0,0,0,0,0,0,0,0,1])))
    }
    func testAllTenPublicOperationsAndAveragingUseActualCanonicalEvidence() throws {
        let zero = [Int](repeating:0,count:9),bits = [1,1,1,1,0,0,0,0,0],context = try context(known:[zero,bits],transition:true)
        let input = try state(zero),subject = try NativeAxiomSubject(stateHash:input.canonicalHash,relationCount:2,compressedMeasure:1,rawMeasure:2,scaleCount:3,erasureCost:1,selfReferenceCapable:true,selfModelAvailable:true,sourceReferences:["test-measured-subject"])
        let topology = try NativeTopologyRequest(depth:2,seedToken:"F"),request = try NativeGenerationRequest(projectName:"Example",transitionSequence:["APS-TRANSITION-CW-14"],topology:topology,profileID:"test-profile",namingPolicyID:"test-names",emissionTargetKind:"module-description",sourceReferences:["test-generation-request"])
        var callbacks = 0
        let profile = try RegisteredGenerationProfile(identifier:"test-profile",sourceReferences:["test-role-policy"],assignRoles:{ nodes in callbacks += 1;return nodes.map{.object([JSONMember("node",$0),JSONMember("role",.string("module"))])} },axiomSubject:{ state,_,_ in
            try NativeAxiomSubject(stateHash:state.canonicalHash,relationCount:1,compressedMeasure:1,rawMeasure:2,scaleCount:2,erasureCost:1,selfReferenceCapable:true,selfModelAvailable:true,sourceReferences:["test-derived-subject"])
        })
        let names = try RegisteredNamingPolicy(identifier:"test-names",sourceReferences:["test-name-policy"],names:{ project,roles in roles.indices.map{project+"-"+String($0)} })
        let descriptions = try RegisteredArtifactDescriptionRule(targetKind:"module-description",sourceReferences:["test-emission-description"],describe:{ names,_ in names.map{.object([JSONMember("name",.string($0)),JSONMember("kind",.string("module-description"))])} })
        let binding = NativeAshBindingProvider(context:context,operations:try AshOperationContext(topology:topology,axiomSubjects:[subject],generationRequest:request,generationRules:GenerationRuleRegistry(profiles:[profile],namingPolicies:[names],artifactRules:[descriptions])))
        let api: any AeostaraContract.IAshBindingProvider = binding
        XCTAssertEqual(try api.evaluateAdmissibility(state:input).status,.WELL_FORMED_REALM)
        let diagnosis = try api.diagnoseState(state:input);XCTAssertEqual(try api.classifyState(diagnostic:diagnosis),.STABLE)
        let definition = context.transitions.definitions[0],transformed = try api.resolveTransition(state:input,definition:definition)
        XCTAssertEqual(transformed.outputState.coordinates,bits)
        let transformation = try AeostaraContract.CodewordTransformation(transformationID:"test-transform",inputState:input,codeword:bits,outputState:transformed.outputState,diagnosticReference:diagnosis.diagnosticEnvelopeReference())
        XCTAssertEqual(try api.applyCodewordTransformation(transformation:transformation).outputState.coordinates,bits)
        XCTAssertEqual(try api.resolveRealmIdentity(state:input).encoding,"F2^9-binary-vector")
        let expanded = try api.generateTopology(state:input);XCTAssertEqual(expanded.nodes.count,13);XCTAssertEqual(expanded.edges.count,12);XCTAssertEqual(expanded.lineage.member("leaves")?.arrayValues?.count,9)
        XCTAssertEqual(expanded.nodes.map{$0.member("global_ordinal")?.integerValue},Array(0..<13).map(Optional.init))
        let axioms = try api.evaluateAxioms(state:input);XCTAssertEqual(axioms.count,5);XCTAssertTrue(axioms.allSatisfy{$0.evaluationResult == .PASS});XCTAssertEqual(axioms[0].evidence.member("a5_self_reference_for_consciousness"),.bool(true))
        let plan = try api.generateMaterializationPlan(state:input);XCTAssertEqual(plan.planElements.count,13);XCTAssertEqual(callbacks,1)
        let repeatedPlan = try api.generateMaterializationPlan(state:input)
        XCTAssertEqual(try ContractCoding.canonicalEncode(repeatedPlan),try ContractCoding.canonicalEncode(plan),"Identical immutable requests and registry outputs must yield the same complete plan")
        XCTAssertEqual(callbacks,2)
        let emission = try api.planArtifactEmission(plan:plan);XCTAssertEqual(emission.artifacts,plan.planElements);XCTAssertEqual(callbacks,2,"Emission must consume the complete plan without calling planner callbacks")
        let recipient = NativeAshBindingProvider(context:context,diagnosticRegistry:try binding.diagnosticRegistry())
        XCTAssertEqual(try recipient.planArtifactEmission(plan:plan).artifacts,plan.planElements)
        XCTAssertThrowsError(try NativeAshBindingProvider(context:context).planArtifactEmission(plan:plan),"Handoff requires its actual immutable provenance snapshot")
        let f: ([Int]) -> Double = {Double($0.enumerated().reduce(0){$0+$1.offset*$1.element})}
        let mean = try binding.average(state:input,function:f)
        XCTAssertEqual(mean,try binding.average(state:transformed.outputState,function:f))
        XCTAssertEqual(mean,try binding.average(state:input,function:{ bits in try binding.average(state:self.state(bits),function:f) }))
    }
    func testEmissionRejectsRehashedSemanticTamperingWithIssuedReferences() throws {
        let context = try context(),input = try state([Int](repeating:0,count:9))
        let topology = try NativeTopologyRequest(depth:1,seedToken:"F")
        let request = try NativeGenerationRequest(projectName:"Example",transitionSequence:[],topology:topology,profileID:"profile",namingPolicyID:"names",emissionTargetKind:"record",sourceReferences:["test-generation"])
        var callbacks = 0
        let profile = try RegisteredGenerationProfile(identifier:"profile",sourceReferences:["test-profile"],assignRoles:{ nodes in callbacks += 1;return nodes.map{.object([JSONMember("node",$0)])} },axiomSubject:{ state,_,_ in
            callbacks += 1;return try NativeAxiomSubject(stateHash:state.canonicalHash,relationCount:1,compressedMeasure:1,rawMeasure:2,scaleCount:2,erasureCost:1,selfReferenceCapable:true,selfModelAvailable:true,sourceReferences:["test-subject"])
        })
        let naming = try RegisteredNamingPolicy(identifier:"names",sourceReferences:["test-names"],names:{ project,roles in callbacks += 1;return roles.indices.map{project+String($0)} })
        let artifact = try RegisteredArtifactDescriptionRule(targetKind:"record",sourceReferences:["test-artifacts"],describe:{ names,_ in callbacks += 1;return names.map{.object([JSONMember("name",.string($0))])} })
        let producer = NativeAshBindingProvider(context:context,operations:try AshOperationContext(generationRequest:request,generationRules:GenerationRuleRegistry(profiles:[profile],namingPolicies:[naming],artifactRules:[artifact])))
        let plan = try producer.generateMaterializationPlan(state:input)
        let recipient = NativeAshBindingProvider(context:context,diagnosticRegistry:try producer.diagnosticRegistry())
        XCTAssertEqual(try recipient.planArtifactEmission(plan:plan).artifacts,plan.planElements)
        func replacing(_ value: JSONValue,_ key: String,_ replacement: JSONValue) -> JSONValue {
            .object(value.objectMembers!.map{ $0.name.utf8.elementsEqual(key.utf8) ? JSONMember($0.name,replacement) : $0 })
        }
        let falseTopology = replacing(plan.semanticInputs.member("topology")!,"edges",.array([.object([JSONMember("parent",.string("unissued-parent")),JSONMember("child",.string("unissued-child"))])]))
        var axioms = plan.semanticInputs.member("axiom_diagnostics")!.arrayValues!
        axioms[0] = replacing(axioms[0],"evidence",replacing(axioms[0].member("evidence")!,"compressed_measure",.number(.integer("100"))))
        let falseRealm = replacing(replacing(plan.semanticInputs.member("source_realm")!,"encoding",.string("unissued-encoding")),"stateReference",.string("unrecognized-state"))
        let variants: [(JSONValue,[JSONValue])] = [
            (replacing(plan.semanticInputs,"topology",falseTopology),plan.planElements),
            (replacing(plan.semanticInputs,"axiom_diagnostics",.array(axioms)),plan.planElements),
            (replacing(plan.semanticInputs,"source_realm",falseRealm),plan.planElements),
            (plan.semanticInputs,plan.planElements.map{replacing($0,"name",.string("unissued-artifact"))})
        ]
        for (semantic,elements) in variants {
            let hash = try CanonicalJSON.hash(.object([JSONMember("elements",.array(elements)),JSONMember("semanticInputs",semantic)]))
            let altered = try AeostaraContract.GenerationPlan(planID:"generation-"+hash,planElements:elements,semanticInputs:semantic,diagnosticReferences:plan.diagnosticReferences,planHash:hash)
            XCTAssertThrowsError(try recipient.planArtifactEmission(plan:altered)) { XCTAssertEqual(($0 as? LifecycleFailure)?.code,.malformedContract) }
        }
        XCTAssertEqual(callbacks,4,"The recipient has no planning context and cannot rerun callbacks")
    }
    func testForgedAndStaleDiagnosisAreRejected() throws {
        let zero = [Int](repeating: 0, count: 9)
        let binding = NativeAshBindingProvider(context: try context())
        let valid = try binding.diagnoseState(state: state(zero))
        let malformed = try AeostaraContract.StateValidityDiagnostic(stateValidityDiagnosticID: valid.stateValidityDiagnosticID,
            diagnosticEnvelope: valid.diagnosticEnvelope, admissibilityStatus: .MALFORMED_INPUT,
            rawCandidateReference: valid.rawCandidateReference, inputStatus: .MALFORMED,
            stateReference: nil, orbitReference: nil)
        XCTAssertThrowsError(try binding.classifyState(diagnostic: malformed))
        let other = NativeAshBindingProvider(context: try context(known: [[1,1,1,1,0,0,0,0,0]]),
                                             diagnosticRegistry: try binding.diagnosticRegistry())
        XCTAssertThrowsError(try other.classifyState(diagnostic: valid))
        XCTAssertThrowsError(try AeostaraContract.AshState(stateID: "APS-REALM-000", coordinates: zero,
                                                           sourceReference: "test", canonicalHash: String(repeating: "0", count: 64)))
    }
    func testPublicDiagnosticRegistryRejectsOrphansAndPreservesDistinctImmutableChains() throws {
        let context = try context(),provider = NativeAshBindingProvider(context:context),input = try state([Int](repeating:0,count:9))
        let admissibility = try provider.evaluateAdmissibility(state:input),diagnosis = try provider.diagnoseState(state:input)
        let snapshot = try provider.diagnosticRegistry()
        XCTAssertNotEqual(admissibility.diagnosticReference.diagnosticID,diagnosis.diagnosticEnvelope.diagnosticID)
        XCTAssertEqual(try snapshot.resolve(admissibility.diagnosticReference).ruleReferences,admissibility.diagnosticReference.ruleReferences)
        XCTAssertEqual(try snapshot.resolve(diagnosis.diagnosticEnvelopeReference()),diagnosis.diagnosticEnvelope)
        let orphan = try AeostaraContract.DiagnosticReference(diagnosticID:"never-issued",chainRootReference:"never-issued-root",diagnosticKind:.STATE_VALIDITY,ruleReferences:diagnosis.diagnosticEnvelope.ruleReferences)
        let invalid = try AeostaraContract.CodewordTransformation(transformationID:"orphan",inputState:input,codeword:input.coordinates,outputState:input,diagnosticReference:orphan)
        XCTAssertThrowsError(try provider.applyCodewordTransformation(transformation:invalid)) { XCTAssertEqual(($0 as? LifecycleFailure)?.code,.missingEvidence) }
        let second = NativeAshBindingProvider(context:context,diagnosticRegistry:snapshot)
        let valid = try AeostaraContract.CodewordTransformation(transformationID:"registered",inputState:input,codeword:input.coordinates,outputState:input,diagnosticReference:diagnosis.diagnosticEnvelopeReference())
        let result = try second.applyCodewordTransformation(transformation:valid)
        XCTAssertEqual(try second.diagnosticRegistry().resolve(result.diagnosticReference).diagnosticID,result.diagnosticReference.diagnosticID)
        XCTAssertThrowsError(try snapshot.resolve(result.diagnosticReference),"An immutable earlier snapshot cannot acquire later evidence")
        let envelope = diagnosis.diagnosticEnvelope
        let forged = try AeostaraContract.DiagnosticEnvelope(diagnosticID:envelope.diagnosticID,chainRootReference:envelope.chainRootReference,parentDiagnosticID:envelope.parentDiagnosticID,diagnosticKind:envelope.diagnosticKind,severity:envelope.severity,message:"Changed record",ruleReferences:envelope.ruleReferences,sourceReferences:envelope.sourceReferences,evidence:envelope.evidence)
        let original = try snapshot.chain(for:diagnosis.diagnosticEnvelopeReference())
        let conflicting = try AeostaraContract.DiagnosticChain(chainID:original.chainID,rootDiagnosticID:original.rootDiagnosticID,diagnostics:original.diagnostics.dropLast()+[forged])
        XCTAssertThrowsError(try NativeDiagnosticRegistry(chains:snapshot.chains+[conflicting]))
    }
    func testKnownCorrectionEvidenceAndFallbackOrderingAreSourceDerived() throws {
        let codeword = [1,1,1,1,0,0,0,0,0],zero = [Int](repeating:0,count:9)
        let correction = NativeAshBindingProvider(context:try context(transition:true))
        XCTAssertEqual(correction.classify(try correction.diagnose(codeword,eligibleTargets:[zero])),.CORRECTABLE)
        let normalization = NativeAshBindingProvider(context:try context())
        XCTAssertEqual(normalization.classify(try normalization.diagnose(codeword,eligibleTargets:[zero])),.CORRECTABLE)
        let fallback = NativeAshBindingProvider(context:try context(fallback:true)),incompatible = [0,0,0,0,0,0,0,0,1]
        XCTAssertEqual(fallback.classify(try fallback.diagnose(incompatible,eligibleTargets:[zero])),.DEGRADED)
        XCTAssertEqual(try fallback.eligibleFallbacks(for:incompatible,eligibleTargets:[zero]).map{$0.0.policyID},["FALLBACK-STATE-001"])
        XCTAssertEqual(normalization.classify(try normalization.diagnose(incompatible,eligibleTargets:[zero])),.DEGRADED)
        for value in AeostaraContract.SystemStateClass.allNativeCases { XCTAssertEqual(fallback.recoveryCategory(for:value).rawValue,["STABLE":"NO_ACTION","UNSTABLE":"TARGET_RESOLUTION_REQUIRED","CORRECTABLE":"APPLY_CORRECTION","DEGRADED":"FALLBACK_REQUIRED","CONTAINED":"CONTAINMENT_ACTIVE","FAILED":"EXTERNAL_ESCALATION_REQUIRED","SAFE_HALT":"TERMINAL_NO_RECOVERY"][value.rawValue]) }
    }
    func testMissingGenerationSubjectInvalidCodewordAndNonfiniteAverageFailClosed() throws {
        let binding = NativeAshBindingProvider(context:try context()),zero = try state([Int](repeating:0,count:9))
        XCTAssertThrowsError(try binding.generateTopology(state:zero));XCTAssertThrowsError(try binding.evaluateAxioms(state:zero));XCTAssertThrowsError(try binding.generateMaterializationPlan(state:zero))
        XCTAssertThrowsError(try binding.average(state:zero,function:{_ in .infinity}))
        XCTAssertThrowsError(try NativeTopologyRequest(depth:9,seedToken:"F"))
        let invalid = [1,0,0,0,0,0,0,0,0],output = try state(invalid)
        let diagnostic = try binding.diagnoseState(state:zero)
        XCTAssertThrowsError(try AeostaraContract.CodewordTransformation(transformationID:"invalid-C",inputState:zero,codeword:invalid,outputState:output,diagnosticReference:diagnostic.diagnosticEnvelopeReference()))
        XCTAssertEqual(try binding.resolveRealmIdentity(state:output).realmID,"APS-REALM-256")
    }
    func testDepthZeroOnlyHasRoot() throws {
        let binding = NativeAshBindingProvider(context:try context(),operations:try AshOperationContext(topology:NativeTopologyRequest(depth:0,seedToken:"F")))
        let root = try binding.generateTopology(state: state([Int](repeating: 0, count: 9)))
        XCTAssertEqual(root.nodes.count, 1)
        XCTAssertTrue(root.edges.isEmpty)
        XCTAssertEqual(root.lineage.member("leaves"), .array([.string("R")]))
    }
    func testFailedAxiomsPreserveAllFiveChecksAndNotes() throws {
        let context = try context(),state = try self.state([Int](repeating:0,count:9)),subject = try NativeAxiomSubject(stateHash:state.canonicalHash,relationCount:0,compressedMeasure:2,rawMeasure:1,scaleCount:1,erasureCost:0,selfReferenceCapable:true,selfModelAvailable:false,sourceReferences:["test-negative-subject"])
        let values = try NativeAshBindingProvider(context:context,operations:AshOperationContext(axiomSubjects:[subject])).evaluateAxioms(state:state)
        XCTAssertEqual(values.map(\.evaluationResult),Array(repeating:.FAIL,count:5));XCTAssertEqual(values[0].evidence.member("notes")?.arrayValues?.count,5);XCTAssertEqual(values[0].evidence.member("overall_pass"),.bool(false))
    }
}
private extension AeostaraContract.StateValidityDiagnostic {
    func diagnosticEnvelopeReference() throws -> AeostaraContract.DiagnosticReference {
        try .init(diagnosticID:diagnosticEnvelope.diagnosticID,chainRootReference:diagnosticEnvelope.chainRootReference,diagnosticKind:.init(rawValue:diagnosticEnvelope.diagnosticKind.rawValue)!,ruleReferences:diagnosticEnvelope.ruleReferences)
    }
}
private extension AeostaraContract.SystemStateClass { static var allNativeCases: [Self] { [.STABLE,.UNSTABLE,.CORRECTABLE,.DEGRADED,.CONTAINED,.FAILED,.SAFE_HALT] } }
