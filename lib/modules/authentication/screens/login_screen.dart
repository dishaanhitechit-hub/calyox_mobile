import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/state_views.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with FormSubmit {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  Set<String> get fieldNames => const {'email', 'password'};

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() => submit(() async {
    await ref
        .read(authControllerProvider.notifier)
        .login(_email.text.trim(), _password.text);
    // Offers to save the password in the phone's password manager.
    TextInput.finishAutofillContext();
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: FormPage(
        formKey: formKey,
        error: formError,
        children: [
          const Center(child: LogoMark(size: 48)),
          const SizedBox(height: 16),
          Text(
            'Clayox',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Sign in to your account',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          if (auth case SignedOut(:final message?) when formError == null) ...[
            NoticeBox(message),
            const SizedBox(height: 16),
          ],
          EmailField(controller: _email, validator: validator('email', filled)),
          const SizedBox(height: 16),
          PasswordField(
            controller: _password,
            label: 'Password',
            validator: validator('password', filled),
            onSubmitted: _login,
          ),
          const SizedBox(height: 24),
          SubmitButton(label: 'Sign in', busy: busy, onPressed: _login),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push(Routes.forgotPassword),
            child: const Text('Forgot password?'),
          ),
        ],
      ),
    );
  }
}
