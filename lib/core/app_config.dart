import 'package:flutter/foundation.dart';

/// Settings chosen when the app is built.
class AppConfig {
  const AppConfig({required this.apiUrl, this.appVersion = '0.0.0'});

  /// Reads `--dart-define=API_URL`. Debug builds fall back to a local backend.
  factory AppConfig.fromEnvironment({required String appVersion}) {
    var url = const String.fromEnvironment('API_URL');
    if (url.isEmpty && kDebugMode) {
      // Inside the Android emulator, 10.0.2.2 is the developer's computer.
      url = defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:5050'
          : 'http://localhost:5050';
    }
    return AppConfig(
      apiUrl: checkApiUrl(url, allowLocalHttp: !kReleaseMode),
      appVersion: appVersion,
    );
  }

  /// The server address without `/api` and without a slash at the end.
  final String apiUrl;
  final String appVersion;

  /// Refuses addresses that would send passwords and tokens unencrypted.
  ///
  /// This is checked here because Dart's HTTP client does not follow the
  /// Android and iOS rules about plain HTTP.
  static String checkApiUrl(String value, {required bool allowLocalHttp}) {
    final uri = Uri.tryParse(value.trim());
    if (value.trim().isEmpty || uri == null || uri.host.isEmpty) {
      throw const ConfigError(
        'The server address is missing. Build the app with '
        '--dart-define=API_URL=https://your-server',
      );
    }
    final localHttp =
        uri.scheme == 'http' && allowLocalHttp && _isLocal(uri.host);
    if (uri.scheme != 'https' && !localHttp) {
      throw const ConfigError(
        'The server address must start with https://. Plain http is only '
        'allowed for a local server in a development build.',
      );
    }
    return value.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  /// This computer, the emulator's view of it, or a private network address.
  static bool _isLocal(String host) =>
      host == 'localhost' ||
      RegExp(
        r'^(127\.\d+|10\.\d+|192\.168|172\.(1[6-9]|2\d|3[01]))\.\d+\.\d+$',
      ).hasMatch(host);
}

class ConfigError implements Exception {
  const ConfigError(this.message);
  final String message;

  @override
  String toString() => message;
}
