import Foundation
import XCTest

@testable import oh_my_flutter

final class AppleDeviceSpecsHandlerTests: XCTestCase {
  private let handler = AppleDeviceSpecsHandler()

  func testWhenReadingModelItShouldReturnTheMachineIdentifier() throws {
    let model = try XCTUnwrap(handler.getModel())
    #if os(macOS)
      XCTAssertFalse(["arm64", "x86_64", ""].contains(model))
    #else
      var system = utsname()
      XCTAssertEqual(uname(&system), 0)
      let identifier = withUnsafeBytes(of: system.machine) {
        String(decoding: $0.prefix(while: { $0 != 0 }), as: UTF8.self)
      }
      XCTAssertEqual(model, identifier)
    #endif
  }

  func testWhenReadingMemoryItShouldReturnPhysicalBytes() {
    XCTAssertEqual(handler.getPhysicalMemoryBytes(), Int64(ProcessInfo.processInfo.physicalMemory))
  }

  func testWhenReadingProcessorsItShouldReturnLogicalCount() {
    XCTAssertEqual(handler.getProcessorCount(), Int64(ProcessInfo.processInfo.processorCount))
  }

  func testWhenFrequencyIsUnavailableItShouldReturnNil() {
    XCTAssertNil(handler.getMaxCpuFrequencyMHz())
  }
}
