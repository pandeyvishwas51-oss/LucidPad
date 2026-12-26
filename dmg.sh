#!/bin/sh
# Packs LucidPad.app into dist/LucidPad.dmg, the file people download. APP=some/LucidPad.app ./dmg.sh packs another copy.
set -e
cd "$(dirname "$0")"; APP="${APP:-LucidPad.app}"; codesign --verify --strict "$APP"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p "$T/LucidPad" dist; ditto "$APP" "$T/LucidPad/LucidPad.app"; ln -s /Applications "$T/LucidPad/Applications"
hdiutil create -volname LucidPad -srcfolder "$T/LucidPad" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov -quiet dist/LucidPad.dmg
hdiutil verify -quiet dist/LucidPad.dmg; echo "Made $PWD/dist/LucidPad.dmg, $(du -h dist/LucidPad.dmg | cut -f1 | tr -d ' ')"
