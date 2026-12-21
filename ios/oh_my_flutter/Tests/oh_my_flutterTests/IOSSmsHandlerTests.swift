import UIKit
import XCTest

@testable import oh_my_flutter

@MainActor
final class IOSSmsHandlerTests: XCTestCase {
  private let host = SmsPresenterSpy()
  private var window: UIWindow!
  private var handler: IOSSmsHandler!
  private var opened: Bool?

  override func setUp() async throws {
    window = UIWindow(frame: UIScreen.main.bounds)
    window.rootViewController = host
    window.isHidden = false
    handler = IOSSmsHandler(presenter: { [host] in host }, makeComposer: { _, _, _ in SmsDraftSpy() })
  }

  override func tearDown() async throws {
    window.isHidden = true
    window.rootViewController = nil
  }

  private func open() {
    handler.openSms(recipient: "+12025550123", message: "Hello") { self.opened = try? $0.get() }
  }

  func testWhenPresentedItShouldReportOpeningBeforeSending() {
    open()
    XCTAssertEqual(opened, true)
  }

  func testWhenComposingItShouldRejectAnotherPresentation() {
    open()
    open()
    XCTAssertEqual(opened, false)
  }

  func testWhenCancelledItShouldAllowAnotherDraft() {
    open()
    handler.dismissComposer()
    open()
    XCTAssertEqual(host.presentations, 2)
  }

  func testWhenUnavailableItShouldReturnFalse() {
    handler = IOSSmsHandler(presenter: { [host] in host }, makeComposer: { _, _, _ in nil })
    open()
    XCTAssertEqual(opened, false)
  }

  func testWhenDetachedItShouldReturnFalse() {
    handler = IOSSmsHandler(presenter: { nil })
    open()
    XCTAssertEqual(opened, false)
  }
}
