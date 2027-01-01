import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/format/dates.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../documents/providers/document_providers.dart';
import '../../projects/data/project_repository.dart';
import '../data/approval_repository.dart';
import '../providers/approval_providers.dart';

class NewCoverScreen extends ConsumerStatefulWidget {
  const NewCoverScreen({super.key});

  @override
  ConsumerState<NewCoverScreen> createState() => _NewCoverScreenState();
}

class _NewCoverScreenState extends ConsumerState<NewCoverScreen>
    with FormSubmit {
  final _reason = TextEditingController();
  Choice? _colleague;
  Choice? _project;
  String? _type;
  String? _firstDay = toDay(DateTime.now());
  String? _lastDay;

  @override
  Set<String> get fieldNames => const {
    'delegate_user_id',
    'starts_on',
    'ends_on',
    'doc_type',
    'project_id',
    'reason',
  };

  @override
  Map<String, String> get fieldOfCode => const {
    'DELEGATION_OVERLAP': 'starts_on',
  };

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save(String companyId) async {
    final reason = _reason.text.trim();
    final saved = await submit(
      () => ref.read(approvalRepositoryProvider).addDelegation(companyId, {
        'delegate_user_id': _colleague!.id,
        'starts_on': _firstDay,
        'ends_on': _lastDay,
        'doc_type': _type,
        'project_id': _project?.id,
        'reason': reason.isEmpty ? null : reason,
      }),
    );
    if (!saved || !mounted) return;
    ref.invalidate(delegationsProvider);
    showMessage(context, 'Cover arranged.');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final companyId = ref.watch(sessionScopeProvider)?.companyId;
    if (companyId == null) return const Scaffold();
    final types = ref.watch(documentTypesProvider(companyId)).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: const Text('Arrange cover')),
      body: FormPage(
        formKey: formKey,
        error: formError,
        children: [
          const Text(
            'Your colleague needs a role that may approve the same documents.',
          ),
          const SizedBox(height: 24),
          ChoiceField(
            label: 'Colleague',
            value: _colleague,
            load: (search) => ref
                .read(approvalRepositoryProvider)
                .colleagues(companyId, search),
            validator: validator('delegate_user_id', filled),
            onChanged: (person) => setState(() => _colleague = person),
          ),
          const SizedBox(height: 16),
          DayField(
            label: 'First day',
            value: _firstDay,
            validator: validator('starts_on', filled),
            onChanged: (day) => setState(() => _firstDay = day),
          ),
          const SizedBox(height: 16),
          DayField(
            label: 'Last day',
            value: _lastDay,
            validator: validator('ends_on', filled),
            onChanged: (day) => setState(() => _lastDay = day),
          ),
          const SizedBox(height: 16),
          FixedChoiceField<String?>(
            label: 'Documents',
            value: _type,
            options: {null: 'All documents', ...types},
            onChanged: (type) => setState(() => _type = type),
          ),
          const SizedBox(height: 16),
          ChoiceField(
            label: 'Project (optional)',
            helper: 'Leave empty for all projects.',
            value: _project,
            optional: true,
            load: (search) =>
                ref.read(projectRepositoryProvider).choices(companyId, search),
            validator: validator('project_id'),
            onChanged: (project) => setState(() => _project = project),
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _reason,
            label: 'Reason (optional)',
            maxLength: 500,
            validator: validator('reason'),
          ),
          const SizedBox(height: 24),
          SubmitButton(
            label: 'Arrange cover',
            busy: busy,
            onPressed: () => _save(companyId),
          ),
        ],
      ),
    );
  }
}
