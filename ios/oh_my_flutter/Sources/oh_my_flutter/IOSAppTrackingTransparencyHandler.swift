import AppTrackingTransparency

final class IOSAppTrackingTransparencyHandler: AppTrackingTransparencyHostApi {
  private let read: () -> ATTrackingManager.AuthorizationStatus
  private let request: () async -> ATTrackingManager.AuthorizationStatus

  init(
    read: @escaping () -> ATTrackingManager.AuthorizationStatus = { ATTrackingManager.trackingAuthorizationStatus },
    request: @escaping () async -> ATTrackingManager.AuthorizationStatus = { await ATTrackingManager.requestTrackingAuthorization() }
  ) {
    self.read = read
    self.request = request
  }

  func authorizationStatus() -> NativeTrackingStatus {
    Self.status(read())
  }

  func requestAuthorization() async -> NativeTrackingStatus {
    Self.status(await request())
  }

  private static func status(_ value: ATTrackingManager.AuthorizationStatus) -> NativeTrackingStatus {
    switch value {
    case .notDetermined: return .notDetermined
    case .restricted: return .restricted
    case .denied: return .denied
    case .authorized: return .authorized
    @unknown default: return .restricted
    }
  }
}
