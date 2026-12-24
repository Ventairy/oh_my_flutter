part of 'device_specs_web.dart';

@JS('navigator')
extension type _Navigator._(JSObject _) implements JSObject {
  external static JSAny? get hardwareConcurrency;
}
