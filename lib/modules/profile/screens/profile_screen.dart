import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/common.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _leaving = false;

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _reload() async {
    try {
      await _auth.reload();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _leave({
    required String title,
    required String message,
    required String action,
    required Future<void> Function() send,
  }) async {
    final sure = await confirm(
      context,
      title: title,
      message: message,
      action: action,
    );
    if (!sure || !mounted) return;
    setState(() => _leaving = true);
    try {
      await send();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn) return const Scaffold();
    final me = auth.me;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: AsyncPage(
        value: AsyncData(me),
        onRefresh: _reload,
        slivers: (me) => [
          SliverList.list(
            children: [
              const SizedBox(height: 8),
              Row(
                spacing: 12,
                children: [
                  Initials(me.fullName),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        me.fullName,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DetailRow('Email', me.email),
                      DetailRow('Phone', me.phone),
                      DetailRow('Company', auth.company?.name),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Security'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.key_outlined),
                      title: const Text('Change password'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.changePassword),
                    ),
                    ListTile(
                      leading: const Icon(Icons.devices_outlined),
                      title: const Text('Signed-in devices'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(Routes.devices),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: _leaving ? null : _logout,
                child: const Text('Log out'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _leaving ? null : _logoutEverywhere,
                child: const Text('Log out everywhere'),
              ),
              const SizedBox(height: 16),
              Text(
                'Version ${ref.watch(appConfigProvider).appVersion}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _logout() => _leave(
    title: 'Log out?',
    message: 'You will need your password to sign in again.',
    action: 'Log out',
    send: _auth.logout,
  );

  Future<void> _logoutEverywhere() => _leave(
    title: 'Log out everywhere?',
    message:
        'This signs you out on this phone and on every other phone and '
        'browser.',
    action: 'Log out everywhere',
    send: _auth.logoutEverywhere,
  );
}
