#!/bin/sh
# Takes the App Store screenshots on the simulators for the required display sizes:
# iPhone 6.9" (1320 × 2868) and iPad 13" (2064 × 2752).
#
# Usage: AppStore/take-screenshots.sh ["iPhone simulator name"] ["iPad simulator name"]
set -eu

cd "$(dirname "$0")/.."

IPHONE="${1:-iPhone 17 Pro Max}"
IPAD="${2:-iPad Pro 13-inch (M5)}"

take() {
	device="$1"
	folder="$2"
	udid=$(xcrun simctl list devices available | grep -F "$device (" | tail -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')

	if [ -z "$udid" ]; then
		echo "Simulator not found: $device" >&2
		exit 1
	fi

	xcrun simctl boot "$udid" 2>/dev/null || true
	xcrun simctl bootstatus "$udid" >/dev/null
	xcrun simctl status_bar "$udid" override \
		--time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
		--cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100

	rm -rf "AppStore/screenshots/$folder"
	TEST_RUNNER_SCREENSHOT_DIR="$PWD/AppStore/screenshots/$folder" xcodebuild test \
		-project FlipStats.xcodeproj -scheme FlipStats \
		-destination "id=$udid" \
		-only-testing:FlipStatsUITests/ScreenshotUITests \
		-quiet

	xcrun simctl status_bar "$udid" clear
	echo "Screenshots for $device: AppStore/screenshots/$folder"
}

take "$IPHONE" iphone
take "$IPAD" ipad
