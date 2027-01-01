# bash parts.sh [device]: gathers what Taps.xcodeproj puts in the app and its widget, into parts/. Plain stand-ins take the place of
# the private pictures; for a real iPhone ("device") onefile.py puts the real ones in after the build.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p parts/web parts/setup parts/icons parts/art
cp ../app/index.html ../app/setup.html ../app/home.html parts/web/; cp ../app/Info.plist parts/
if [ "${1:-}" = device ]; then echo '{}' > parts/layout.json; touch parts/icons/none parts/setup/none parts/art/none; exit; fi
plutil -remove CFBundleSupportedPlatforms parts/Info.plist # Xcode won't put a simulator's widget in an app that says it is for iPhones
python3 ../app/ashell/test/colours.py parts/web/art; python3 ../app/test/setup.py parts/setup parts; cp -R parts/web/art/. parts/art/
