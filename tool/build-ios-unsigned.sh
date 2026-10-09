#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo 'An iPhone app must be compiled on macOS with Xcode. Run the GitHub Build iPhone demo workflow.' >&2
  exit 1
fi

project_directory="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_directory"

flutter --version
xcodebuild -version

# Generate the standard iOS runner on the Mac builder. The existing Dart app
# and dependency declarations are retained by Flutter create's default mode.
flutter create --platforms=ios --project-name=ub_transit_app --org=mn.ubtransit .
/usr/libexec/PlistBuddy -c 'Set :CFBundleDisplayName UB Transit' ios/Runner/Info.plist
flutter pub get

# A native release build uses AOT, so the demo does not need a JIT debugger.
# Device provisioning is performed locally by the owner after download.
flutter build ios --release --no-codesign

app_directory="$project_directory/build/ios/iphoneos/Runner.app"
if [[ ! -d "$app_directory" ]]; then
  echo 'Flutter did not produce Runner.app.' >&2
  exit 1
fi

output_directory="$project_directory/build/ios-demo"
mkdir -p "$output_directory/Payload"
ditto "$app_directory" "$output_directory/Payload/Runner.app"
cd "$output_directory"
zip -qry UB-Transit-unsigned.ipa Payload
echo 'Native iPhone IPA is ready. It still needs signing before installation.'
