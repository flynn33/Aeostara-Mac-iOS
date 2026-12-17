# Aeostara baseline reference

| Authority | Pinned development version |
|---|---|
| [Aeostara](https://github.com/flynn33/aeostara/commit/22cf8e5d15f8738ac39abfed1b0337fd135dd12a) | `22cf8e5d15f8738ac39abfed1b0337fd135dd12a` |
| [ASH Pattern System](https://github.com/flynn33/ASH-Pattern-System/commit/72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123) | `72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123` |
| Paired development version | `2.0.0-dev.1`, revision `2026-12-15.2` |
| ASH-Model | `1.1.0` |
| SHA-256 of the compact ordered mask array | `75e5d01a2a6909c36295a08733c2a89feb6dfd76944a75e3ec70fdbd20c6de65` |

The [paired migration guide](https://github.com/flynn33/aeostara/blob/22cf8e5d15f8738ac39abfed1b0337fd135dd12a/ASH-ALIGNMENT.md) records the upstream revision and verifier commands. Match the full commits and pinned file digests. The previous SDK used Aeostara v1.0.0 and the older ASH coordinate convention. Preserve those records for rollback.

Run `swift test` and `swift test -c release` from the native repository. See [the conformance trace](Docs/Conformance_Trace.md) for contract hashes and [SDK migration](SDK/Documentation/Migration.md) for the upgrade sequence.
