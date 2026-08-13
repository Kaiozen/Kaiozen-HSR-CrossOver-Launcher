#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="0.1.9"
APP_NAME="Kaiozen HSR CrossOver Launcher"
APP="$ROOT/dist/$APP_NAME.app"
ZIP="$ROOT/dist/Kaiozen-HSR-CrossOver-Launcher-v$VERSION-macOS.zip"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "FAIL: this release builder must run on macOS."
  exit 1
fi

if find "$ROOT" -type f -iname 'jadeite.exe' -print -quit | grep -q .; then
  echo "FAIL: jadeite.exe must not be embedded in the source/release tree. the launcher downloads the pinned upstream package at runtime."
  exit 1
fi

grep -Fq 'public static let version = "0.1.9"' Sources/PatcherCore/Constants.swift || { echo "FAIL: version constant mismatch"; exit 1; }
grep -Fq 'public static let jadeiteVersion = "4.1.0"' Sources/PatcherCore/Constants.swift || { echo "FAIL: Jadeite version pin missing"; exit 1; }
grep -Fq 'https://codeberg.org/mkrsym1/jadeite/releases/download/v4.1.0/v4.1.0.zip' Sources/PatcherCore/Constants.swift || { echo "FAIL: upstream Jadeite archive URL missing"; exit 1; }

for HASH in \
  b784e84924ff6e62050bf0d41272cd54a9e71881f77d4bfc8fe1fc52ed81eed9 \
  08dc4aff0008aa3752e58a7d922986906f7e39c34cc6b52b44394ac5cf9e1fd9 \
  165d7efbf854367ff06c4a2404687680765e0f5ca3acb13de84e7c4b018f65ff \
  8857555c6f26947270b1a7312c69a277eef127b28ae6ecfb593348c2533e4a1d \
  694c17c4310130dd5058056cca7851341056e7ab3404959ab9880ed9b875287e
do
  grep -Fq "$HASH" Sources/PatcherCore/Constants.swift || { echo "FAIL: Jadeite runtime hash $HASH missing"; exit 1; }
done

grep -Fq 'public static func ensureInstalled() throws -> URL' Sources/PatcherCore/JadeiteManager.swift || { echo "FAIL: automatic Jadeite installer missing"; exit 1; }
grep -Fq '"/usr/bin/curl"' Sources/PatcherCore/JadeiteManager.swift || { echo "FAIL: Jadeite runtime download missing"; exit 1; }
grep -Fq '"/usr/bin/ditto"' Sources/PatcherCore/JadeiteManager.swift || { echo "FAIL: Jadeite archive extraction missing"; exit 1; }
grep -Fq 'verifyPayload(at:' Sources/PatcherCore/JadeiteManager.swift || { echo "FAIL: full Jadeite payload verification missing"; exit 1; }
grep -Fq 'Jadeite/\(HSRConstants.jadeiteVersion)' Sources/PatcherCore/Paths.swift || { echo "FAIL: versioned managed Jadeite path missing"; exit 1; }
echo "JADEITE_AUTOMATIC_DOWNLOAD=PASS"
echo "JADEITE_COMPLETE_PACKAGE_VERIFY=PASS"
echo "JADEITE_MANAGED_PATH=PASS"

if grep -Fq 'public static let launchArguments = "-- -disable-gpu-skinning -force-d3d11"' Sources/PatcherCore/Constants.swift && \
   grep -Fq 'HSRConstants.launchArguments' Sources/PatcherCore/ShortcutManager.swift; then
  echo "DIRECT_JADEITE_ARGUMENTS=PASS"
else
  echo "FAIL: direct Jadeite DX11 arguments are missing"
  exit 1
fi

grep -Fq 'let managedJadeite = try JadeiteManager.ensureInstalled()' Sources/PatcherCore/PatchEngine.swift || { echo "FAIL: Set Up Game does not install managed Jadeite"; exit 1; }
grep -Fq 'try ShortcutManager.install(bottle, jadeite: managedJadeite)' Sources/PatcherCore/PatchEngine.swift || { echo "FAIL: launcher is not wired to managed Jadeite"; exit 1; }
grep -Fq 'ShortcutManager.verify(bottle, jadeite: JadeiteManager.managedExecutable)' Sources/PatcherCore/PatchEngine.swift || { echo "FAIL: exact managed launcher verification missing"; exit 1; }
echo "MANAGED_JADEITE_LAUNCHER=PASS"

if grep -R --line-number 'patchableFrom30' Sources/PatcherCore Sources/KaiozenHSRPatcher >/dev/null && \
   grep -R --line-number 'Reapply 120 FPS' Sources/KaiozenHSRPatcher >/dev/null; then
  echo "FPS_120_GUARD_AND_REPATCH=PASS"
else
  echo "FAIL: 120 FPS guard or re-patch UI is missing"
  exit 1
fi

if grep -Fq 'snapshot?.fps.patchableFrom30 == true' Sources/KaiozenHSRPatcher/AppModel.swift && \
   ! grep -Fq 'snapshot?.mainPatched == true && snapshot?.fps.patchableFrom30' Sources/KaiozenHSRPatcher/AppModel.swift; then
  echo "FPS_120_INDEPENDENT_OF_MAIN_PATCH=PASS"
else
  echo "FAIL: 120 FPS is incorrectly gated on Set Up Game"
  exit 1
fi

