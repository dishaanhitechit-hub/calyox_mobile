import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/format/decimal.dart';
import '../../../core/format/words.dart';
import '../../../core/network/paged.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/line_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../documents/data/document.dart';
import '../../documents/data/document_wording.dart';
import '../../documents/providers/document_providers.dart';
import '../../projects/data/project_repository.dart';
import '../data/requisition_draft.dart';
import '../data/requisition_repository.dart';
import '../providers/requisition_providers.dart';
import 'item_screen.dart';

class NewRequisitionScreen extends ConsumerWidget {
  const NewRequisitionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(sessionScopeProvider)?.companyId;
    if (companyId == null) return const Scaffold();
    return _RequisitionForm(companyId: companyId);
  }
}

class EditRequisitionScreen extends ConsumerWidget {
  const EditRequisitionScreen(this.document, {super.key});

  final DocumentRef document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = editableRequisitionProvider(document);
    final value = ref.watch(provider);
    final loaded = value.value;
    if (loaded != null &&
        loaded.requisition.document.actions.contains('edit')) {
      return _RequisitionForm(
        // After a reload the form starts again with the new version.
        key: ObjectKey(loaded),
        companyId: document.companyId,
        saved: loaded,
        location: document,
        onReload: () => ref.invalidate(provider),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit requisition')),
      body: AsyncPage(
        value: value,
        onRefresh: () => ref.refresh(provider.future),
        slivers: (_) => const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Icons.lock_outline,
              title: 'This cannot be edited now',
              message:
                  'It may have been sent for approval, or you may not have the '
                  'right to edit it.',
            ),
          ),
        ],
      ),
    );
  }
}

class _RequisitionForm extends ConsumerStatefulWidget {
  const _RequisitionForm({
    required this.companyId,
    this.saved,
    this.location,
    this.onReload,
    super.key,
  });

  final String companyId;

  /// Null for a new one.
  final EditableRequisition? saved;
  final DocumentRef? location;
  final VoidCallback? onReload;

  @override
  ConsumerState<_RequisitionForm> createState() => _RequisitionFormState();
}

