set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "${NOTARY_PROFILE:-}" ] && [ -z "${SIGN_IDENTITY:-}" ]; then
    echo "NOTARY_PROFILE requires a Developer ID Application signing identity." >&2
    exit 1
fi

notarize() {
    local result="$work/notary.plist"
    xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait --output-format plist > "$result"
    if [ "$(plutil -extract status raw "$result")" != Accepted ]; then
        plutil -p "$result" >&2
        exit 1
    fi
    xcrun stapler staple "$2"
    xcrun stapler validate "$2"
}

mkdir -p .build dist
work=$(mktemp -d "$PWD/.build/steady.XXXXXXXX")
trap 'rm -r "$work"' EXIT
app="$work/volume/Steady.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Packaging/Info.plist "$app/Contents/"
cp -R Packaging/*.lproj Packaging/Steady.icns "$app/Contents/Resources/"
for arch in arm64 x86_64; do
    swift build -c release --product Steady --triple "$arch-apple-macosx13.0" -Xswiftc -Osize -Xswiftc -warnings-as-errors
done
exe="$app/Contents/MacOS/Steady"
lipo -create .build/{arm64,x86_64}-apple-macosx/release/Steady -output "$exe"
strip -x "$exe"
if [ -n "${SIGN_IDENTITY:-}" ]; then
    codesign --force --timestamp --sign "$SIGN_IDENTITY" --options runtime "$app"
else
    codesign --force --sign - --options runtime "$app"
fi
if [ -n "${NOTARY_PROFILE:-}" ]; then
    ditto -c -k --keepParent "$app" "$work/submission.zip"
    notarize "$work/submission.zip" "$app"
    spctl --assess --type execute "$app"
fi
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$work/Steady.zip"
swift -swift-version 6 Packaging/Installer.swift "$work"
for lang in en zh; do
    dmg="$work/Steady.dmg"
    if [ "$lang" = zh ]; then dmg="$work/Steady-zh.dmg"; fi
    uv tool run --python '>=3.11' --from dmgbuild==2.0.0 dmgbuild -s Packaging/dmg.py \
        -D app="$app" -D background="$work/$lang.png" Steady "$dmg"
    if [ -n "${SIGN_IDENTITY:-}" ]; then
        codesign --force --timestamp --sign "$SIGN_IDENTITY" "$dmg"
    fi
    if [ -n "${NOTARY_PROFILE:-}" ]; then
        notarize "$dmg" "$dmg"
        spctl --assess --type open --context context:primary-signature "$dmg"
    fi
    hdiutil verify -quiet "$dmg"
done
mv "$work/Steady.dmg" "$work/Steady-zh.dmg" "$work/Steady.zip" dist/
cd dist
shasum -a 256 Steady.dmg Steady-zh.dmg Steady.zip > SHA256SUMS
