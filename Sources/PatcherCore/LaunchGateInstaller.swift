import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// This launcher deliberately has no background watcher. The only privileged component is
// a narrow, fixed-purpose helper that reproduces the proven manual 15-second hosts
// block when the user presses Prepare Launch.
public enum LaunchGateInstaller {
    public static func install(_ bottle: HSRBottle) throws {
        _ = bottle
        removeLegacyWatcherArtifacts()
        try installRootHelper()
        try verifyRootHelper()
    }

    public static func status(_ bottle: HSRBottle) -> Bool {
        _ = bottle
        return FileManager.default.fileExists(atPath: HSRConstants.rootHelperPath)
    }

    public static func prepareLaunch() throws {
        if FileManager.default.fileExists(atPath: HSRConstants.networkMarker) {
            return
        }

        // The helper itself owns the 15-second lifetime. Do not wait for the helper
        // process to exit. Wait only until it proves the block is already active.
        _ = try FileOps.spawn(
            "/usr/bin/sudo",
            ["-n", HSRConstants.rootHelperPath, "trigger"]
        )

        var active = false
        for _ in 0..<300 {
            if FileManager.default.fileExists(atPath: HSRConstants.networkMarker) {
                active = true
                break
            }
            Thread.sleep(forTimeInterval: 0.02)
        }
        guard active else {
            throw PatcherFailure("The launch helper did not start. Run Set Up Game again, then try Prepare Launch.")
        }
    }

    public static func remove() throws {
        let script = HSRPaths.supportRoot.appendingPathComponent("remove-root-helper.command")
        let body = """
#!/bin/zsh
set -euo pipefail
rm -f \(FileOps.shellQuote(HSRConstants.sudoersPath)) /etc/sudoers.d/kaiozen-hsr-netfix
rm -f \(FileOps.shellQuote(HSRConstants.rootHelperPath)) /usr/local/libexec/kaiozen-hsr-netfix
TMP="$(mktemp /tmp/kaiozen-hsr-hosts.XXXXXX)"
awk -v tag=\(FileOps.shellQuote(HSRConstants.hostsTag)) 'index($0, tag) == 0' /etc/hosts > "$TMP"
cat "$TMP" > /etc/hosts
rm -f "$TMP" \(FileOps.shellQuote(HSRConstants.networkMarker))
rmdir /tmp/kaiozen-hsr-netfix.lock 2>/dev/null || true
"""

        try FileOps.atomicWrite(body, to: script)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
        try Privilege.runScriptAsAdministrator(script)
        try? FileManager.default.removeItem(at: script)

        // Clean up all obsolete watcher artifacts from v0.1.4-v0.1.7 if present.
        _ = try? FileOps.run("/bin/launchctl", ["bootout", "gui/\(currentUID())/com.kaiozen.hsr-net-gate"])
        try? FileManager.default.removeItem(at: HSRPaths.home.appendingPathComponent("Library/LaunchAgents/com.kaiozen.hsr-net-gate.plist"))
        try? FileManager.default.removeItem(at: HSRPaths.supportRoot.appendingPathComponent("LaunchGate"))
    }

