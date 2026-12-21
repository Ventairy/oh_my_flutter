import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/gen/sms/sms.g.dart',
    kotlinOut: 'lib/src/gen/sms/android/Sms.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.ventairy.oh_my_flutter.sms'),
    swiftOut: 'lib/src/gen/sms/apple/Sms.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'SmsPigeonError'),
    dartPackageName: 'oh_my_flutter',
  ),
)
@HostApi()
abstract class SmsHostApi {
  @asyncCallback
  bool openSms(String recipient, String? message);
}
