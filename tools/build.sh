#!/bin/bash
# Compile translations into the package and build the .plasmoid file for the KDE Store.
set -euo pipefail
cd "$(dirname "$0")/.."
id=$(python3 -c 'import json; print(json.load(open("package/metadata.json"))["KPlugin"]["Id"])')
version=$(python3 -c 'import json; print(json.load(open("package/metadata.json"))["KPlugin"]["Version"])')
for po in po/*.po; do
    lang=$(basename "$po" .po)
    mkdir -p "package/contents/locale/$lang/LC_MESSAGES"
    python3 -I tools/po2mo.py "$po" "package/contents/locale/$lang/LC_MESSAGES/plasma_applet_$id.mo"
done
mkdir -p dist
out="dist/$id-$version.plasmoid"
rm -f "$out"
(cd package && zip -qr -X "../$out" metadata.json contents)
echo "$out"
