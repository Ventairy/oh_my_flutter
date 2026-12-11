import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oh_my_flutter/oh_my_flutter.dart';
import 'package:oh_my_flutter/src/gen/app_tracking_transparency/app_tracking_transparency.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tracking = AppTrackingTransparency();

  void mockHost(String method, NativeTrackingStatus Function() result) {
    final channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.oh_my_flutter.AppTrackingTransparencyHostApi.$method',
      AppTrackingTransparencyHostApi.pigeonChannelCodec,
    );
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockDecodedMessageHandler(channel, (_) async => [result()]);
    addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
  }

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('when the user changes authorization, it should read the latest status silently', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var status = NativeTrackingStatus.notDetermined;
    mockHost('authorizationStatus', () => status);
    final before = await tracking.authorizationStatus;
    status = NativeTrackingStatus.denied;
    expect(
      (before, await tracking.authorizationStatus),
      (
        AppTrackingTransparencyStatus.notDetermined,
        AppTrackingTransparencyStatus.denied,
      ),
    );
  }, skip: kIsWeb);

  for (final status in NativeTrackingStatus.values) {
    test('when Apple returns ${status.name}, it should report the request outcome', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      mockHost('requestAuthorization', () => status);
      expect((await tracking.requestAuthorization()).name, status.name);
    }, skip: kIsWeb);
  }

  for (final platform in TargetPlatform.values.where((p) => kIsWeb || p != TargetPlatform.iOS)) {
    test('when running on ${platform.name}, it should return unsupported without a host call', () async {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        (await tracking.authorizationStatus, await tracking.requestAuthorization()),
        (
          AppTrackingTransparencyStatus.unsupported,
          AppTrackingTransparencyStatus.unsupported,
        ),
      );
    });
  }
}
