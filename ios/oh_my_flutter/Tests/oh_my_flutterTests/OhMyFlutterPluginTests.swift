import UIKit
import XCTest

@testable import oh_my_flutter

final class OhMyFlutterPluginTests: XCTestCase {
  func testWhenThePluginRegistersItShouldConnectAccelerometerAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    XCTAssertNotNil(registrar.binaryMessenger.messageHandlers["dev.flutter.pigeon.oh_my_flutter.DeviceAccelerometerHostApi.configure"])
  }

  func testWhenThePluginDetachesItShouldDisconnectAccelerometerAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    let plugin = registrar.publishedValue as! OhMyFlutterPlugin
    plugin.detachFromEngine(for: registrar)
    XCTAssertNil(registrar.binaryMessenger.messageHandlers["dev.flutter.pigeon.oh_my_flutter.DeviceAccelerometerHostApi.configure"])
  }
  private let deviceLocaleChannel = "dev.flutter.pigeon.oh_my_flutter.DeviceLocaleHostApi.getCountry"

  func testWhenThePluginRegistersItShouldConnectLocaleAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    XCTAssertNotNil(registrar.binaryMessenger.messageHandlers[deviceLocaleChannel])
  }

  func testWhenThePluginDetachesItShouldDisconnectLocaleAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    let plugin = registrar.publishedValue as! OhMyFlutterPlugin
    plugin.detachFromEngine(for: registrar)
    XCTAssertNil(registrar.binaryMessenger.messageHandlers[deviceLocaleChannel])
  }

  private let deviceSpecsChannel = "dev.flutter.pigeon.oh_my_flutter.DeviceSpecsHostApi.getModel"

  func testWhenThePluginRegistersItShouldConnectSpecsAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    XCTAssertNotNil(registrar.binaryMessenger.messageHandlers[deviceSpecsChannel])
  }

  func testWhenThePluginDetachesItShouldDisconnectSpecsAccess() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    let plugin = registrar.publishedValue as! OhMyFlutterPlugin
    plugin.detachFromEngine(for: registrar)
    XCTAssertNil(registrar.binaryMessenger.messageHandlers[deviceSpecsChannel])
  }

  private let deviceDisplayChannel =
    "dev.flutter.pigeon.oh_my_flutter.DeviceDisplayHostApi.getCornerRadii"

  func testWhenTheFlutterViewAttachesAfterRegistrationItShouldResolveItsView() {
    var viewController: UIViewController?
    let viewProvider = OhMyFlutterPlugin.makeFlutterViewProvider {
      viewController
    }
    viewController = UIViewController()
    viewController?.loadViewIfNeeded()

    let resolvedView = viewProvider()

    XCTAssertIdentical(resolvedView, viewController?.view)
  }

  func testWhenThePluginRegistersItShouldConnectTheDeviceDisplayHostApi() {
    let registrar = IOSFlutterPluginRegistrarSpy()

    OhMyFlutterPlugin.register(with: registrar)

    XCTAssertNotNil(registrar.binaryMessenger.messageHandlers[deviceDisplayChannel])
  }

  func testWhenThePluginDetachesItShouldDisconnectTheDeviceDisplayHostApi() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    let plugin = registrar.publishedValue as! OhMyFlutterPlugin

    plugin.detachFromEngine(for: registrar)

    XCTAssertNil(registrar.binaryMessenger.messageHandlers[deviceDisplayChannel])
  }
  func testWhenThePluginRegistersItShouldConnectDisintegrationWithoutPreparingTextures() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)

    XCTAssertNotNil(registrar.binaryMessenger.messageHandlers["dev.ventairy.oh_my_flutter.motion"])
    XCTAssertTrue(registrar.textureRegistry.textures.isEmpty)
  }

  func testWhenThePluginDetachesItShouldDisconnectDisintegration() {
    let registrar = IOSFlutterPluginRegistrarSpy()
    OhMyFlutterPlugin.register(with: registrar)
    let plugin = registrar.publishedValue as! OhMyFlutterPlugin
    plugin.detachFromEngine(for: registrar)

    XCTAssertNil(registrar.binaryMessenger.messageHandlers["dev.ventairy.oh_my_flutter.motion"])
  }

}
