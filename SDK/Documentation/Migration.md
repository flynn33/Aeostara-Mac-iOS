# Migration to macOS SDK 0.1.0-rc.2

This source candidate updates both public modules to the paired Aeostara and APS 2.0.0-dev.1 development revision 2026-12-15.2. Keep the previous SDK, application and data together for rollback. Rebuild both modules and recompile every consumer.

## Upgrade stored records

1. Back up the original observations, policies, assessments and stores before upgrading. Keep historical audit entries unchanged.
2. Preserve the original nine observations in b0 through b8 order. The doubly even [9,4,4] code still has 16 words. Eight transition masks changed. Coordinate eight now stays fixed and coordinate nine can change. Realm 306 is valid, but its bit pattern cannot be used as a transition mask.
3. Recover a historical action from its verified original rank or message and version. For example, message 0001 selects `APS-CW-09` and `APS-TRANSITION-CW-09`. It transforms realm 000 into realm 305. If the old evidence contains only a fixture integer, require the original source before reissuing the action. Never swap two bits in arbitrary observations.
4. Recreate realm IDs, coordinate hashes, codeword and orbit indexes, projection results and cached plans. Discard outstanding execution authorizations. Reassess the raw observations with the application context and request fresh authorization before a write.
5. Compare results with the paired fixtures and verify a backup restore. If a comparison fails, restore the previous application, SDK and stores together.

## Update callers

Use `AeostaraContract.OperationalContext` for explicit assessment with `NativeAshBindingProvider.assess`. A well-formed realm can be operationally degraded. Check `assessmentBlocked` before consuming any class or category. For healing, declare known stable states, mappings, intent constraints, evidence, transitions, predicates and policy through the native context and service. An unresolved choice between reachable targets requires an explicit preferred state or application decision. Recreate the context and replan. Do not reuse an old `NORMALIZE_STATE` action.

`MappingResult.projectedState` is optional and present only on `MAPPED` results. Registered transitions use the canonical rank-based ID and reference. Generation callbacks read `node_id` from the APS node and return their role binding as `nodeID`. The default topology profile uses C/P/N paths. Select `.model` explicitly for weighted edges and an even-parity root.

The fallback registry selects configured rank in ascending order or verification sequence in descending order. Supply unique candidate states, a nonnegative ordering value and explicit source evidence. Equal values compare by realm ID. The containment registry takes no candidates. The pure assessment API can report a replacement requiring follow-up. The native writer also requires a stable, intent-compatible post-state, policy approval, an exclusive verified backup and durable audit. Terminal halt requires a new external decision.

First-party code is licensed under Apache License 2.0. Retain LICENSE, NOTICE and credit to James Daley, DBA Raven Forge Software. Preserve the original terms of external material.
