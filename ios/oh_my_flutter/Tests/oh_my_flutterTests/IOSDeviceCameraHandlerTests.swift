import AVFoundation
import XCTest
@testable import oh_my_flutter

final class IOSDeviceCameraHandlerTests: XCTestCase {
  private let handler = IOSDeviceCameraHandler()

  override func setUp() {
    handler.usageDescription = { "Take a picture" }
  }

  func testWhenAuthorizedItShouldGrantAccess() throws {
    handler.authorization = { .authorized }
    XCTAssertEqual(try handler.checkPermission(), .granted)
  }

  func testWhenRestrictedItShouldReportRestriction() throws {
    handler.authorization = { .restricted }
    XCTAssertEqual(try handler.checkPermission(), .restricted)
  }

  func testWhenDeniedItShouldRequireSettings() throws {
    handler.authorization = { .denied }
    XCTAssertEqual(try handler.checkPermission(), .deniedForever)
  }

  func testWhenUndeterminedItShouldAllowRequest() throws {
    handler.authorization = { .notDetermined }
    XCTAssertEqual(try handler.checkPermission(), .notDetermined)
  }

  func testWhenUnconfiguredItShouldFailBeforePrompting() {
    handler.usageDescription = { nil }
    XCTAssertThrowsError(try handler.checkPermission()) { error in
      XCTAssertEqual((error as? DeviceCameraPigeonError)?.code, "configurationMissing")
    }
  }

  func testWhenRequestIsDeniedItShouldReturnFinalStatus() async throws {
    handler.authorization = { .notDetermined }
    handler.requestAccess = { [handler] reply in
      handler.authorization = { .denied }
      reply(false)
    }
    let result = try await withCheckedThrowingContinuation { continuation in
      handler.requestPermission { continuation.resume(with: $0) }
    }
    XCTAssertEqual(result, .deniedForever)
  }

  func testWhenSettingsCannotOpenItShouldReturnFalse() {
    handler.openSettings = { $0(false) }
    handler.openCameraSettings { result in
      XCTAssertEqual(try? result.get(), false)
    }
  }

  func testWhenFrontIsRequestedItShouldCheckTheFrontCamera() {
    handler.cameraAvailable = { $0 == .front }
    XCTAssertTrue(handler.isAvailable(front: true))
  }

  func testWhenBackIsRequestedItShouldCheckTheRearCamera() {
    handler.cameraAvailable = { $0 == .rear }
    XCTAssertTrue(handler.isAvailable(front: false))
  }

  #if targetEnvironment(simulator)
  func testWhenRunningInSimulatorItShouldReportUnavailable() {
    XCTAssertFalse(handler.isAvailable(front: false))
  }
  #endif
}
