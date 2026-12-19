import AppKit
import IOKit.ps

/// What Glim can notice about the Mac. Nothing here needs a permission prompt,
/// and nothing is recorded: battery, processor load and time since last input.
enum Senses {
    static var battery: (level: Int, charging: Bool)? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for src in list {
            guard let d = IOPSGetPowerSourceDescription(info, src)?.takeUnretainedValue() as? [String: Any], let cap = d[kIOPSCurrentCapacityKey] as? Int, let top = d[kIOPSMaxCapacityKey] as? Int, top > 0 else { continue }
            return (cap * 100 / top, d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue)
        }
        return nil
    }
    /// Test runs pretend someone's there, or at night he'd doze off before the test was done.
    private static let test = ProcessInfo.processInfo.environment["GLIM_TRACE"] != nil
    static var idleSeconds: Double {
        test ? 0 : [CGEventType.mouseMoved, .keyDown, .leftMouseDown, .scrollWheel].map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }.min() ?? 0
    }
    private static var last: (Double, Double)?
    static func cpuLoad() -> Double? {
        var info = host_cpu_load_info(), n = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let ok = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &n) } }
        guard ok == KERN_SUCCESS else { return nil }
        let t = info.cpu_ticks, busy = Double(t.0) + Double(t.1) + Double(t.3), all = busy + Double(t.2)
        defer { last = (busy, all) }
        guard let last, all > last.1 else { return nil }
        return (busy - last.0) / (all - last.1)
    }
}
