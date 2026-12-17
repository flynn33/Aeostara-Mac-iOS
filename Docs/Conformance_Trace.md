# Native iOS conformance trace

This trace maps iOS source contracts to native code and tests for `0.1.0-rc.2`. See [verification steps](SDK/CONFORMANCE.md) for the distinction between source checks and distribution evidence. The [RC1 trace](https://github.com/flynn33/Aeostara-Mac-iOS/blob/b81744e920653a2d9a44b62788da07e1ae1d7032/Docs/Conformance_Trace.md) preserves earlier interface, simulator and consumer results.

The [development baseline](../AEOSTARA_BASELINE_REFERENCE.md) pins [Aeostara 22cf8e5](https://github.com/flynn33/aeostara/tree/22cf8e5d15f8738ac39abfed1b0337fd135dd12a), [APS 72b0a4e](https://github.com/flynn33/ASH-Pattern-System/tree/72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123) and ASH-Model 1.1.0. RFD compatibility remains pinned to `8dd6e75a06336491b249fac3577db75458db8c13`, v0.7.0. APS controls codewords, orbits, diagnostics, classification, recovery and fallback ordering. The paired base contracts define serialized fields and enums. The application owns mappings, intent, policy and resource scope.

## Canonical data and projection

| Pinned source and section | Native owning symbol | Source checks |
| --- | --- | --- |
| base `specs/algorithms/json_canonicalization.pseudo.md`, Deterministic Ordering and Tie-Breaking; `json_pointer_resolution.pseudo.md` | `CanonicalJSON`, `JSONValue`, `JSONMember`, `JSONPointer` in `Sources/AeostaraDomain/CanonicalJSON.swift` | `NativeSemanticSliceTests.testByteDistinctUnicodeMembersAndPointerIdentity`, `testCanonicalNumberAndBooleanIdentity`; `NativeContractCodecTests.testFreeJSONFieldsPreserveUnicodeIdentityAndRejectDuplicateAndUnknownMembers`, `testPointerMutationRetainsEmptyContainersRootAndArrayOrder` |
| base `specs/contracts/*.schema.json`, 61 titles; integer schema admission | `AeostaraContract` immutable DTOs in `ContractModels.swift` and `OperationalAssessment.swift`; `ContractCoding`; exact unbounded `JSONInteger` for `AuditEvent.eventSequence` | `NativeContractCodecTests.testAllSixtyOneDTOsRoundTripCanonicalData`, `testSchemaIntegerDecimalsAndUnboundedAuditSequenceArePreserved`, `testLexicalIntegerAdmissionNeverRoundsDecimalOrExponentTokens` |
| base `specs/algorithms/semantic_projection.pseudo.md`, missing/malformed/ambiguous evidence; `specs/interfaces/ISemanticProjector.pseudo.md` | `SemanticContext`, `MappingRuleRegistry`, `NativeSemanticProjector.project` in `SemanticProjection.swift` | `NativeSemanticSliceTests.testMissingEvidenceReturnsTruthfulDiagnosticFailure`, `testUnknownMappingRuleFailsClosed`, `testEqualDocumentsCanBeSemanticallyIncompatible` |
| base `specs/algorithms/ash_diagnostic_evaluation.pseudo.md`; ASH `specs/core/state-validity-diagnostics.pseudo.md` | `NativeHealingEngine.prepareNative`, `NativeAshBindingProvider.diagnose`, `diagnosticEvidence` | `NativeSemanticSliceTests.testSurfaceDifferenceDoesNotAuthorizeRecovery`, `testUniqueCorrectionUsesCanonicalCodeword` |
| base `specs/algorithms/diagnostic_chain_integrity.pseudo.md`, earlier parent/root/rule resolution | `SemanticContext.inputDiagnosticChains`, `NativeDiagnosticRegistry.resolve`, `NativeAshBindingProvider.diagnosticRegistry`, `SemanticLedger` | `NativeAshOperationsTests.testPublicDiagnosticRegistryRejectsOrphansAndPreservesDistinctImmutableChains` |

`ContractCoding.canonicalEncode/canonicalDecode` are the exact public canonical boundary. Ordered member names compare decoded UTF-8 bytes: literal `a` and escaped `\u0061` are duplicates; composed and decomposed Unicode spellings remain distinct. Coordinates and masks accept only nine integer bits. Arbitrary integer tokens retain every decimal digit. Decimal/exponent tokens are retained as `JSONNumber.decimal` before binary floating-point conversion; exact coefficient/exponent arithmetic admits only mathematically integral integer DTO inputs. This preserves values beyond Double precision and rejects fractions that Double rounds to an integer. General free JSON keeps its real/decimal category and exact retained value. Programmatic `real(Double)` remains supported only for finite values. Exponents outside native Int and expanded integer outputs above the 16 MiB native output bound fail explicitly; these resource limits are not schema constraints. Foundation `JSONEncoder/JSONDecoder` convenience cannot promise arbitrary member identity or unbounded integer parity and must not replace the canonical codec in hashes or lifecycle inputs.

The caller supplies immutable, application-bound projection rules, pointers, intent constraints, known-valid states, and actual input diagnostic chains. Registered mapping callbacks produce candidate bits and inverse operations; the SDK validates their outputs and derives classifications and write eligibility. Callbacks must honor their declared pure semantics. Missing semantic context on the legacy `HealingEngine` entrypoints produces a typed failure. The legacy adapter delegates complete native recovery when explicit context, policies, scoped resources, and native I/O are supplied.

Full intent means all declared intent constraints, including the nine registered bindings used by the consumer examples. Unbound display fields remain surface evidence. Materialized target hashes and post-execution resource verification are exact; surface differences alone do not authorize recovery.

Optional lifecycle diagnostics carry the actual retained preparation plan event into policy as an explicit cause and parent operation. Verification and fallback preparation are child operations, and their actual terminal retained events become causes of the enclosing execution outcome. A shared incident persists through rollback, fallback, containment, and halt; blocked and malformed policy paths emit their actual outcomes. The release profile retains the plan anchor while earlier routine preparation remains sampled. `NativeExecutionTests.testNativeDiagnosticFaultRecoveryKeepsIncidentAndActualCausalLinks`, `testNativeDiagnosticPolicyDenialRetainsActualPlanningCause`, and `testNativeDiagnosticMalformedPolicyRetainsActualPlanningCause` exercise both profiles and stale-independent mandatory behavior. Mandatory audit failures during recovery and control emit their actual `.audit` fault and retain the initiating fault and restrictions. Fallback reports the actual failed policy, audit, backup, mutation, or verification stage. `testLateRecoveryAuditFailuresKeepActualStageAndOriginalVerificationFault`, `testFallbackDiagnosticsNameActualBackupAuditAndMutationFailures`, `testOperatorAuditFaultDiagnosticsFollowActualControlDecision`, and `testRejectedContainedMutationAuditFaultIsChainedToTerminalDecision` exercise both diagnostic profiles and original-byte preservation.

## Full public ASH interface

The ten `AeostaraContract.IAshBindingProvider` operations are native in `AshOperations.swift`. Its provider keeps completed diagnostic chains as immutable values scoped to that provider. `diagnosticRegistry()` returns an immutable snapshot; a recipient provider can receive that snapshot explicitly for handoff. Every reference is resolved against actual input or issued chains with exact root, identity, kind, and rules. Operation/evidence content addresses distinguish different operations and preserve equal-request planning. No missing reference creates a replacement record.

| Public operation | Pinned source section or rule | Native implementation and source checks |
| --- | --- | --- |
| `evaluateAdmissibility` | ASH `core/state-admissibility.pseudo.md`; `ASH-ADMISSIBILITY-CLASSIFICATION-001` | `NativeAshBindingProvider.evaluateAdmissibility`, `diagnose`; `NativeAshOperationsTests.testAllTenPublicOperationsAndAveragingUseActualCanonicalEvidence` |
| `diagnoseState` | ASH `core/state-validity-diagnostics.pseudo.md`; `ASH-STATE-VALIDITY-001` | `diagnoseState`, `diagnosticEvidence`; same full-interface test and `testKnownCorrectionEvidenceAndFallbackOrderingAreSourceDerived` |
| `classifyState` | ASH `core/system-state-classification.pseudo.md`; `ASH-CLASSIFICATION-MAPPING-001` | `classifyState`, exact SDK diagnosis recomputation in `NativeAshOperationsTests.testForgedAndStaleDiagnosisAreRejected` |
| `applyCodewordTransformation` | ASH `core/codeword-set.pseudo.md`; `algorithms/transition-system.pseudo.md`, apply_codeword_transition | `applyCodewordTransformation`, full-nine `xor`; full-interface test and `testPublicDiagnosticRegistryRejectsOrphansAndPreservesDistinctImmutableChains` |
| `resolveRealmIdentity` | ASH `core/realm-identity.pseudo.md`, injective full-nine encoding | `resolveRealmIdentity`; full-interface test, invalid-state rejection in `testMissingGenerationSubjectInvalidCodewordAndNonfiniteAverageFailClosed` |
| `resolveTransition` | ASH `algorithms/transition-system.pseudo.md`, apply_transition | exact immutable registered definition and preconditions; full-interface test |
| `generateTopology` | APS `algorithms/branching-semantics.pseudo.md`, base `topology_generator_binding.md` | `NativeTopologyRequest`, ternary `topology` and `NativeAshOperationsTests.testDepthZeroOnlyHasRoot` |
| `evaluateAxioms` | ASH `algorithms/axiom-evaluation.pseudo.md`, diagnose_axioms and Contract rule | explicit `NativeAxiomSubject`, all five `axioms` predicates and notes; full-interface test and `testFailedAxiomsPreserveAllFiveChecksAndNotes` |
| `generateMaterializationPlan` | ASH `algorithms/generation-planning.pseudo.md`, generate_plan and Required invariants | explicit registered roles, naming, descriptions, transitions, measured subject, complete semantic inputs; full-interface test asserts repeated complete canonical plans match |
| `planArtifactEmission` | ASH `algorithms/generation-planning.pseudo.md`, Materialization boundary; base artifact emission interface | `generationLedger`, complete semantic-input/artifact identity bound to its exact issued reference and immutable chain, realm state/encoding and axiom-envelope coherence; full-interface test proves recipient handoff and no planner callbacks; `testEmissionRejectsRehashedSemanticTamperingWithIssuedReferences` rejects rehashed topology, axiom, realm and artifact substitution |

`NativeAshBindingProvider.average` implements the ASH `algorithms/averaging-operator-semantics.pseudo.md` full-codeword-set mean. The full-interface test exercises invariance and idempotence; nonfinite callback results fail closed. `NativeSemanticSliceTests.testExhaustiveCanonicalCodewordOrbits` exercises all 512 nine-bit states with the exact 16 canonical [9,4,4] codewords.

## Structural and operational decisions

`NativeAshBindingProvider.canonicalCodewords` derives the ascending XOR span of 480, 408, 340 and 305. The rank-four span has minimum distance four. All 16 weights are divisible by four. Bit b7 remains fixed and b8 varies. Mask `APS-CW-09` is 305. The observation 306 remains structurally valid. See the [migration procedure](../SDK/Documentation/Migration.md) before importing older records.

`OperationalAssessment.swift` implements the base `ASSESSMENT.md` profile.

| Decision | API and invariant |
| --- | --- |
| Structural assessment | `NativeAshBindingProvider.assess` parses all 512 states. Malformed input carries no state. Missing context or mode blocks classification. |
| Operational assessment | `OperationalContext` binds allowed states, an optional preference and an explicit fallback policy. `StateAssessment` records the context digest, candidates and selected mask. Multiple reachable targets without a usable preference require resolution. |
| Correction | `verifyCorrection` replays the original decision under the current context and requires a fresh observation of the selected stable target. |
| Fallback | `fallback` applies `FALLBACK-STATE-001` by increasing configured rank or `FALLBACK-STATE-002` by decreasing verification sequence, breaking ties by increasing realm ID. `FALLBACK-STATE-999` escalates directly. The pure decision reassesses the first candidate and accepts STABLE, CORRECTABLE or UNSTABLE. |

Native writes require separate evidence of intent, applicability, authorization and a registered stable target. A fallback may cross orbits. It carries no correction mask. A projection supplies `projectedState` only for `MAPPED`. Topology supports depths zero through six. Depth zero has one root and zero edges. The `aps-structural-2.0` profile preserves ordered paths. The `ash-model-1.1.0` profile uses an even-parity root and records states, transitions and weights.

## Complete recovery and native safety

| Pinned source and obligation | Native owning symbol | Source checks |
| --- | --- | --- |
| base `specs/algorithms/healing_flow.pseudo.md`, ordered diagnosis/classification/category/planning; `IHealingEngine.pseudo.md` | `NativeHealingEngine.prepareNative`, `dryRun`, `heal`, `NativePreparedExecution` | semantic slice tests; `NativeExecutionTests.testPreparedTokenOwnershipReentrancyAndReplayAreRejected` |
| base `recovery_plan_generation.pseudo.md`, `recovery_step_generation.pseudo.md`, `recovery_plan_deterministic_identity.pseudo.md` | pure canonical target/materialization planning, plan hash excluding creation time | `NativeSemanticSliceTests.testUniqueCorrectionUsesCanonicalCodeword`; surface/no-action tests |
| base policy gate and propagation boundaries | `NativePolicyRegistry.decide`, `prepareExecution`, `finishWithoutMutation` | `NativeExecutionTests.testPolicyBlockAndMalformedPolicyCannotCreateBackupOrMutate` |
| base mandatory audit and backup before mutation | `prepareExecution`; `ScopedResourceIO.audit`, `backup` | `testAuditAndBackupFailuresFailClosedBeforeFirstMutation`, `testStalePreparedStateAndBackupCollisionAreRejected`, `testActualNativeHealPreservesCosmeticEvidenceAndVerifiesFullTarget` |
| explicit app-root scope, resource ownership, aliases and concurrent calls | `ScopedResourceIO.validateRoot`, `validateParent`, `validateLocks`, native advisory leases, inode-checked publication/cleanup | `testTwoRealAdapterInstancesAndSymlinkAliasContendOnSameLease`, `testHardlinkOutsideSymlinkAndPathIdentityCollisionAreRejected`, `testReplacedLockNamespaceOrNamedLockInvalidatesOldLeaseBeforeAnyAuthorizedIO`; `NativeSafetyRegressionTests` root/parent/configuration/staging replacement tests |
| exact live preconditions and immutable prepared ownership | `NativeHealingEngine.execute`, `NativePreparedExecution.claim` | `testStaleConfigurationAfterTokenPreservesCallerBytesWithoutRollback`, token ownership/replay tests |
| base verification before success; ASH recovery postdiagnosis VALID/STABLE | native complete-document/hash/semantic verification | `testActualNativeHealPreservesCosmeticEvidenceAndVerifiesFullTarget`, `testPartialWriteAndVerificationFailureRestoreExactBackup` |
| base rollback integrity and original fault preservation | exact backup restoration/reread; truthful rollback receipt | `testPartialWriteAndVerificationFailureRestoreExactBackup`, `testFailedRollbackNeverClaimsRestoredAndSafeHaltIsTerminal` |
| ASH `algorithms/recovery-fallback-semantics.pseudo.md`, fallback selection and revalidation | `attemptFallback`, fresh policy/audit/backup/verification | `testRegisteredFallbackUsesFreshBackupAndRevalidatesStableAfterOriginalFailure`, `testMalformedResourceAfterFailedWriteAndRollbackStillHaltsWithOriginalFailure` |
| ASH `algorithms/containment-safe-failure-semantics.pseudo.md`, triggers, invariants and diagnostic chaining | `requestContainment`, `rejectContainedMutation`, `enterContainment`, `enterSafeHalt`, durable operator-control audit | `testContainmentInvalidatesEarlierPreparedPlanBeforeExecution`, `testContainmentBreachRecordsTerminalChain`, `testPublicContainmentAndHaltPersistActualNativeAuditBeforeSuccess`, `testOperatorAuditFailureCannotReturnControlSuccessOrRelaxRestriction`, `testUnreadableContainmentBoundaryAfterFailedRollbackEntersTerminalHalt` |
| diagnostic capture/export remains independent of mandatory audit and recovery | optional `DiagnosticRecording`; release collector, development-only collector, paired exporter | `NativeSliceDiagnosticIntegrationTests`; `DiagnosticTests` paired parity, privacy, bounds, retention, expiry, concurrency, collisions, partial export and staging substitution cases |

Advisory leases coordinate cooperating SDK instances. Native guards reject replaced roots, parents, lock namespaces, named locks, configuration identities, and staged names before publication. They do not make arbitrary external namespace changes transactional across an operating-system rename. Root ownership and private directory permissions are required; SDK cleanup removes only its own still-matching inode.

## Static codec inventory

`NativeContractCodecTests.testAllSixtyOneDTOsRoundTripCanonicalData` exercises the base shapes in `ContractModels.swift` and `OperationalAssessment.swift`. Codec round trips establish representation. Recovery requires separate behavioral tests.

| Base schema | Native immutable type |
| --- | --- |
| `AdmissibilityResult.schema.json` | `AeostaraContract.AdmissibilityResult` |
| `ArtifactEmissionPlan.schema.json` | `AeostaraContract.ArtifactEmissionPlan` |
| `AshSemanticState.schema.json` | `AeostaraContract.AshSemanticState` |
| `AshState.schema.json` | `AeostaraContract.AshState` |
| `AuditChain.schema.json` | `AeostaraContract.AuditChain` |
| `AuditEvent.schema.json` | `AeostaraContract.AuditEvent` |
| `AxiomDiagnostic.schema.json` | `AeostaraContract.AxiomDiagnostic` |
| `BackupRecord.schema.json` | `AeostaraContract.BackupRecord` |
| `BackupResult.schema.json` | `AeostaraContract.BackupResult` |
| `CanonicalCodewordSet.schema.json` | `AeostaraContract.CanonicalCodewordSet` |
| `CodewordTransformation.schema.json` | `AeostaraContract.CodewordTransformation` |
| `ContainmentDecision.schema.json` | `AeostaraContract.ContainmentDecision` |
| `DesiredState.schema.json` | `AeostaraContract.DesiredState` |
| `DesiredSystemIntent.schema.json` | `AeostaraContract.DesiredSystemIntent` |
| `DiagnosticChain.schema.json` | `AeostaraContract.DiagnosticChain` |
| `DiagnosticEnvelope.schema.json` | `AeostaraContract.DiagnosticEnvelope` |
| `DiagnosticReference.schema.json` | `AeostaraContract.DiagnosticReference` |
| `DriftEvent.schema.json` | `AeostaraContract.DriftEvent` |
| `DryRunResult.schema.json` | `AeostaraContract.DryRunResult` |
| `EncodedState.schema.json` | `AeostaraContract.EncodedState` |
| `EscalationDecision.schema.json` | `AeostaraContract.EscalationDecision` |
| `ExecutionContext.schema.json` | `AeostaraContract.ExecutionContext` |
| `ExecutionStepResult.schema.json` | `AeostaraContract.ExecutionStepResult` |
| `FallbackDecision.schema.json` | `AeostaraContract.FallbackDecision` |
| `GenerationPlan.schema.json` | `AeostaraContract.GenerationPlan` |
| `HealResult.schema.json` | `AeostaraContract.HealResult` |
| `Invariant.schema.json` | `AeostaraContract.Invariant` |
| `JsonCanonicalizationRule.schema.json` | `AeostaraContract.JsonCanonicalizationRule` |
| `JsonDocumentReference.schema.json` | `AeostaraContract.JsonDocumentReference` |
| `JsonMutationOperation.schema.json` | `AeostaraContract.JsonMutationOperation` |
| `JsonPointer.schema.json` | `AeostaraContract.JsonPointer` |
| `MappingAmbiguity.schema.json` | `AeostaraContract.MappingAmbiguity` |
| `MappingResult.schema.json` | `AeostaraContract.MappingResult` |
| `ModuleManifest.schema.json` | `AeostaraContract.ModuleManifest` |
| `ObservedState.schema.json` | `AeostaraContract.ObservedState` |
| `ObservedSystemState.schema.json` | `AeostaraContract.ObservedSystemState` |
| `OperationalContext.schema.json` | `AeostaraContract.OperationalContext` |
| `PolicyBundle.schema.json` | `AeostaraContract.PolicyBundle` |
| `PolicyDecision.schema.json` | `AeostaraContract.PolicyDecision` |
| `RealmIdentity.schema.json` | `AeostaraContract.RealmIdentity` |
| `RecoveryCategory.schema.json` | `AeostaraContract.RecoveryCategory` |
| `RecoveryOutcome.schema.json` | `AeostaraContract.RecoveryOutcome` |
| `RecoveryPlan.schema.json` | `AeostaraContract.RecoveryPlan` |
| `RecoveryStep.schema.json` | `AeostaraContract.RecoveryStep` |
| `RepairAction.schema.json` | `AeostaraContract.RepairAction` |
| `RepairPlan.schema.json` | `AeostaraContract.RepairPlan` |
| `RollbackPlan.schema.json` | `AeostaraContract.RollbackPlan` |
| `RollbackResult.schema.json` | `AeostaraContract.RollbackResult` |
| `RuleReference.schema.json` | `AeostaraContract.RuleReference` |
| `SafeHaltDecision.schema.json` | `AeostaraContract.SafeHaltDecision` |
| `SemanticDimensionBinding.schema.json` | `AeostaraContract.SemanticDimensionBinding` |
| `SemanticProjectionSpec.schema.json` | `AeostaraContract.SemanticProjectionSpec` |
| `StateAssessment.schema.json` | `AeostaraContract.StateAssessment` |
| `StateValidityDiagnostic.schema.json` | `AeostaraContract.StateValidityDiagnostic` |
| `SurfaceDifference.schema.json` | `AeostaraContract.SurfaceDifference` |
| `SystemStateClass.schema.json` | `AeostaraContract.SystemStateClass` |
| `TopologyPlan.schema.json` | `AeostaraContract.TopologyPlan` |
| `TransitionDefinition.schema.json` | `AeostaraContract.TransitionDefinition` |
| `TransitionResult.schema.json` | `AeostaraContract.TransitionResult` |
| `VerificationPlan.schema.json` | `AeostaraContract.VerificationPlan` |
| `VerificationResult.schema.json` | `AeostaraContract.VerificationResult` |
