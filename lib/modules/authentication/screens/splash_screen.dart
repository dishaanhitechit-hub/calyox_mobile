import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/widgets/state_views.dart';

/// Shown while the app checks the saved sign-in, or when it could not.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: auth is AuthUnavailable
              ? SingleChildScrollView(
                  child: Column(
                    children: [
                      MessageView.error(
                        auth.error,
                        onRetry: controller.restore,
                      ),
                      TextButton(
                        onPressed: controller.logout,
                        child: const Text('Log out'),
                      ),
                    ],
                  ),
                )
              : const CircularProgressIndicator(semanticsLabel: 'Loading'),
        ),
      ),
    );
  }
}
