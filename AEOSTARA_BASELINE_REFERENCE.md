# Aeostara iOS baseline reference

SDK `0.1.0-rc.2` uses a development revision of the base and its paired ASH Pattern System (APS) authority. Resolve the exact commits below when reviewing contracts or rebuilding fixtures.

| Source | Pin |
|---|---|
| [flynn33/aeostara](https://github.com/flynn33/aeostara/tree/22cf8e5d15f8738ac39abfed1b0337fd135dd12a) | `22cf8e5d15f8738ac39abfed1b0337fd135dd12a` |
| [flynn33/ASH-Pattern-System](https://github.com/flynn33/ASH-Pattern-System/tree/72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123) | `72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123` |
| APS / ASH-Model | `2.0.0-dev.1` / `1.1.0`, revision `2026-12-15.2` |
| Codeword set | `ash-model-1.1.0-aps-2.0.0-dev.1` |
| SHA-256 of the ordered compact JSON array | `75e5d01a2a6909c36295a08733c2a89feb6dfd76944a75e3ec70fdbd20c6de65` |

The [base manifest](https://github.com/flynn33/aeostara/blob/22cf8e5d15f8738ac39abfed1b0337fd135dd12a/conformance/manifest.json) binds the exact APS and ASH-Model inputs. Use the [paired verification procedure](https://github.com/flynn33/aeostara/blob/22cf8e5d15f8738ac39abfed1b0337fd135dd12a/ASH-ALIGNMENT.md) for upstream files and [native checks](Docs/SDK/CONFORMANCE.md) for this branch. The base `v1.0.0` release belongs to the previous candidate. Its archive and acceptance evidence do not qualify RC2.