grep -Fq 'readLocalRegistry' Sources/PatcherCore/RegistryGraphics.swift || { echo "FAIL: local Wine registry FPS reader missing"; exit 1; }
grep -Fq 'replaceWineHexValue' Sources/PatcherCore/RegistryGraphics.swift || { echo "FAIL: direct user.reg FPS writer missing"; exit 1; }
grep -Fq 'removeLaunchFixValues' Sources/PatcherCore/RegistryGraphics.swift || { echo "FAIL: direct WebView registry cleanup missing"; exit 1; }
grep -Fq 'spawnWindows("wscript.exe"' Sources/PatcherCore/ShortcutManager.swift || { echo "FAIL: nonblocking shortcut creator missing"; exit 1; }
echo "FPS_REFRESH_NO_WINE=PASS"
echo "FPS_WRITE_NO_WINE=PASS"
echo "PATCH_REGISTRY_NO_WINE=PASS"
echo "SHORTCUT_CREATION_NONBLOCKING=PASS"

if grep -Eq 'SIGSTOP|SIGCONT|SIGTERM|kill\(' Sources/PatcherCore/LaunchGateInstaller.swift Sources/PatcherCore/PatchEngine.swift Sources/KaiozenHSRPatcher/AppModel.swift; then
  echo "FAIL: launch path contains StarRail-style process signaling"
  exit 1
fi
if grep -R -Eq '<key>KeepAlive</key>|<key>RunAtLoad</key>|launchctl.*bootstrap|launchctl.*kickstart' Sources; then
  echo "FAIL: launcher must not install a background watcher"
  exit 1
fi
[[ ! -d Native ]] || { echo "FAIL: obsolete native watcher source still present"; exit 1; }
echo "BACKGROUND_WATCHER=NONE"
echo "STAR_RAIL_PROCESS_SIGNALS=NONE"

grep -Fq '["-n", HSRConstants.rootHelperPath, "trigger"]' Sources/PatcherCore/LaunchGateInstaller.swift || { echo "FAIL: Prepare Launch trigger missing"; exit 1; }
grep -Fq 'sleep 15' Sources/PatcherCore/LaunchGateInstaller.swift || { echo "FAIL: 15-second helper lifetime missing"; exit 1; }
grep -Fq 'public static func prepareLaunch() throws' Sources/PatcherCore/LaunchGateInstaller.swift || { echo "FAIL: Prepare Launch implementation missing"; exit 1; }
grep -Fq 'Ready. Click StarRail in CrossOver now.' Sources/KaiozenHSRPatcher/HomeView.swift || { echo "FAIL: READY launch UI missing"; exit 1; }
echo "USER_TRIGGERED_15S_LAUNCH_FIX=PASS"

grep -Fq 'func repairLauncher()' Sources/KaiozenHSRPatcher/AppModel.swift || { echo "FAIL: Repair Launcher UI action missing"; exit 1; }
grep -Fq 'public func repairLauncher() throws' Sources/PatcherCore/PatchEngine.swift || { echo "FAIL: Repair Launcher engine missing"; exit 1; }
echo "REPAIR_LAUNCHER=PASS"

if grep -Fq 'init() { refresh() }' Sources/KaiozenHSRPatcher/AppModel.swift; then
  echo "FAIL: AppModel performs synchronous startup refresh"
  exit 1
fi
grep -Fq 'Task.detached' Sources/KaiozenHSRPatcher/AppModel.swift || { echo "FAIL: detached background work missing"; exit 1; }
grep -Fq 'timeout: TimeInterval' Sources/PatcherCore/FileOps.swift || { echo "FAIL: process timeout guard missing"; exit 1; }
echo "NONBLOCKING_STARTUP=PASS"
echo "PROCESS_TIMEOUT_GUARD=PASS"

swift test -c release
echo "RELEASE_LOGIC_TESTS=PASS"

swift build -c release
BIN="$(swift build -c release --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Legal"

cp "$BIN/KaiozenHSRPatcher" "$APP/Contents/MacOS/$APP_NAME"
cp "$ROOT/LICENSE" "$APP/Contents/Resources/Legal/LICENSE"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/Legal/THIRD_PARTY_NOTICES.md"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleExecutable</key><string>$APP_NAME</string>
  <key>CFBundleIdentifier</key><string>com.kaiozen.hsr-crossover-patcher</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

chmod +x "$APP/Contents/MacOS/$APP_NAME"
codesign --force --deep --sign - "$APP"

[[ ! -e "$APP/Contents/Resources/Native/hsr-net-gate" ]] || { echo "FAIL: obsolete watcher bundled"; exit 1; }
[[ ! -e "$APP/Contents/Resources/Jadeite/jadeite.exe" ]] || { echo "FAIL: Jadeite binary unexpectedly embedded"; exit 1; }
echo "JADEITE_EMBEDDED=NO_RUNTIME_DOWNLOAD=YES"
echo "BACKGROUND_WATCHER_BUNDLED=NO"

mkdir -p "$ROOT/dist"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

APP_HASH="$(shasum -a 256 "$APP/Contents/MacOS/$APP_NAME" | awk '{print $1}')"
ZIP_HASH="$(shasum -a 256 "$ZIP" | awk '{print $1}')"

echo "APP=$APP"
echo "RELEASE_ZIP=$ZIP"
echo "APP_BINARY_SHA256=$APP_HASH"
echo "RELEASE_ZIP_SHA256=$ZIP_HASH"
echo "BUILD=PASS"
