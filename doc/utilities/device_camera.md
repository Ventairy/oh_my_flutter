# Device camera

Use `DeviceCamera` or `const Device().camera` to access the device camera on
Android and iOS. Creating the utility never prompts the user.

## Set up camera access

On Android, leave `android.permission.CAMERA` out of the manifest if the app
only uses the system camera. The camera app takes the photo, so the calling
app needs no direct camera permission. If any dependency or the app itself
declares that permission in the merged manifest, Android requires a grant.

On iOS, provide a clear `NSCameraUsageDescription` in the app's
`Info.plist`. Missing or blank camera text results in `configurationMissing`.
Follow the [image picker setup](https://pub.dev/packages/image_picker#ios)
for `NSPhotoLibraryUsageDescription` as well. Taking a picture here does
not request full photo metadata or microphone access.

## Take a picture

Call `takePicture()` in response to a user action. It requests any missing
permission by default. The result is an `XFile` that you can read for a
preview or upload. Cancellation returns null. Overlapping captures share
the same result and use the first capture's camera selection.

Use `facing: DeviceCameraFacing.front` to start with the selfie camera.
The default is `DeviceCameraFacing.back`. Android camera apps may ignore
the preference. On iOS, an unavailable selection reports `cameraUnavailable`.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<void> takePhoto() async {
  const camera = DeviceCamera();
  try {
    final XFile? picture = await camera.takePicture(facing: DeviceCameraFacing.front);
    if (picture == null) return;

    final bytes = await picture.readAsBytes();
    print('Captured ${bytes.length} bytes');
  } on DeviceCameraException catch (error) {
    print(error.reason);
  }
}
```

Copy the temporary file if you need to keep it across sessions. On Android,
the system can terminate the calling app while the camera is open. The
original call cannot resume after process death. Apps that need recovery
should handle [lost picker results](https://pub.dev/packages/image_picker#handling-mainactivity-destruction)
at startup.

## Check permission

Read `await camera.permissionStatus` without prompting. Use
`status.canTakePicture` to check whether permission allows capture.
`status.isGranted` only indicates an explicit grant. On Android,
`notRequired` allows capture even though `isGranted` is false.
Camera hardware may still be unavailable.

## Request permission

Call `requestPermission()` to handle a user's decision before capture.
Rejection returns a status. On iOS a first rejection returns
`deniedForever`. Android can report `denied` before the first prompt or
when it cannot determine whether a prior denial was permanent.
`restricted` indicates a policy restriction that the user may be unable
to change. Concurrent requests share one prompt.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<XFile?> captureWithPermission() async {
  const camera = DeviceCamera();
  final status = await camera.requestPermission();
  if (!status.canTakePicture) return null;

  return camera.takePicture(requestPermission: false);
}
```

Passing `requestPermission: false` skips the permission request. If permission
is missing at capture time, `takePicture` throws a `DeviceCameraException`
with `permissionDenied` or `permissionPermanentlyDenied`. A missing camera
reports `cameraUnavailable`. Other platforms report `unsupportedPlatform`.
Other system failures report `operationUnavailable`.

## Open camera settings

When `status.isDeniedForever` is true, offer a button to open app settings.
The result tells you whether the system accepted the request.

Pass `onResume` to recheck access once when the app regains focus.

```dart
await camera.openCameraSettings(
  onResume: () async {
    final status = await camera.permissionStatus;
    print(status);
  },
);
```

A focus change counts even in split-screen. The callback requires a successful
launch and a resume event in the same app process. Opening camera or location
settings again replaces the pending callback. Check `mounted` before updating
a widget that may have closed.

See the [DeviceCamera API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/DeviceCamera-class.html).
