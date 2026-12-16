#!/bin/bash
set -eu
cd "$(dirname "$0")"
version="$(xcrun --sdk iphoneos --show-sdk-version)"
if [ "$version" != "18.5" ]; then
    echo "Выбран SDK $version. Для SDK 18.5 укажите Xcode 16.4 через DEVELOPER_DIR."
    exit 1
fi
xcodebuild -project MathClub.xcodeproj -scheme MathClub -configuration Release \
  -sdk iphoneos18.5 -destination 'generic/platform=iOS' -derivedDataPath "$PWD/Build" \
  CODE_SIGNING_ALLOWED=NO IPHONEOS_DEPLOYMENT_TARGET=12.0 build
app="$PWD/Build/Build/Products/Release-iphoneos/MathClub.app"
xcrun vtool -show-build "$app/MathClub"
echo "Проверяю фактические minos и sdk в Mach-O"
xcrun vtool -show-build "$app/MathClub" | grep -Eq 'minos +12\.0(\.0)?$'
xcrun vtool -show-build "$app/MathClub" | grep -Eq 'sdk +18\.5(\.0)?$'
echo "SDK и минимальная версия в неподписанной сборке подтверждены."
