#!/bin/bash
# Isolate duplicate SwiftBridging and stale private ManifestAPI files on arm64 CLT.
set -eu
root="$(xcode-select -p)/usr"
include="$root/include/swift"
api="$root/lib/swift/pm/ManifestAPI/PackageDescription.swiftmodule"
interface=arm64-apple-macos.swiftinterface
test -f "$include/bridging.modulemap"
test -f "$include/module.modulemap"
test -f "$api/$interface"
export INBOX_TEMP="$(mktemp -d)"
trap 'rm -rf -- "$INBOX_TEMP"' EXIT
mkdir -p "$INBOX_TEMP/api/PackageDescription.swiftmodule"
cp "$api/$interface" "$INBOX_TEMP/api/PackageDescription.swiftmodule/"
echo '// Ignore the duplicate definition.' > "$INBOX_TEMP/empty"
cat > "$INBOX_TEMP/overlay.json" <<JSON
{"version":0,"case-sensitive":false,"roots":[{"type":"file","name":"$include/module.modulemap","external-contents":"$INBOX_TEMP/empty"}]}
JSON
export SWIFT_EXEC="$INBOX_TEMP/swiftc"
export SWIFT_EXEC_MANIFEST="$SWIFT_EXEC"
export INBOX_COMPILER="$(xcrun -f swiftc)"
export INBOX_SDK="$(xcrun --show-sdk-path)"
cat > "$SWIFT_EXEC" <<'WRAPPER'
#!/bin/bash
v="$INBOX_TEMP/overlay.json"
exec "$INBOX_COMPILER" -I "$INBOX_TEMP/api" -vfsoverlay "$v" -sdk "$INBOX_SDK" -Xcc -ivfsoverlay -Xcc "$v" "$@"
WRAPPER
chmod +x "$SWIFT_EXEC"
if [[ "$1" == swiftc ]]; then shift; "$SWIFT_EXEC" "$@"; else "$@"; fi
