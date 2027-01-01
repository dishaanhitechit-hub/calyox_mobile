import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/format/decimal.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/filters.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/search_box.dart';
import '../../../core/widgets/state_views.dart';
import '../../projects/data/project_repository.dart';
import '../data/document.dart';
import '../data/document_wording.dart';
import '../providers/document_providers.dart';

/// All documents, with a tab for each type this person may see.
class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(sessionScopeProvider);
    if (scope == null) return const Scaffold();
    final rights = ref.watch(permissionsProvider).value ?? const Permissions();
    final kinds = [
      DocumentKind.all,
      if (rights.allowsAnywhere('requisitions.view')) DocumentKind.requisitions,
      if (rights.allowsAnywhere('purchase_orders.view'))
        DocumentKind.purchaseOrders,
    ];
    return DefaultTabController(
      // Another company starts with its own tabs and filters.
      key: ValueKey((scope.companyId, kinds.length)),
      length: kinds.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Documents'),
          bottom: kinds.length == 1
              ? null
              : TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final kind in kinds) Tab(text: kind.label)],
                ),
        ),
        floatingActionButton: rights.allowsAnywhere('requisitions.create')
            ? FloatingActionButton.extended(
                icon: const Icon(Icons.add),
                label: const Text('Requisition'),
                tooltip: 'Add requisition',
                onPressed: () => context.push(Routes.newRequisition),
              )
            : null,
        body: TabBarView(
          children: [
            for (final kind in kinds)
              _DocumentList(kind: kind, companyId: scope.companyId),
          ],
        ),
      ),
    );
  }
}

class _DocumentList extends ConsumerStatefulWidget {
  const _DocumentList({required this.kind, required this.companyId});

  final DocumentKind kind;
  final String companyId;

  @override
  ConsumerState<_DocumentList> createState() => _DocumentListState();
}

class _DocumentListState extends ConsumerState<_DocumentList>
    with AutomaticKeepAliveClientMixin {
  String _search = '';
  String? _type;
  String? _status;
  String? _priority;
  Choice? _project;
  bool _mine = false;

  @override
  bool get wantKeepAlive => true;

  bool get _filtered =>
      _search.isNotEmpty ||
      _type != null ||
      _status != null ||
      _priority != null ||
      _project != null ||
      _mine;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final kind = widget.kind;
    final types =
        ref.watch(documentTypesProvider(widget.companyId)).value ?? const {};
    final provider = documentListProvider((
      companyId: widget.companyId,
      kind: kind,
      search: _search,
      type: _type,
      status: _status,
      projectId: _project?.id,
      priority: _priority,
      mine: _mine,
    ));
    return Column(
      children: [
        const SizedBox(height: 8),
        SearchBox(
          hint: kind.searchHint,
          onSearch: (text) => setState(() => _search = text),
        ),
        FilterRow(
          children: [
            if (kind == DocumentKind.all && types.isNotEmpty)
              _fixed(
                'Type',
                _type,
                types,
                (value) => setState(() => _type = value),
              ),
            _fixed(
              'Status',
              _status,
              kind.statuses,
              (value) => setState(() => _status = value),
            ),
            if (kind == DocumentKind.requisitions)
              _fixed(
                'Priority',
                _priority,
                priorities,
                (value) => setState(() => _priority = value),
              ),
            PickFilter(
              label: 'Project',
              chosen: _project?.label,
              onClear: () => setState(() => _project = null),
              pick: _pickProject,
            ),
            ToggleFilter(
              label: 'Created by me',
              value: _mine,
              onChanged: (value) => setState(() => _mine = value),
            ),
          ],
        ),
        Expanded(
          child: PagedPage(
            hasFloatingButton: true,
            value: ref.watch(provider),
            onRefresh: () => ref.refresh(provider.future),
            onLoadMore: () => ref.read(provider.notifier).loadMore(),
            itemBuilder: (row) => _DocumentCard(row, widget.companyId),
            empty: _filtered
                ? const MessageView(
                    icon: Icons.search_off,
                    title: 'Nothing matches',
                    message: 'Change the search or remove a filter.',
                  )
                : MessageView(
                    icon: Icons.description_outlined,
                    title: switch (kind) {
                      DocumentKind.all => 'No documents yet',
                      DocumentKind.requisitions => 'No requisitions yet',
                      DocumentKind.purchaseOrders => 'No purchase orders yet',
                    },
                    message: switch (kind) {
                      DocumentKind.all =>
                        'Documents such as requisitions show up here once '
                            'someone creates them.',
                      DocumentKind.requisitions =>
                        'A requisition says what a project needs. After '
                            'approval it is ordered.',
                      DocumentKind.purchaseOrders =>
                        'They are made from approved requisitions, in the '
                            'web app.',
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _fixed(
    String label,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> onChanged,
  ) => PickFilter(
    label: label,
    chosen: options[value],
    onClear: () => onChanged(null),
    pick: () async {
      final chosen = await pickFixed(context, title: label, options: options);
      if (chosen != null && mounted) onChanged(chosen);
    },
  );

  Future<void> _pickProject() async {
    final repository = ref.read(projectRepositoryProvider);
    final chosen = await choose(
      context,
      title: 'Project',
      load: (search) => repository.choices(widget.companyId, search),
    );
    if (chosen != null && mounted) setState(() => _project = chosen);
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard(this.row, this.companyId);

  final DocumentRow row;
  final String companyId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final document = row.document;
    final urgent = row.priority == 'URGENT';
    return Card(
      child: InkWell(
        onTap: () => context.push(
          Routes.document((
            companyId: companyId,
            type: document.type,
            id: document.id,
          )),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(document.number, style: theme.textTheme.titleMedium),
              if (row.subtitle case final subtitle?) Text(subtitle),
              Text(
                [
                  document.projectName,
                  formatAmount(document.amount, document.currency),
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  statusTag(document.status),
                  if (urgent || row.priority == 'HIGH')
                    Tag(
                      priorities[row.priority]!,
                      tone: urgent ? Tone.bad : Tone.warning,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
