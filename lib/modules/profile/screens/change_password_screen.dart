import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_widgets.dart';
import '../data/profile_repository.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen>
    with FormSubmit {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  @override
  Set<String> get fieldNames => const {'current_password', 'new_password'};

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await submit(
      () => ref
          .read(profileRepositoryProvider)
          .changePassword(current: _current.text, next: _next.text),
    );
    if (!saved || !mounted) return;
    TextInput.finishAutofillContext();
    showMessage(
      context,
      'Your password is changed. Other devices were signed out.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change password')),
    body: FormPage(
      formKey: formKey,
      error: formError,
      children: [
        const Text('Your other devices will be signed out.'),
        const SizedBox(height: 24),
        PasswordField(
          controller: _current,
          label: 'Current password',
          validator: validator('current_password', filled),
        ),
        const SizedBox(height: 16),
        PasswordField(
          controller: _next,
          label: 'New password',
          autofillHint: AutofillHints.newPassword,
          validator: validator('new_password', filled),
        ),
        const SizedBox(height: 16),
        PasswordField(
          controller: _repeat,
          label: 'New password again',
          autofillHint: AutofillHints.newPassword,
          validator: (value) => value == _next.text
              ? null
              : 'This is not the same as the new password.',
          onSubmitted: _save,
        ),
        const SizedBox(height: 24),
        SubmitButton(label: 'Change password', busy: busy, onPressed: _save),
      ],
    ),
  );
}
