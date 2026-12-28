import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_exception.dart';
import 'state_views.dart';

/// Shared behaviour of forms: one submit at a time, and server errors shown
/// at the right field.
mixin FormSubmit<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  final formKey = GlobalKey<FormState>();
  final Map<String, _ServerError> _serverErrors = {};
  bool busy = false;
  String? formError;

  /// The server's field names that this form shows.
  Set<String> get fieldNames;

  /// Checks a field: first what the server said, then [check]. The server's
  /// message is only about the value it saw, so typing removes it.
  FormFieldValidator<String> validator(
    String field, [
    FormFieldValidator<String>? check,
  ]) => (value) {
    final error = _serverErrors[field];
    if (error != null && (error.value ??= value) == value) return error.message;
    return check?.call(value);
  };

  /// Returns true when [send] succeeded.
  Future<bool> submit(Future<void> Function() send) async {
    if (busy) return false;
    _serverErrors.clear();
    if (!formKey.currentState!.validate()) return false;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      formError = null;
    });
    try {
      await send();
      return true;
    } on Object catch (error) {
      if (mounted) _show(ApiException.from(error));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _show(ApiException error) {
    final other = <String>[];
    error.fields.forEach((field, message) {
      if (fieldNames.contains(field)) {
        _serverErrors[field] = _ServerError(message);
      } else {
        other.add(message);
      }
    });
    setState(() {
      formError = _serverErrors.isNotEmpty && other.isEmpty
          ? null
          : [error.message, ...other].join(' ');
    });
    formKey.currentState?.validate();
  }
}

class _ServerError {
  _ServerError(this.message);

  final String message;
  String? value;
}

String? filled(String? value) =>
    value == null || value.isEmpty ? 'Please fill this in.' : null;

/// A scrolling form in the middle of the screen, above the keyboard.
class FormPage extends StatelessWidget {
  const FormPage({
    required this.formKey,
    required this.children,
    this.error,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error case final error?) ...[
                    NoticeBox(error, isError: true),
                    const SizedBox(height: 16),
                  ],
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class EmailField extends StatelessWidget {
  const EmailField({
    required this.controller,
    required this.validator,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    decoration: const InputDecoration(labelText: 'Email'),
    keyboardType: TextInputType.emailAddress,
    textInputAction: onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    autofillHints: const [AutofillHints.username, AutofillHints.email],
    autocorrect: false,
    onFieldSubmitted: (_) => onSubmitted?.call(),
  );
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    required this.validator,
    this.autofillHint = AutofillHints.password,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final String autofillHint;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    validator: widget.validator,
    obscureText: _hidden,
    enableSuggestions: false,
    autocorrect: false,
    autofillHints: [widget.autofillHint],
    textInputAction: widget.onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
  );
}

/// The main button of a form. Shows a spinner while [busy].
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    required this.label,
    required this.busy,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    child: busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: '$label, please wait',
            ),
          )
        : Text(label),
  );
}
