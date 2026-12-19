#!/usr/bin/env bash
# Verifica il bundle release prima di conservarlo come artefatto della CI.
set -euo pipefail

bundletool=$1
bundle=$2
pacchetto=$3
codice=$4
versione=$5
temporanea=$(mktemp -d)
trap 'rm -rf "$temporanea"' EXIT

export LC_ALL=C
jarsigner -verify "$bundle" > "$temporanea/firma.txt"
grep -Fxq 'jar verified.' "$temporanea/firma.txt"
if grep -Fiq 'unsigned entries' "$temporanea/firma.txt"; then
  echo 'Il bundle contiene file senza firma.' >&2
  exit 1
fi
keytool -printcert -jarfile "$bundle" | awk '/SHA256:/{print "Certificato di caricamento " $0}'

java -jar "$bundletool" validate --bundle="$bundle"
java -jar "$bundletool" dump config --bundle="$bundle" > "$temporanea/config.txt"
grep -Fq PAGE_ALIGNMENT_16K "$temporanea/config.txt"
java -jar "$bundletool" dump manifest --bundle="$bundle" > "$temporanea/manifest.xml"

python3 - "$temporanea" "$bundle" "$pacchetto" "$codice" "$versione" <<'PYTHON'
import pathlib
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile

directory, bundle, package, code, version = sys.argv[1:]
manifest = ET.parse(pathlib.Path(directory, "manifest.xml")).getroot()
android = "{http://schemas.android.com/apk/res/android}"
sdk = manifest.find("uses-sdk")
application = manifest.find("application")
checks = {
    "package": (manifest.get("package"), package),
    "versionCode": (manifest.get(android + "versionCode"), code),
    "versionName": (manifest.get(android + "versionName"), version),
    "targetSdkVersion": (sdk.get(android + "targetSdkVersion"), "36"),
    "minSdkVersion": (sdk.get(android + "minSdkVersion"), "24"),
}
for name, (actual, expected) in checks.items():
    if actual != expected:
        sys.exit(f"{name}: atteso {expected}, trovato {actual}")
    print(f"{name} = {actual}")
if application.get(android + "debuggable") not in (None, "false"):
    sys.exit("Il bundle abilita il debug Android.")

with zipfile.ZipFile(bundle) as archive:
    libraries = [name for name in archive.namelist() if "/lib/" in name and name.endswith(".so")]
    abis = {name.split("/")[-2] for name in libraries}
    if "arm64-v8a" not in abis:
        sys.exit("Mancano le librerie ARM64.")
    library = pathlib.Path(directory, "library.so")
    for name in libraries:
        if name.split("/")[-2] not in {"arm64-v8a", "x86_64"}:
            continue
        library.write_bytes(archive.read(name))
        headers = subprocess.check_output(["readelf", "-lW", library], text=True)
        alignments = [int(line.split()[-1], 16) for line in headers.splitlines() if line.strip().startswith("LOAD ")]
        if not alignments or min(alignments) < 16384:
            sys.exit(f"Segmenti ELF non allineati a 16 KB: {name}")
    print("ABI:", ", ".join(sorted(abis)))
    print("Allineamento a 16 KB verificato per il bundle e le librerie a 64 bit.")
print("Permessi:", ", ".join(p.get(android + "name") for p in manifest.findall("uses-permission")))
PYTHON
