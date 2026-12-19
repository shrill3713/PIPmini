"""Check resource completeness and constrain the upstream diff to localization."""
from pathlib import Path
import json
import re
import subprocess

root = Path(__file__).resolve().parent.parent

def read(path):
    return json.loads(subprocess.check_output(['plutil', '-convert', 'json', '-o', '-', str(path)]))

english = read(root / 'pip/en.lproj/Localizable.strings')
locales = ('en', 'zh-Hans', 'zh-Hant', 'ja', 'ko', 'ru')
tables = ('Localizable.strings', 'InfoPlist.strings')
placeholder = re.compile(r'%(?:\d+\$)?(?:@|s|u|d|f)')
app = root / 'build/Release/PIPmini.app'
for code in locales:
    values = read(root / f'pip/{code}.lproj/Localizable.strings')
    assert values.keys() == english.keys(), f'{code}: missing or extra keys'
    for key, value in values.items():
        assert value.strip(), f'{code}: empty {key}'
        assert placeholder.findall(value) == placeholder.findall(key), f'{code}: placeholders in {key}'
    for table in tables:
        source = read(root / f'pip/{code}.lproj/{table}')
        if app.exists():
            bundled = read(app / f'Contents/Resources/{code}.lproj/{table}')
            assert source == bundled, f'{code}: stale bundled {table}'

# Preserve upstream network, capture and image assets. The README has its own icon.
readme_icon = 'img/pip-readme.svg'
unchanged = ['airplay', 'airplay_sender', 'img', 'pip/HLSPlayer.m',
             'pip/airplaySender.m', 'pip/window.h', 'pip/incbin.h']
subprocess.run(['git', 'diff', '--exit-code', '5d48a2f', '--', *unchanged,
                f':(exclude,literal){readme_icon}'], cwd=root, check=True)
allowed = {'pip/main.m', 'pip/window.m', 'pip/preferences.m', 'pip.xcodeproj/project.pbxproj', 'CMakeLists.txt', 'run.sh', 'pip/preferences.h', 'pip/info.plist', 'pip/receiver.m', 'package.sh', 'settings.py', 'README.md'}
# These fork files were added after the upstream baseline was set.
allowed.update({
    readme_icon, 'docs/BUILD.md', 'docs/LOCALIZATION.md', 'docs/RELEASE-PREVIEW.md',
    'docs/release-notes/3.1/RELEASE-NOTES.md', 'docs/release-notes/3.2/RELEASE-NOTES.md',
    'pip/Localization.h', 'pip/Localization.m',
    'scripts/macos_privacy.py', 'scripts/test-localization.sh', 'scripts/test-upstream-ui.sh',
    'tests/LocalizationTests.m', 'tests/UpstreamUITests.m', 'tests/check_localization.py',
})
allowed.update(f'pip/{code}.lproj/{table}' for code in locales for table in tables)
changed = set(subprocess.check_output(['git', 'diff', '--name-only', '5d48a2f'], cwd=root, text=True).splitlines())
assert changed <= allowed, f'Unexpected upstream changes: {changed - allowed}'
# In particular, don't repeat the previous permission/menu regression.
baseline = subprocess.check_output(['git', 'show', '5d48a2f:pip/window.m'], cwd=root, text=True)
current = (root / 'pip/window.m').read_text()
start, end = '  if(is_airplay_session) goto end;', '  // Add camera menu'
normalize = lambda s: re.sub(r'L\((@"(?:[^"\\]|\\.)*")\)', r'\1', s)
assert normalize(current[current.index(start):current.index(end)]) == baseline[baseline.index(start):baseline.index(end)], 'Display/window enumeration or permission behavior changed'
print(f'PASS: six complete locales ({len(english)} keys), placeholders, resources, and upstream feature/permission parity')

# Identity is deliberately distinct from the original installed PiP.
import plistlib
info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
assert info['CFBundleIdentifier'] == 'org.pipmini.app'
assert info['CFBundleName'] == info['CFBundleDisplayName'] == 'PIPmini'
assert info['NSCameraUsageDescription'].startswith('PIPmini ')
assert info['CFBundleExecutable'] == 'PIPmini'
assert 'ADD_ITEM(L(@"Language…"), showLanguageSettings:' in (root / 'pip/main.m').read_text()
print('PASS: distinct PIPmini identity, named permission description, and direct Language menu item')
