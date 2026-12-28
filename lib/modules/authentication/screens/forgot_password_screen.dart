import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_repository.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/state_views.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with FormSubmit {
  final _email = TextEditingController();
  bool _sent = false;

  @override
  Set<String> get fieldNames => const {'email'};

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sent = await submit(
      () => ref.read(authRepositoryProvider).forgotPassword(_email.text.trim()),
    );
    if (sent && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Forgot password')),
    body: _sent
        ? SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: MessageView(
                  icon: Icons.mark_email_read_outlined,
                  title: 'Check your email',
                  // The server does not say whether the account exists.
                  message:
                      'If ${_email.text.trim()} has an account, a link to '
                      'choose a new password is on its way. The link opens in '
                      'your browser. After that, sign in here.',
                  actionLabel: 'Back to sign in',
                  onAction: () => context.go(Routes.login),
                ),
              ),
            ),
          )
        : FormPage(
            formKey: formKey,
            error: formError,
            children: [
              const Text(
                'Enter your email. We will send you a link to choose a new '
                'password.',
              ),
              const SizedBox(height: 24),
              EmailField(
                controller: _email,
                validator: validator('email', filled),
                onSubmitted: _send,
              ),
              const SizedBox(height: 24),
              SubmitButton(label: 'Send link', busy: busy, onPressed: _send),
            ],
          ),
  );
}
