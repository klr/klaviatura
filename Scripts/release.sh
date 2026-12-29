#!/bin/bash
# Builds a disk image that opens on any Mac: signed with Developer ID and notarized by Apple.
#
#   Scripts/release.sh 0.1.0            makes build/Release/Klaviatura-0.1.0.dmg
#   Scripts/release.sh 0.1.0 --draft    also adds it to a draft release on GitHub
#
# See "Releasing" in README.md for the one-time setup.
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-}
option=${2:-}
profile=klaviatura
output=build/Release
work=$output/work
dmg=$output/Klaviatura-$version.dmg

step() { echo "==> $*"; }
fail() { echo "error: $*" >&2; exit 1; }

# Sends a file to Apple and waits for the verdict.
notarize() {
    local result
    result=$(xcrun notarytool submit "$1" --keychain-profile "$profile" --wait --output-format json) || true
    if [[ $(plutil -extract status raw -o - - <<< "$result") != Accepted ]]; then
        echo "$result" >&2
        xcrun notarytool log "$(plutil -extract id raw -o - - <<< "$result")" \
            --keychain-profile "$profile" >&2 || true
        fail "Apple did not accept $1"
    fi
}

# Check everything that can go wrong before spending time on a build.

[[ $version =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || fail "give a version, for example: Scripts/release.sh 0.1.0"
[[ -z $option || $option == --draft ]] || fail "unknown option: $option"

team=$(awk '/DEVELOPMENT_TEAM/ { gsub(/;/, ""); print $3; exit }' Klaviatura.xcodeproj/project.pbxproj)
identity=$(security find-identity -v -p codesigning |
    awk -v team="($team)" '/"Developer ID Application:/ && index($0, team) && !found { print $2; found = 1 }')
[[ -n $identity ]] || fail "no Developer ID Application certificate for team $team in the keychain"
xcrun notarytool history --keychain-profile "$profile" > /dev/null ||
    fail "notarytool could not sign in with the keychain profile \"$profile\""

if [[ $option == --draft ]]; then
    [[ -z $(git status --porcelain) ]] || fail "commit your changes first"
    git fetch --quiet origin main
    git merge-base --is-ancestor HEAD origin/main || fail "push your commits to main first"
    ! gh release view "v$version" > /dev/null 2>&1 || fail "release v$version already exists"
fi

step "Building Klaviatura $version"
rm -rf "$work"
mkdir -p "$work/dmg"
# Xcode adds a debugging entitlement and skips the timestamp unless told otherwise. Apple turns
# both down.
xcodebuild -project Klaviatura.xcodeproj -scheme Klaviatura -configuration Release \
    -derivedDataPath "$work/DerivedData" -destination 'generic/platform=macOS' -quiet \
    MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$(git rev-list --count HEAD)" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Developer ID Application" \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO OTHER_CODE_SIGN_FLAGS=--timestamp \
    build
app=$work/DerivedData/Build/Products/Release/Klaviatura.app
codesign --verify --deep --strict "$app"

# Attach Apple's approval to the app and to the disk image, so both open without a connection too.
step "Waiting for Apple to notarize the app, usually a few minutes"
ditto -c -k --keepParent "$app" "$work/Klaviatura.zip"
notarize "$work/Klaviatura.zip"
xcrun stapler staple -q "$app"

step "Making the disk image"
ditto "$app" "$work/dmg/Klaviatura.app"
ln -s /Applications "$work/dmg/Applications"
hdiutil create -quiet -ov -volname Klaviatura -srcfolder "$work/dmg" -format ULFO "$dmg"
codesign --sign "$identity" --timestamp "$dmg"

step "Waiting for Apple to notarize the disk image"
notarize "$dmg"
xcrun stapler staple -q "$dmg"

step "Checking that macOS would open it"
spctl --assess --type open --context context:primary-signature --verbose "$dmg"
spctl --assess --type execute --verbose "$app"

if [[ $option == --draft ]]; then
    step "Creating a draft release on GitHub"
    gh release create "v$version" "$dmg" --draft --title "Klaviatura $version" --generate-notes \
        --target "$(git rev-parse HEAD)"
fi
step "Done: $dmg"
