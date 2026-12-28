import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/dates.dart';
import '../data/profile_repository.dart';
import '../data/signed_in_device.dart';
import '../providers/devices_provider.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  String? _ending;

  Future<void> _signOut(SignedInDevice device) async {
    final sure = await confirm(
      context,
      title: 'Sign out this device?',
      message: '${device.name} will need the password to sign in again.',
      action: 'Sign out',
    );
    if (!sure || !mounted) return;
    setState(() => _ending = device.id);
    try {
      await ref.read(profileRepositoryProvider).signOutDevice(device.id);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) {
        setState(() => _ending = null);
        ref.invalidate(devicesProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Signed-in devices')),
    body: AsyncPage(
      value: ref.watch(devicesProvider),
      onRefresh: () => ref.refresh(devicesProvider.future),
      slivers: (devices) => [
        SliverList.separated(
          itemCount: devices.length,
          itemBuilder: (_, index) => _card(devices[index]),
          separatorBuilder: (_, _) => const SizedBox(height: 8),
        ),
      ],
    ),
  );

  Widget _card(SignedInDevice device) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(device.isPhone ? Icons.smartphone : Icons.computer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  device.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Last active ${formatDateTime(device.lastUsed)}'),
          if (device.ipAddress case final address?) Text('IP address $address'),
          const SizedBox(height: 8),
          if (device.isCurrent)
            const Tag('This device')
          else
            TextButton(
              onPressed: _ending == null ? () => _signOut(device) : null,
              child: const Text('Sign out'),
            ),
        ],
      ),
    ),
  );
}
