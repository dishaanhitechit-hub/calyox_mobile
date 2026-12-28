import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/authentication/me.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/search_box.dart';
import '../../../core/widgets/state_views.dart';
import '../providers/company_list_provider.dart';

/// Chooses the company to work in, after sign-in or to switch.
class CompanyScreen extends ConsumerWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    // The router is already leaving this screen.
    if (auth is! SignedIn) return const Scaffold();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose a company'),
        actions: [
          if (auth.company == null)
            TextButton(
              onPressed: ref.read(authControllerProvider.notifier).logout,
              child: const Text('Log out'),
            ),
        ],
      ),
      body: auth.me.isSuperAdmin
          ? _AllCompanies(selectedId: auth.company?.id)
          : AsyncPage(
              value: AsyncData(auth.me.memberships),
              onRefresh: ref.read(authControllerProvider.notifier).reload,
              slivers: (memberships) => [
                if (memberships.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: MessageView(
                      icon: Icons.domain_disabled_outlined,
                      title: 'No company yet',
                      message:
                          'Your account is not part of an active company. Ask '
                          'your administrator to add you, then pull down to '
                          'check again.',
                    ),
                  )
                else
                  SliverList.separated(
                    itemCount: memberships.length,
                    itemBuilder: (_, index) => _CompanyCard(
                      memberships[index].company,
                      selectedId: auth.company?.id,
                    ),
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                  ),
              ],
            ),
    );
  }
}

class _AllCompanies extends ConsumerStatefulWidget {
  const _AllCompanies({required this.selectedId});

  final String? selectedId;

  @override
  ConsumerState<_AllCompanies> createState() => _AllCompaniesState();
}

class _AllCompaniesState extends ConsumerState<_AllCompanies> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final provider = companyListProvider(_search);
    return Column(
      children: [
        SearchBox(
          hint: 'Search by name or code',
          onSearch: (text) => setState(() => _search = text),
        ),
        Expanded(
          child: PagedPage(
            value: ref.watch(provider),
            onRefresh: () => ref.refresh(provider.future),
            onLoadMore: () => ref.read(provider.notifier).loadMore(),
            itemBuilder: (company) =>
                _CompanyCard(company, selectedId: widget.selectedId),
            empty: MessageView(
              icon: Icons.domain_outlined,
              title: _search.isEmpty
                  ? 'No companies yet'
                  : 'No company matches your search',
            ),
          ),
        ),
      ],
    );
  }
}

class _CompanyCard extends ConsumerWidget {
  const _CompanyCard(this.company, {required this.selectedId});

  final CompanyRef company;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = company.id == selectedId;
    return Card(
      child: ListTile(
        title: Text(company.name),
        subtitle: Text(company.code),
        selected: selected,
        trailing: Icon(selected ? Icons.check : Icons.chevron_right),
        onTap: () async {
          await ref
              .read(authControllerProvider.notifier)
              .selectCompany(company);
          if (context.mounted) context.go(Routes.home);
        },
      ),
    );
  }
}
