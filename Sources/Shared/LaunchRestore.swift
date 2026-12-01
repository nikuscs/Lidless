import Foundation

/// Manual mode, at launch: what to do about keep-awake the app left on.
///
/// Two cases end the same way. The flag may be off although keep-awake was on
/// when the app last ran — the helper's watchdog switched it off when the app
/// quit, crashed, or the Mac restarted. Or the flag may still be on, but set by
/// a helper instance (or the password fallback) that never armed the watchdog.
/// Either way, writing "on" through the helper puts the flag back and makes this
/// helper own it, watchdog included.
public enum LaunchRestore {
    public enum Action: Equatable {
        case none
        /// Write keep-awake on through the helper.
        case enable
        /// Blocked by a safety check: wait for it to clear (see `SafetyResume`).
        case waitFor(SafetyReason)
    }

    public static func action(wasOn: Bool,
                              isOn: Bool,
                              helperUsable: Bool,
                              conditions: SafetySnapshot,
                              settings: SafetySettings) -> Action {
        // Auto mode re-activates by itself; without the helper a write would
        // mean a password prompt nobody asked for at launch.
        guard !settings.autoEnableWhenCharging, helperUsable, wasOn || isOn else { return .none }
        if let reason = SafetyEvaluator.reasonToDisable(battery: conditions.battery,
                                                        thermalSerious: conditions.thermalSerious,
                                                        settings: settings) {
            // Already on: the regular safety pass turns it off and records the pause.
            return isOn ? .none : .waitFor(reason)
        }
        return .enable
    }
}
