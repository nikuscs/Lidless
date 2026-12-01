import Foundation
import IOKit.ps

/// Reads battery level + power source by parsing `pmset -g batt`.
struct BatteryMonitor {
    func read() -> BatteryInfo {
        let out = Shell.capture("/usr/bin/pmset", ["-g", "batt"]) ?? ""
        return BatteryParsers.parse(pmsetBatt: out)
    }
}

/// Calls `handler` on the main run loop whenever the power source changes
/// (plugged in, unplugged, battery level step), via IOPowerSources. Complements
/// the 30-second poll so a brief wake when power returns isn't missed.
final class PowerSourceObserver {
    private let handler: () -> Void
    private var source: CFRunLoopSource?

    init(_ handler: @escaping () -> Void) {
        self.handler = handler
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerSourceObserver>.fromOpaque(context).takeUnretainedValue().handler()
        }, context)?.takeRetainedValue() else { return }
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    deinit {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
    }
}
