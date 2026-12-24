import Flutter
import UIKit

/// Registers package-owned iOS capabilities with a Flutter engine.
public final class OhMyFlutterPlugin: NSObject, FlutterPlugin {
  private let disintegrationHandler: IOSMotionDisintegrationHandler
  private let binaryMessenger: FlutterBinaryMessenger
  private let smsHandler: IOSSmsHandler
  private let deviceLocaleHandler = AppleDeviceLocaleHandler()
  private let deviceSpecsHandler = AppleDeviceSpecsHandler()
  private let deviceAccelerometerHandler = IOSDeviceAccelerometerHandler()
  private let deviceDisplayHandler: IOSDeviceDisplayHandler
  private let nativeSelectableTextMenuHandler: IOSNativeSelectableTextMenuHandler

  private init(
    binaryMessenger: FlutterBinaryMessenger,
    textureRegistry: FlutterTextureRegistry,
    smsHandler: IOSSmsHandler,
    deviceDisplayHandler: IOSDeviceDisplayHandler,
    nativeSelectableTextMenuHandler: IOSNativeSelectableTextMenuHandler
  ) {
    self.binaryMessenger = binaryMessenger
    self.smsHandler = smsHandler
    disintegrationHandler = IOSMotionDisintegrationHandler(binaryMessenger: binaryMessenger, registry: textureRegistry)
    self.deviceDisplayHandler = deviceDisplayHandler
    self.nativeSelectableTextMenuHandler = nativeSelectableTextMenuHandler
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let binaryMessenger = registrar.messenger()
    let viewProvider = makeFlutterViewProvider { [weak registrar] in
      registrar?.viewController
    }
    let deviceDisplayHandler = IOSDeviceDisplayHandler(viewProvider: viewProvider)
    let flutterApi = NativeSelectableTextMenuFlutterApi(binaryMessenger: binaryMessenger)
    let handler = IOSNativeSelectableTextMenuHandler(
      viewProvider: viewProvider,
      flutterApi: flutterApi
    )
    let instance = OhMyFlutterPlugin(
      binaryMessenger: binaryMessenger,
      textureRegistry: registrar.textures(),
      smsHandler: IOSSmsHandler(presenter: { [weak registrar] in registrar?.viewController }),
      deviceDisplayHandler: deviceDisplayHandler,
      nativeSelectableTextMenuHandler: handler
    )
    SmsHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: instance.smsHandler)
    DeviceCameraHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: IOSDeviceCameraHandler())
    DeviceDisplayHostApiSetup.setUp(
      binaryMessenger: binaryMessenger,
      api: deviceDisplayHandler
    )
    NativeSelectableTextMenuHostApiSetup.setUp(
      binaryMessenger: binaryMessenger,
      api: handler
    )
    AppTrackingTransparencyHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: IOSAppTrackingTransparencyHandler())
    TestFlightHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: IOSTestFlightHandler())
    DeviceLocaleHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: instance.deviceLocaleHandler)
    DeviceSpecsHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: instance.deviceSpecsHandler)
    DeviceAccelerometerHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: instance.deviceAccelerometerHandler)
    DeviceAccelerometerSamplesStreamHandler.register(with: binaryMessenger, streamHandler: instance.deviceAccelerometerHandler)
    registrar.publish(instance)
  }

  internal static func makeFlutterViewProvider(
    viewControllerProvider: @escaping () -> UIViewController?
  ) -> () -> UIView? {
    {
      viewControllerProvider()?.viewIfLoaded
    }
  }

  public func detachFromEngine(for _: FlutterPluginRegistrar) {
    disintegrationHandler.dispose()
    deviceAccelerometerHandler.dispose()
    AppTrackingTransparencyHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    TestFlightHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    DeviceAccelerometerHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    FlutterEventChannel(name: "dev.flutter.pigeon.oh_my_flutter.DeviceAccelerometerEventApi.deviceAccelerometerSamples", binaryMessenger: binaryMessenger, codec: deviceAccelerometerPigeonMethodCodec).setStreamHandler(nil)
    DeviceLocaleHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    DeviceSpecsHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    SmsHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    smsHandler.dismissComposer()
    DeviceCameraHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    DeviceDisplayHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    NativeSelectableTextMenuHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil)
    nativeSelectableTextMenuHandler.dispose()
  }

  deinit {
    disintegrationHandler.dispose()
    deviceAccelerometerHandler.dispose()
    nativeSelectableTextMenuHandler.dispose()
  }
}
