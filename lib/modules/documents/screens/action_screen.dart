import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/choice_fields.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_widgets.dart';
import '../providers/document_providers.dart';

/// Something to do with a document, and what to ask the person first.
class DocumentAction {
  const DocumentAction({
    required this.title,
    required this.hint,
    required this.submit,
    required this.done,
    required this.send,
    this.text,
    this.textRequired = true,
    this.people,
    this.danger = false,
  });

  final String title;
  final String hint;

  /// The words on the button.
  final String submit;

  /// Said afterwards.
  final String done;
  final Future<void> Function(String text, String? personId) send;

  /// The label of the text to write. Null: no text.
  final String? text;
  final bool textRequired;

  /// Asks for a colleague too.
  final LoadChoices? people;
  final bool danger;
}

/// Opens a page that asks and sends. Whoever calls this reads the version of
/// the document before opening it, so nobody decides about one they have not
/// seen.
Future<void> askAndSend(BuildContext context, DocumentAction action) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ActionScreen(action),
      ),
    );

class _ActionScreen extends ConsumerStatefulWidget {
  const _ActionScreen(this.action);

  final DocumentAction action;

  @override
  ConsumerState<_ActionScreen> createState() => _ActionScreenState();
}

class _ActionScreenState extends ConsumerState<_ActionScreen> with FormSubmit {
  final _text = TextEditingController();
  Choice? _person;

  DocumentAction get _action => widget.action;

  @override
  Set<String> get fieldNames => {
    if (_action.text != null) 'remarks',
    if (_action.people != null) 'user_id',
  };

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sent = await submit(
      () => _action.send(_text.text.trim(), _person?.id),
    );
    if (sent && mounted) _close(_action.done);
  }

  void _close(String message) {
    ref.read(documentChangesProvider.notifier).changed();
    showMessage(context, message);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: Text(_action.title)),
      body: FormPage(
        formKey: formKey,
        error: formError,
        onReload: outdated
            ? () => _close('This is the latest version. Please read it again.')
            : null,
        children: [
          Text(_action.hint),
          const SizedBox(height: 24),
          if (_action.people case final people?) ...[
            ChoiceField(
              label: 'Colleague',
              value: _person,
              load: people,
              validator: validator('user_id', filled),
              onChanged: (person) => setState(() => _person = person),
            ),
            const SizedBox(height: 16),
          ],
          if (_action.text case final label?) ...[
            PlainField(
              controller: _text,
              label: _action.textRequired ? label : '$label (optional)',
              lines: 3,
              maxLength: 2000,
              validator: validator(
                'remarks',
                _action.textRequired ? (value) => filled(value?.trim()) : null,
              ),
            ),
            const SizedBox(height: 24),
          ],
          // An old version cannot be sent again.
          if (!outdated)
            SubmitButton(
              label: _action.submit,
              busy: busy,
              danger: _action.danger,
              onPressed: _send,
            ),
        ],
      ),
    ),
  );
}
