#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo 'Checking all Swift source files for syntax errors...'
swiftc -frontend -parse CleanUp/App/*.swift CleanUp/Core/*.swift CleanUp/DesignSystem/*.swift CleanUp/Features/*.swift CleanUpTests/*.swift CleanUpUITests/*.swift
echo 'Compiling and executing pure Swift selection engine smoke tests...'
temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT
swiftc CleanUp/Core/SelectionEngine.swift CleanUp/Core/MediaRules.swift CleanUpTests/SelectionSmoke.swift -o "$temp_dir/SelectionSmoke"
"$temp_dir/SelectionSmoke"
if command -v plutil >/dev/null; then
    echo 'Checking Xcode project file syntax...'
    plutil -lint -- CleanUp.xcodeproj/project.pbxproj
fi
python3 - <<'PY'
import plistlib
from pathlib import Path
import xml.etree.ElementTree as ET
with Path('CleanUp/Resources/PrivacyInfo.xcprivacy').open('rb') as f: plistlib.load(f)
with Path('CleanUp.xcodeproj/xcshareddata/xcschemes/CleanUp.xcscheme').open('rb') as f:
    scheme = ET.parse(f)
    assert len(scheme.findall('.//TestableReference')) == 2
print('Privacy manifest and Xcode scheme: OK')
PY
