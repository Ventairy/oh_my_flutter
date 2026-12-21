import 'package:meta/meta.dart';
import 'package:oh_my_flutter/src/extensions/string_extension.dart';
import 'package:url_launcher/url_launcher.dart';

/// Interact with Telegram accounts by username.
///
/// See the [Telegram guide](https://github.com/Ventairy/oh_my_flutter/blob/main/doc/utilities/telegram.md).
class Telegram {
  /// Reads a username with or without a leading `@`.
  ///
  /// Throws [FormatException] if [value] fails [StringExtension.isValidTelegramUsername].
  factory parse(String value) => Telegram._(value, launcher: (uri) => launchUrl(uri, mode: .externalApplication));

  new _(String value, {required this._launcher}) : username = _parseUsername(value);

  /// Creates an account with a controllable link [launcher] for tests.
  @visibleForTesting
  factory test(String value, {required Future<bool> Function(Uri) launcher}) => Telegram._(value, launcher: launcher);

  /// Returns the account or `null` for an invalid username.
  static Telegram? tryParse(String value) {
    try {
      return Telegram.parse(value);
    } on FormatException {
      return null;
    }
  }

  static String _parseUsername(String value) {
    if (!value.isValidTelegramUsername) throw FormatException('Expected a Telegram username.', value);
    final trimmed = value.trim();
    return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
  }

  /// The username without surrounding whitespace or the optional `@`.
  final String username;

  final Future<bool> Function(Uri) _launcher;

  /// Opens a Telegram chat and optionally prefills [message] if the user can write there.
  ///
  /// Returns whether the launch was accepted. The user decides whether to send.
  Future<bool> chat({String? message}) => _launcher(
    Uri(
      scheme: 'https',
      host: 't.me',
      path: '/$username',
      query: message == null || message.isEmpty ? null : 'text=${Uri.encodeComponent(message)}',
    ),
  );
}
