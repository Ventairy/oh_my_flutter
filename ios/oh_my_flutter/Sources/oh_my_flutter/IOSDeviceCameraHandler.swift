import AVFoundation
import UIKit

final class IOSDeviceCameraHandler: DeviceCameraHostApi {
  var cameraAvailable: (UIImagePickerController.CameraDevice) -> Bool = { device in
    UIImagePickerController.isSourceTypeAvailable(.camera) && UIImagePickerController.isCameraDeviceAvailable(device)
  }
  var authorization = { AVCaptureDevice.authorizationStatus(for: .video) }
  var usageDescription = { Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String }
  var requestAccess: (@escaping (Bool) -> Void) -> Void = { completion in
    AVCaptureDevice.requestAccess(for: .video, completionHandler: completion)
  }
  var openSettings: (@escaping (Bool) -> Void) -> Void = { completion in
    guard let url = URL(string: UIApplication.openSettingsURLString) else {
      completion(false)
      return
    }
    UIApplication.shared.open(url, options: [:], completionHandler: completion)
  }

  func checkPermission() throws -> DeviceCameraPlatformPermission {
    guard let description = usageDescription(), !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw DeviceCameraPigeonError(code: "configurationMissing", message: "Missing NSCameraUsageDescription", details: nil)
    }
    switch authorization() {
    case .authorized: return .granted
    case .notDetermined: return .notDetermined
    case .restricted: return .restricted
    case .denied: return .deniedForever
    @unknown default:
      throw DeviceCameraPigeonError(code: "operationUnavailable", message: nil, details: nil)
    }
  }

  func requestPermission(completion: @escaping (Result<DeviceCameraPlatformPermission, Error>) -> Void) {
    do {
      let status = try checkPermission()
      guard status == .notDetermined else {
        completion(.success(status))
        return
      }
      requestAccess { _ in
        DispatchQueue.main.async {
          completion(Result { try self.checkPermission() })
        }
      }
    } catch {
      completion(.failure(error))
    }
  }

  func isAvailable(front: Bool) -> Bool {
    cameraAvailable(front ? .front : .rear)
  }

  func openCameraSettings(completion: @escaping (Result<Bool, Error>) -> Void) {
    openSettings { completion(.success($0)) }
  }
}