    private static func installRootHelper() throws {
        let username = NSUserName()
        let installer = HSRPaths.supportRoot.appendingPathComponent("install-root-helper.command")
        let helperTemp = HSRPaths.supportRoot.appendingPathComponent("kaiozen-hsr-netfix-triggered")

        let helper = """
#!/bin/zsh
set -euo pipefail
ACTION="${1:-}"
HOST=\(FileOps.shellQuote(HSRConstants.launchHost))
TAG=\(FileOps.shellQuote(HSRConstants.hostsTag))
MARKER=\(FileOps.shellQuote(HSRConstants.networkMarker))
LOCK='/tmp/kaiozen-hsr-netfix.lock'
HOSTS='/etc/hosts'

case "$ACTION" in
    on|off|trigger) ;;
    *) echo "usage: kaiozen-hsr-netfix-triggered on|off|trigger" >&2; exit 2 ;;
esac

clean_tag() {
    TMP="$(mktemp /tmp/kaiozen-hsr-hosts.XXXXXX)"
    awk -v tag="$TAG" 'index($0, tag) == 0' "$HOSTS" > "$TMP"
    cat "$TMP" > "$HOSTS"
    rm -f "$TMP"
}

if [[ "$ACTION" == "off" ]]; then
    clean_tag
    rm -f "$MARKER"
    exit 0
fi

if ! mkdir "$LOCK" 2>/dev/null; then
    [[ -f "$MARKER" ]] && exit 0
    exit 75
fi

cleanup_lock() {
    rmdir "$LOCK" 2>/dev/null || true
}
trap cleanup_lock EXIT INT TERM

clean_tag
printf '\n127.0.0.1 %s %s\n' "$HOST" "$TAG" >> "$HOSTS"
: > "$MARKER"

if [[ "$ACTION" == "trigger" ]]; then
    sleep 15
    clean_tag
    rm -f "$MARKER"
fi
"""

        try FileOps.atomicWrite(helper, to: helperTemp)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helperTemp.path)

        let sudoers = "\(username) ALL=(root) NOPASSWD: \(HSRConstants.rootHelperPath) *\n"
        let body = """
#!/bin/zsh
set -euo pipefail
mkdir -p /usr/local/libexec
rm -f /usr/local/libexec/kaiozen-hsr-netfix /etc/sudoers.d/kaiozen-hsr-netfix
cp \(FileOps.shellQuote(helperTemp.path)) \(FileOps.shellQuote(HSRConstants.rootHelperPath))
chown root:wheel \(FileOps.shellQuote(HSRConstants.rootHelperPath))
chmod 755 \(FileOps.shellQuote(HSRConstants.rootHelperPath))
printf %s \(FileOps.shellQuote(sudoers)) > \(FileOps.shellQuote(HSRConstants.sudoersPath))
chown root:wheel \(FileOps.shellQuote(HSRConstants.sudoersPath))
chmod 440 \(FileOps.shellQuote(HSRConstants.sudoersPath))
/usr/sbin/visudo -cf \(FileOps.shellQuote(HSRConstants.sudoersPath))
"""

        try FileOps.atomicWrite(body, to: installer)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installer.path)
        try Privilege.runScriptAsAdministrator(installer)
        try? FileManager.default.removeItem(at: installer)
        try? FileManager.default.removeItem(at: helperTemp)
    }

    private static func verifyRootHelper() throws {
        try? FileManager.default.removeItem(atPath: HSRConstants.networkMarker)

        let on = try FileOps.run("/usr/bin/sudo", ["-n", HSRConstants.rootHelperPath, "on"])
        guard on.0 == 0 else {
            throw PatcherFailure("The launch helper was installed, but its test failed. \(on.2)")
        }
        guard FileManager.default.fileExists(atPath: HSRConstants.networkMarker) else {
            throw PatcherFailure("The launch helper was installed, but its test did not turn on correctly.")
        }

        let off = try FileOps.run("/usr/bin/sudo", ["-n", HSRConstants.rootHelperPath, "off"])
        guard off.0 == 0, !FileManager.default.fileExists(atPath: HSRConstants.networkMarker) else {
            throw PatcherFailure("The launch helper passed its first test, but cleanup failed. \(off.2)")
        }
    }


    private static func removeLegacyWatcherArtifacts() {
        _ = try? FileOps.run("/bin/launchctl", ["bootout", "gui/\(currentUID())/com.kaiozen.hsr-net-gate"])
        try? FileManager.default.removeItem(at: HSRPaths.home.appendingPathComponent("Library/LaunchAgents/com.kaiozen.hsr-net-gate.plist"))
        try? FileManager.default.removeItem(at: HSRPaths.supportRoot.appendingPathComponent("LaunchGate"))
    }

    private static func currentUID() -> String {
        if let result = try? FileOps.run("/usr/bin/id", ["-u"]), result.0 == 0 {
            return result.1.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return String(getuid())
    }
}
