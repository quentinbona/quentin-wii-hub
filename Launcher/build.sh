#!/bin/zsh
set -eu
cd "${0:A:h:h}"
app="Wii Hub.app/Contents"
mkdir -p "$app"/{MacOS,Resources}
icons=$(mktemp -d)/Hub.iconset
mkdir "$icons"
swift -module-cache-path "$TMPDIR/WiiHubModules" Launcher/Icon.swift "$icons"
python3 - "$icons" "$app/Resources/Hub.icns" <<'PYICON'
import sys,struct,pathlib
def chunk(code,b): return code.encode()+struct.pack('>I',8+len(b))+b
out=b''
for n,tags in [(16,['icp4','ic11']),(32,['icp5','ic12']),(128,['ic07','ic13']),(256,['ic08','ic14']),(512,['ic09','ic10'])]:
 for tag,suffix in zip(tags,['','@2x']):
  out+=chunk(tag,(pathlib.Path(sys.argv[1])/f'icon_{n}x{n}{suffix}.png').read_bytes())
pathlib.Path(sys.argv[2]).write_bytes(chunk('icns',out))
PYICON
cp Launcher/{hub,configure,verify}.py "$app/Resources/"
cp Launcher/Info.plist "$app/"
swiftc -target arm64-apple-macos14.0 -swift-version 5 -module-cache-path "$TMPDIR/WiiHubModules" -parse-as-library Launcher/Hub.swift -o "$app/MacOS/WiiHub"
codesign --force --sign - 'Wii Hub.app'
