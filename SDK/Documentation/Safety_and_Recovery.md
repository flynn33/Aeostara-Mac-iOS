# Safety and recovery

The consuming application owns its authorized configuration scope, desired intent, policy, consent, lifecycle and presentation. Aeostara has no authority to scan arbitrary directories or invent a valid state. Keep external writers outside an active healing operation; leases coordinate cooperating native adapters, and stale byte identities reject changed input.

Before mutation, supply a complete semantic context and an actual policy registry/bundle. Missing or malformed requested policy input fails closed. Stable/no-action paths still evaluate provided policies. A policy denial produces no configuration mutation or backup. Optional diagnostics do not replace mandatory durable audit. Audit persistence and verified exclusive backup must succeed before a write. Existing backup bytes are preserved on collision.

Native resource validation rejects destinations outside the declared root, hard-link aliases, colliding resource identities and unsafe traversal. Symbolic aliases that resolve to the same authorized resource share the lease identity. Export roots are stricter: use a private existing canonical directory without intermediate symlinks. Native files use anchored descriptors, exclusive creation and identity checks.

Plans bind observed and desired canonical hashes before execution. Replacement checks the expected stored bytes. Verification re-observes actual content and semantic state. Rollback success requires exact restoration and verification; false, thrown, partial and wrong-byte restoration remain failures. Preserve the originating failure even when recovery fails.

An unresolved choice among reachable targets blocks correction until the application supplies an explicit preference. For a degraded state the assessment uses one of three fallback policies.

- `FALLBACK-STATE-001` selects the lowest configured rank.
- `FALLBACK-STATE-002` selects the latest verification sequence.
- `FALLBACK-STATE-999` escalates directly to containment.

The first two policies break ties by ascending realm ID. Reassess the selected candidate under the original context. The pure decision accepts `STABLE`, `CORRECTABLE` or `UNSTABLE`. A replacement can cross an orbit and carries no correction mask. Native writes require a registered stable candidate, applicable policy, confirmed intent, audit, backup and successful postchecks. Unavailable fallback moves to containment and then terminal safe halt when its obligations cannot be established. Contained instances permit only their declared restricted operations; they cannot resume arbitrary mutation. Reentrant execution and replayed/foreign preparation tokens fail.

Source fault-injection tests and public binary consumer checks cover different failure boundaries. Neither establishes immunity to non-cooperating kernel-level races, device loss or every filesystem.
