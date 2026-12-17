# Copyright 2026 James Daley, DBA: Raven Forge Software. See LICENSE for license terms.
"""Check the iOS source, archive and distribution identities before producing artifacts."""
import json
import pathlib
import re


IDENTITY_KEYS = ('platform', 'sdk_version', 'base_commit', 'ash_commit',
                 'ash_model_version', 'codeword_set_id', 'codeword_sha256')


def release_identity(config):
    return {key: config[key] for key in IDENTITY_KEYS}


def release_configuration(source):
    config = json.loads((source / 'SDK/ReleaseConfiguration.json').read_text())
    profile = json.loads((source / 'branch_profiles/platform_ios.profile.json').read_text())
    policy = json.loads((source / 'aeostara-conformance-policy.json').read_text())
    manifest = json.loads((source / 'platform/ios/PLATFORM_MANIFEST.json').read_text())
    version = (source / 'SDK_VERSION').read_text().strip()
    if (config['platform'] != 'ios' or manifest['platform'] != 'ios'
            or not re.fullmatch(r'\d+\.\d+\.\d+-rc\.[1-9]\d*', version)
            or any(v != version for v in (config['sdk_version'], profile['sdk_version'],
                                         policy['sdkVersion'], manifest['version']))):
        raise SystemExit('Inconsistent iOS SDK version or platform')
    profile_pins = {item['phrase'] for item in profile['required_phrases'] if item['file'] == 'README.md'}
    for key in ('base', 'ash'):
        pin = config[key + '_commit']
        if (not re.fullmatch('[0-9a-f]{40}', pin) or pin not in profile_pins
                or pin != policy['authority'][key + 'Commit']
                or pin != manifest['authority'][key]):
            raise SystemExit('Inconsistent iOS SDK authority: ' + key)
    model = config['ash_model_version']
    if (model != policy['authority']['ashModelVersion'] or model != manifest['authority']['ashModelVersion']
            or 'ASH-Model ' + model not in profile_pins
            or config['codeword_set_id'] != f'ash-model-{model}-aps-2.0.0-dev.1'
            or config['codeword_sha256'] != '75e5d01a2a6909c36295a08733c2a89feb6dfd76944a75e3ec70fdbd20c6de65'):
        raise SystemExit('Unexpected ASH-Model codeword binding')
    return config


if __name__ == '__main__':
    print(json.dumps(release_identity(release_configuration(pathlib.Path(__file__).resolve().parents[2])), indent=2))
