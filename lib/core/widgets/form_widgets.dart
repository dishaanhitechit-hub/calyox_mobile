import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/words.dart';
import '../network/api_exception.dart';
import 'state_views.dart';

/// Shared behaviour of forms: one submit at a time, and server errors shown
/// at the right field.
mixin FormSubmit<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  final formKey = GlobalKey<FormState>();
  final Map<String, _ServerError> _serverErrors = {};
  bool busy = false;
  String? formError;

  /// The record was changed since it was opened, so sending again is useless.
  bool outdated = false;

  /// The server's field names that this form shows.
  Set<String> get fieldNames;

  /// Error codes that are about one field, such as `CODE_IN_USE: code`.
  Map<String, String> get fieldOfCode => const {};

  /// Every field message of the last try, also those of lines in a list.
  void onFieldErrors(Map<String, String> fields) {}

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

  /// For messages that arrived before this form was open.
  void showFieldErrors(Map<String, String> fields) {
    fields.forEach(
      (field, message) => _serverErrors[field] = _ServerError(message),
    );
    if (fields.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _validate());
    }
  }

  /// Returns true when [send] succeeded.
  Future<bool> submit(Future<void> Function() send) async {
    if (busy) return false;
    _serverErrors.clear();
    onFieldErrors(const {});
    if (!_validate()) return false;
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

  /// Scrolls to the first field with a problem.
  bool _validate() {
    final wrong = formKey.currentState?.validateGranularly() ?? const {};
    if (wrong.isEmpty) return true;
    Scrollable.ensureVisible(
      wrong.first.context,
      alignment: 0.2,
      duration: const Duration(milliseconds: 200),
    );
    return false;
  }

  void _show(ApiException error) {
    final other = <String>[];
    error.fields.forEach((field, message) {
      if (fieldNames.contains(field)) {
        _serverErrors[field] = _ServerError(message);
      } else if (field.startsWith('_')) {
        other.add(message); // about the form as a whole
      } else {
        other.add('${describePath(field)}: $message');
      }
    });
    if (fieldOfCode[error.code] case final field?) {
      _serverErrors[field] = _ServerError(error.message);
    }
    setState(() {
      outdated = error.isOutdated;
      formError = other.isNotEmpty
          ? other.join('\n')
          : _serverErrors.isEmpty
          ? error.message
          : null;
    });
    onFieldErrors(error.fields);
    _validate();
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
class FormPage extends StatefulWidget {
  const FormPage({
    required this.formKey,
    required this.children,
    this.error,
    this.onReload,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final String? error;

  /// Offered below the error, when a newer version must be loaded first.
  final VoidCallback? onReload;
  final List<Widget> children;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(FormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // In a long form the message at the top may be out of sight.
    if (widget.error != null && oldWidget.error == null) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Form(
            key: widget.formKey,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.error case final error?) ...[
                    NoticeBox(error, isError: true),
                    if (widget.onReload case final reload?)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: reload,
                          child: const Text('Reload'),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  ...widget.children,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The usual text field of a form.
class PlainField extends StatelessWidget {
  const PlainField({
    required this.controller,
    required this.label,
    this.validator,
    this.helper,
    this.maxLength,
    this.lines = 1,
    this.decimal = false,
    this.autofocus = false,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final String? helper;
  final int? maxLength;
  final int lines;

  /// Opens the number keyboard.
  final bool decimal;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    maxLength: maxLength,
    minLines: lines,
    maxLines: lines == 1 ? 1 : 8,
    autofocus: autofocus,
    onChanged: onChanged,
    keyboardType: decimal
        ? const TextInputType.numberWithOptions(decimal: true)
        : lines == 1
        ? TextInputType.text
        : TextInputType.multiline,
    textInputAction: lines == 1 ? TextInputAction.next : null,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      counterText: '',
      alignLabelWithHint: lines > 1,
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
    this.danger = false,
    super.key,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  /// For what cannot be undone.
  final bool danger;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    style: danger
        ? FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          )
        : null,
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
