import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/router.dart';
import 'core/widgets/app_theme.dart';
import 'core/widgets/state_views.dart';

class ClayoxApp extends ConsumerWidget {
  const ClayoxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Clayox',
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    routerConfig: ref.watch(routerProvider),
  );
}

/// Shown when the app was built without a safe server address.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    home: Scaffold(
      body: SafeArea(
        child: MessageView(
          icon: Icons.settings_outlined,
          title: 'The app is not set up correctly',
          message: message,
        ),
      ),
    ),
  );
}
