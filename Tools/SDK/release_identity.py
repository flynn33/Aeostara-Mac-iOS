# Copyright 2026 James Daley, DBA: Raven Forge Software. See LICENSE for license terms.
"""Verify the macOS SDK's source binding before building or accepting an archive."""
from __future__ import annotations

import hashlib
import json
import pathlib
import re


def release_identity(source: pathlib.Path, config: dict, build: dict | None = None) -> dict:
    # Independent generator span in ASH-Model x1...x9 order, with x8 invariant.
    masks = [0]
    for generator in (480, 408, 340, 305):
        masks += [mask ^ generator for mask in masks]
    signatures = [f'{mask:09b}' for mask in sorted(masks)]
    words = [list(map(int, signature)) for signature in signatures]
    digest = hashlib.sha256(json.dumps(words, separators=(',', ':')).encode('utf-8')).hexdigest()
    binding = {
        'base_commit': '22cf8e5d15f8738ac39abfed1b0337fd135dd12a',
        'ash_commit': '72b0a4e3dbf1f16f04c4a97a2f4626d8ddc48123',
        'ash_model_version': '1.1.0',
        'codeword_set_id': 'ash-model-1.1.0-aps-2.0.0-dev.1',
        'codeword_sha256': digest,
    }
    expected = dict(binding, sdk_version=(source / 'SDK_VERSION').read_text().strip(), platform='macos')
    records = [('configuration', config)]
    if build is not None:
        records.append(('build manifest', build))
    for label, record in records:
        for field, value in expected.items():
            if record.get(field) != value:
                raise SystemExit(f'SDK {label} does not match the native release binding: {field}')

    domain = source / 'Sources/AeostaraMacDomain'
    runtime = (domain / 'AshBinding.swift').read_text()
    table = re.search(r'public static let codewords: \[\[Int\]\] = \[(.*?)\]\.map', runtime, re.S)
    if not table or json.loads('[' + table[1] + ']') != signatures:
        raise SystemExit('Native codeword table differs from the pinned ASH-Model span')
    diagnostics = (domain / 'DiagnosticContract.swift').read_text()
    contracts = (domain / 'ContractModels.swift').read_text()
    if any(binding[key] not in runtime or binding[key] not in diagnostics for key in ('ash_commit', 'base_commit')):
        raise SystemExit('Native authority commit differs from the release binding')
    if expected['sdk_version'] not in diagnostics or digest not in contracts or binding['codeword_set_id'] not in contracts:
        raise SystemExit('Native diagnostic or contract identity differs from the release binding')
    return binding
