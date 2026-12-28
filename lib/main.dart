import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app.dart';
import 'core/app_config.dart';
import 'core/network/network_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final info = await PackageInfo.fromPlatform();
  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment(appVersion: info.version);
  } on ConfigError catch (error) {
    runApp(ConfigErrorApp(error.message));
    return;
  }
  runApp(
    ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(config)],
      // People retry with a button or by pulling down, not in the background.
      retry: (_, _) => null,
      child: const ClayoxApp(),
    ),
  );
}
