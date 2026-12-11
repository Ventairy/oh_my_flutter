import AppTrackingTransparency
import XCTest
@testable import oh_my_flutter

final class IOSAppTrackingTransparencyHandlerTests: XCTestCase {
  private let statuses: [(ATTrackingManager.AuthorizationStatus, NativeTrackingStatus)] = [
    (.notDetermined, .notDetermined), (.restricted, .restricted),
    (.denied, .denied), (.authorized, .authorized)
  ]

  func testWhenReadingItShouldReturnAppleStatus() {
    for (status, expected) in statuses {
      XCTAssertEqual(IOSAppTrackingTransparencyHandler(read: { status }).authorizationStatus(), expected)
    }
  }

  func testWhenRequestCompletesItShouldReturnAppleStatus() async {
    for (status, expected) in statuses {
      let result = await IOSAppTrackingTransparencyHandler(request: { status }).requestAuthorization()
      XCTAssertEqual(result, expected)
    }
  }
}