class _RequisitionFormState extends ConsumerState<_RequisitionForm>
    with FormSubmit {
  /// Sent with every try to save this form, so that it creates one document.
  final _key = RequisitionRepository.newKey();
  final _purpose = TextEditingController();
  final _remarks = TextEditingController();
  Choice? _project;
  Choice? _department;
  Choice? _costCentre;
  String? _requiredDate;
  String _priority = 'NORMAL';
  List<ItemDraft> _items = [];

  /// What the server said about each line, by its place.
  Map<int, Map<String, String>> _itemErrors = {};
  late final String _before;

  bool get _isNew => widget.saved == null;

  @override
  Set<String> get fieldNames => const {
    'project_id',
    'department_id',
    'cost_centre_id',
    'required_date',
    'purpose',
    'remarks',
  };

  @override
  void initState() {
    super.initState();
    if (widget.saved case (:final requisition, :final departmentName)?) {
      final document = requisition.document;
      _project = Choice(document.projectId, document.projectName);
      if (document.departmentId case final id?) {
        _department = Choice(id, departmentName!);
      }
      if (requisition.costCentre case final centre?) {
        _costCentre = Choice(centre.id, centre.name, hint: centre.code);
      }
      _requiredDate = requisition.requiredDate;
      _priority = requisition.priority;
      _purpose.text = requisition.purpose ?? '';
      _remarks.text = requisition.remarks ?? '';
      _items = requisition.items.map(ItemDraft.of).toList();
    }
    _before = jsonEncode(_body());
  }

  @override
  void dispose() {
    _purpose.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Map<String, dynamic> _body() => {
    if (_isNew)
      'project_id': _project?.id
    else
      'row_version': widget.saved!.requisition.document.rowVersion,
    'department_id': _department?.id,
    'cost_centre_id': _costCentre?.id,
    'required_date': _requiredDate,
    'priority': _priority,
    'purpose': textOrNull(_purpose.text),
    'remarks': textOrNull(_remarks.text),
    'items': [for (final item in _items) item.toJson()],
  };

  @override
  void onFieldErrors(Map<String, String> fields) {
    final errors = <int, Map<String, String>>{};
    for (final MapEntry(:key, :value) in fields.entries) {
      final place = RegExp(r'^items\.(\d+)\.(.+)$').firstMatch(key);
      if (place == null) continue;
      (errors[int.parse(place[1]!)] ??= {})[place[2]!] = value;
    }
    setState(() => _itemErrors = errors);
  }

  Future<void> _save() async {
    final repository = ref.read(requisitionRepositoryProvider);
    var location = widget.location;
    var message = 'Requisition saved.';
    final saved = await submit(() async {
      if (location != null) {
        await repository.update(location!, _body());
        return;
      }
      final created = (await repository.create(
        widget.companyId,
        _key,
        _body(),
      )).document;
      location = (
        companyId: widget.companyId,
        type: created.type,
        id: created.id,
      );
      message = '${created.number} was saved.';
    });
    if (!mounted) return;
    if (!saved && formError == null) return; // Nothing was sent.
    // Also after a failure: an earlier try may have been saved.
    ref.read(documentChangesProvider.notifier).changed();
    if (!saved) return;
    showMessage(context, message);
    if (_isNew) {
      context.pushReplacement(Routes.document(location!));
    } else {
      context.pop();
    }
  }

  Future<void> _leave() async {
    if (busy) return;
    if (jsonEncode(_body()) != _before) {
      final sure = await confirm(
        context,
        title: 'Leave without saving?',
        message: 'What you changed here will be lost.',
        action: 'Leave',
      );
      if (!sure) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _editItem([int? index]) async {
    final item = await Navigator.of(context).push(
      MaterialPageRoute<ItemDraft>(
        fullscreenDialog: true,
        builder: (_) => ItemScreen(
          companyId: widget.companyId,
          item: index == null ? null : _items[index],
          errors: _itemErrors[index] ?? const {},
        ),
      ),
    );
    if (item == null || !mounted) return;
    setState(() {
      if (index == null) {
        _items = [..._items, item];
      } else {
        _items = [..._items]..[index] = item;
        _itemErrors = {..._itemErrors}..remove(index);
      }
    });
  }

  void _removeItem(int index) => setState(() {
    _items = [..._items]..removeAt(index);
    // The lines after it have other places now.
    _itemErrors = {};
  });

  Future<Paged<Choice>> _projects(String search) async {
    final rights = ref.read(permissionsProvider).value ?? const Permissions();
    final found = await ref
        .read(projectRepositoryProvider)
        .choices(widget.companyId, search);
    return Paged(
      items: [
        for (final project in found.items)
          if (rights.allows('requisitions.create', projectId: project.id))
            project,
      ],
      page: found.page,
      pageSize: found.pageSize,
      total: found.total,
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.read(requisitionRepositoryProvider);
    final companyId = widget.companyId;
    final number = widget.saved?.requisition.document.number;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? 'Add requisition' : 'Edit requisition'),
        ),
        body: FormPage(
          formKey: formKey,
          error: formError,
          onReload: outdated ? widget.onReload : null,
          children: [
            if (number != null) ...[
              Text(number, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 24),
            ],
            if (_isNew) ...[
              const Text(
                'It is saved as a draft. You send it for approval afterwards.',
              ),
              const SizedBox(height: 24),
              ChoiceField(
                label: 'Project',
                value: _project,
                load: _projects,
                validator: validator('project_id', filled),
                onChanged: (project) => setState(() {
                  _project = project;
                  _costCentre = null; // CC codes belong to a project.
                }),
              ),
              const SizedBox(height: 16),
            ],
            ChoiceField(
              label: 'Department (optional)',
              value: _department,
              optional: true,
              load: (search) => repository.departments(companyId, search),
              validator: validator('department_id'),
              onChanged: (chosen) => setState(() => _department = chosen),
            ),
            const SizedBox(height: 16),
            ChoiceField(
              label: 'CC code',
              value: _costCentre,
              optional: true,
              enabled: _project != null,
              helper: _project == null
                  ? 'Choose the project first.'
                  : 'Needed before you can submit.',
              load: (search) =>
                  repository.costCentres(companyId, _project!.id, search),
              validator: validator('cost_centre_id'),
              onChanged: (chosen) => setState(() => _costCentre = chosen),
            ),
            const SizedBox(height: 16),
            DayField(
              label: 'Required by',
              value: _requiredDate,
              optional: true,
              helper: 'Needed before you can submit.',
              validator: validator('required_date'),
              onChanged: (day) => setState(() => _requiredDate = day),
            ),
            const SizedBox(height: 16),
            FixedChoiceField(
              label: 'Priority',
              value: _priority,
              options: priorities,
              onChanged: (value) => setState(() => _priority = value),
            ),
            const SizedBox(height: 16),
            PlainField(
              controller: _purpose,
              label: 'Purpose (optional)',
              maxLength: 500,
              validator: validator('purpose'),
            ),
            const SizedBox(height: 16),
            PlainField(
              controller: _remarks,
              label: 'Remarks (optional)',
              lines: 2,
              maxLength: 2000,
              validator: validator('remarks'),
            ),
            const SectionTitle('Items'),
            for (final (index, item) in _items.indexed) _itemCard(index, item),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
              onPressed: busy ? null : _editItem,
            ),
            _estimate(),
            const SizedBox(height: 16),
            SubmitButton(
              label: _isNew ? 'Save draft' : 'Save',
              busy: busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(int index, ItemDraft item) {
    final estimate = item.estimate;
    final errors = _itemErrors[index];
    final rate = item.taxRate.trim().isEmpty ? '' : ', GST ${item.taxRate}%';
    return LineCard(
      title: '${index + 1}. ${item.productName}',
      amount: estimate == null ? '—' : 'About ${formatNumber(estimate.total)}',
      lines: [
        '${item.quantity} ${item.unitCode} at ${item.price}$rate',
        item.description,
        item.specification,
      ],
      error: errors?.entries
          .map((entry) => '${describePath(entry.key)}: ${entry.value}')
          .join('\n'),
      onTap: busy ? null : () => _editItem(index),
      actions: [
        TextButton(
          onPressed: busy ? null : () => _editItem(index),
          child: Text('Change', semanticsLabel: 'Change line ${index + 1}'),
        ),
        TextButton(
          onPressed: busy ? null : () => _removeItem(index),
          child: Text('Remove', semanticsLabel: 'Remove line ${index + 1}'),
        ),
      ],
    );
  }

  Widget _estimate() {
    final lines = _items.map((item) => item.estimate).nonNulls;
    if (lines.isEmpty) return const SizedBox.shrink();
    String total(String Function(Estimate line) part) =>
        formatNumber(sumAmounts(lines.map(part)));
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Totals([
        ('Before GST', total((line) => line.net)),
        ('GST', total((line) => line.tax)),
        ('Estimated total', total((line) => line.total)),
      ], note: 'An estimate. The exact amounts are calculated when you save.'),
    );
  }
}
