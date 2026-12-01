import XCTest

final class LaunchRestoreTests: XCTestCase {

    private let manual = SafetySettings(lowBatteryThreshold: 30, onlyWhileCharging: false, pauseOnHighThermal: true)
    private let onPower = SafetySnapshot(battery: BatteryInfo(percent: 80, onAC: true), thermalSerious: false)
    private let flat = SafetySnapshot(battery: BatteryInfo(percent: 10, onAC: false), thermalSerious: false)

    private func action(wasOn: Bool, isOn: Bool, helper: Bool = true,
                        conditions: SafetySnapshot? = nil,
                        settings: SafetySettings? = nil) -> LaunchRestore.Action {
        LaunchRestore.action(wasOn: wasOn, isOn: isOn, helperUsable: helper,
                             conditions: conditions ?? onPower, settings: settings ?? manual)
    }

    /// The watchdog turned it off when the app quit: a relaunch brings it back.
    func testRestoresAfterWatchdogTurnedItOff() {
        XCTAssertEqual(action(wasOn: true, isOn: false), .enable)
    }

    /// Already on (e.g. set before the helper existed): re-claim through the
    /// helper so its watchdog is armed.
    func testReclaimsAnExistingOnStateThroughTheHelper() {
        XCTAssertEqual(action(wasOn: false, isOn: true), .enable)
        XCTAssertEqual(action(wasOn: true, isOn: true), .enable)
    }

    func testLeavesItOffWhenItWasOff() {
        XCTAssertEqual(action(wasOn: false, isOn: false), .none)
    }

    func testNothingWithoutTheHelper() {
        XCTAssertEqual(action(wasOn: true, isOn: false, helper: false), .none)
    }

    func testNothingInAutoMode() {
        var auto = manual
        auto.autoEnableWhenCharging = true
        XCTAssertEqual(action(wasOn: true, isOn: false, settings: auto), .none)
    }

    /// Relaunched mid power cut below the cutoff: wait for power, don't enable.
    func testBlockedRestoreWaitsForTheSafetyCheck() {
        XCTAssertEqual(action(wasOn: true, isOn: false, conditions: flat), .waitFor(.lowBattery(10)))
    }

    /// Already on but unsafe: the regular safety pass handles it.
    func testBlockedWhileOnLeavesItToTheSafetyPass() {
        XCTAssertEqual(action(wasOn: true, isOn: true, conditions: flat), .none)
    }
}
