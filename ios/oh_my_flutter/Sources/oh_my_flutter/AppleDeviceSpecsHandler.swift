import Darwin
import Foundation

final class AppleDeviceSpecsHandler: DeviceSpecsHostApi {
  func getModel() -> String? {
    #if os(macOS)
      var size = 0
      guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 1 else { return nil }
      var bytes = [UInt8](repeating: 0, count: size)
      guard sysctlbyname("hw.model", &bytes, &size, nil, 0) == 0 else { return nil }
      return String(decoding: bytes.prefix(while: { $0 != 0 }), as: UTF8.self)
    #else
      var system = utsname()
      guard uname(&system) == 0 else { return nil }
      return withUnsafeBytes(of: system.machine) { bytes in
        String(decoding: bytes.prefix(while: { $0 != 0 }), as: UTF8.self)
      }
    #endif
  }

  func getPhysicalMemoryBytes() -> Int64? {
    Int64(exactly: ProcessInfo.processInfo.physicalMemory)
  }

  func getProcessorCount() -> Int64? {
    Int64(ProcessInfo.processInfo.processorCount)
  }

  func getMaxCpuFrequencyMHz() -> Int64? {
    nil
  }
}
