import XCTest
@testable import PatcherCore

final class PatcherCoreTests: XCTestCase {
    func testZPath() {
        let url = URL(fileURLWithPath: "/Users/test/Library/Application Support/Test/jadeite.exe")
        XCTAssertEqual(HSRPaths.zPath(url), #"Z:\Users\test\Library\Application Support\Test\jadeite.exe"#)
    }

    func testCrossOverEnvironmentParser() {
        let text = """
[EnvironmentVariables]
"WINED3DMETAL" = "1"
"WINEDXVK" = "0"
"CX_GRAPHICS_BACKEND" = "d3dmetal"
[Other]
"WINED3DMETAL" = "0"
"""
        let values = CrossOverConfig.environmentValues(from: text)
        XCTAssertEqual(values["WINED3DMETAL"], "1")
        XCTAssertEqual(values["WINEDXVK"], "0")
        XCTAssertEqual(values["CX_GRAPHICS_BACKEND"], "d3dmetal")
    }

    func testRegistryQueryParser() throws {
        let sample = """
HKEY_CURRENT_USER\\Software\\Cognosphere\\Star Rail
    GraphicsSettings_Model_h123456789    REG_BINARY    7B22465053223A33307D00
"""
        let parsed = RegistryGraphics.parseQuery(sample)
        XCTAssertEqual(parsed?.name, "GraphicsSettings_Model_h123456789")
        XCTAssertEqual(parsed?.hex, "7B22465053223A33307D00")
    }

    func testRegistryHexDecode() throws {
        let data = try RegistryGraphics.dataFromHex("7B22465053223A33307D00")
        XCTAssertEqual(String(decoding: data.dropLast(), as: UTF8.self), #"{"FPS":30}"#)
    }

    func testProcessTimeoutDoesNotHang() throws {
        let start = Date()
        XCTAssertThrowsError(try FileOps.run("/bin/sleep", ["5"], timeout: 0.15))
        XCTAssertLessThan(Date().timeIntervalSince(start), 2.0)
    }

    func testWineUserRegGraphicsParser() throws {
        let sample = #"""
WINE REGISTRY Version 2
;; All keys relative to \\Registry\\User\\S-1-5-21

[Software\\Cognosphere\\Star Rail] 1786580000
#time=1dc000000000000
"GraphicsSettings_Model_h123456789"=hex:7b,22,46,50,53,22,3a,33,30,2c,\
  22,45,6e,61,62,6c,65,56,53,79,6e,63,22,3a,66,61,6c,73,65,7d,00
"OtherValue"="ignored"
"""#
        let parsed = RegistryGraphics.parseWineUserReg(sample)
        XCTAssertEqual(parsed?.name, "GraphicsSettings_Model_h123456789")
        let data = try RegistryGraphics.dataFromWineHex(parsed!.hex)
        let jsonData = data.dropLast()
        let object = try JSONSerialization.jsonObject(with: Data(jsonData)) as? [String: Any]
        XCTAssertEqual(object?["FPS"] as? Int, 30)
    }

    func testDirectWineRegistryFPSReplace() throws {
        let sample = #"""
WINE REGISTRY Version 2
[Software\\Cognosphere\\Star Rail] 1786580000
"GraphicsSettings_Model_h1"=hex:7b,22,46,50,53,22,3a,33,30,7d,00
"KeepMe"="yes"
"""#
        let data = Data(#"{"FPS":120}"#.utf8) + Data([0])
        let lines = RegistryGraphics.wineHexLines(valueName: "GraphicsSettings_Model_h1", data: data, bytesPerLine: 4)
        let updated = RegistryGraphics.replacingWineValue(sample, valueName: "GraphicsSettings_Model_h1", replacementLines: lines)
        XCTAssertNotNil(updated)
        let parsed = RegistryGraphics.parseWineUserReg(updated!)
        let bytes = try RegistryGraphics.dataFromWineHex(parsed!.hex)
        let object = try JSONSerialization.jsonObject(with: Data(bytes.dropLast())) as? [String: Any]
        XCTAssertEqual(object?["FPS"] as? Int, 120)
        XCTAssertTrue(updated!.contains("\"KeepMe\"=\"yes\""))
    }

    func testLaunchRegistryCleanupPreservesGraphics() {
        let sample = #"""
WINE REGISTRY Version 2
[Software\\Cognosphere\\Star Rail] 1786580000
"MIHOYOSDK_WEBVIEW_RENDER_METHOD_h1573598267"="bad"
"HOYO_WEBVIEW_RENDER_METHOD_ABTEST_ABC"=hex:01,02,\\
  03,04
"GraphicsSettings_Model_h1"=hex:7b,22,46,50,53,22,3a,33,30,7d,00
[Software\\Other]
"HOYO_WEBVIEW_RENDER_METHOD_ABTEST_KEEP"="outside"
"""#
        let cleaned = RegistryGraphics.removeValuesFromWineUserReg(
            sample,
            exactNames: [HSRConstants.webViewValue],
            prefixes: [HSRConstants.abTestPrefix]
        )
        XCTAssertFalse(cleaned.contains("MIHOYOSDK_WEBVIEW_RENDER_METHOD_h1573598267"))
        XCTAssertFalse(cleaned.contains("HOYO_WEBVIEW_RENDER_METHOD_ABTEST_ABC"))
        XCTAssertTrue(cleaned.contains("GraphicsSettings_Model_h1"))
        XCTAssertTrue(cleaned.contains("HOYO_WEBVIEW_RENDER_METHOD_ABTEST_KEEP"))
    }

    func testManagedJadeiteManifest() {
        XCTAssertEqual(HSRConstants.jadeiteVersion, "4.1.0")
        XCTAssertEqual(HSRConstants.jadeiteFiles.count, 5)
        XCTAssertNotNil(HSRConstants.jadeiteFiles["jadeite.exe"])
        XCTAssertNotNil(HSRConstants.jadeiteFiles["game_payload.dll"])
        XCTAssertNotNil(HSRConstants.jadeiteFiles["launcher_payload.dll"])
        XCTAssertNotNil(HSRConstants.jadeiteFiles["LICENSE.txt"])
        XCTAssertNotNil(HSRConstants.jadeiteFiles["block_analytics.sh"])
    }

}
