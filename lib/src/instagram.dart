import 'package:meta/meta.dart';
import 'package:oh_my_flutter/src/extensions/string_extension.dart';
import 'package:url_launcher/url_launcher.dart';

/// Interact with Instagram accounts by username.
///
/// See the [Instagram guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/instagram.md).
class Instagram {
  /// Reads a username with or without a leading `@`.
  ///
  /// Throws [FormatException] if [value] fails [StringExtension.isValidInstagramUsername].
  factory parse(String value) => Instagram._(value, launcher: (uri) => launchUrl(uri, mode: .externalApplication));

  new _(String value, {required this._launcher}) : username = _parseUsername(value);

  /// Creates an account with a controllable link [launcher] for tests.
  @visibleForTesting
  factory test(String value, {required Future<bool> Function(Uri) launcher}) => Instagram._(value, launcher: launcher);

  /// Returns the account or `null` for an invalid username.
  static Instagram? tryParse(String value) {
    try {
      return Instagram.parse(value);
    } on FormatException {
      return null;
    }
  }

  static String _parseUsername(String value) {
    if (!value.isValidInstagramUsername) throw FormatException('Expected a Instagram username.', value);
    final trimmed = value.trim();
    return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
  }

  /// The username without surrounding whitespace or the optional `@`.
  final String username;

  final Future<bool> Function(Uri) _launcher;

  /// Opens this profile in Instagram or the browser.
  ///
  /// Returns whether the launch was accepted. The account may still be private or unavailable.
  Future<bool> openProfile() => _launcher(Uri.https('www.instagram.com', '/$username/'));
}
