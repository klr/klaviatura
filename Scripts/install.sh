#!/bin/bash
# Builds Klaviatura, puts it in /Applications and opens it.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodebuild -project Klaviatura.xcodeproj -scheme Klaviatura -configuration Release \
    -derivedDataPath build/DerivedData -destination 'generic/platform=macOS' -quiet build

pkill -x Klaviatura || true
rm -rf /Applications/Klaviatura.app
ditto build/DerivedData/Build/Products/Release/Klaviatura.app /Applications/Klaviatura.app
open /Applications/Klaviatura.app
