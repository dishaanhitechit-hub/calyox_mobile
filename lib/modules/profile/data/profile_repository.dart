import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import 'signed_in_device.dart';

class ProfileRepository {
  const ProfileRepository(this._api);

  final ApiClient _api;

  /// The server also signs out every other device.
  Future<void> changePassword({
    required String current,
    required String next,
  }) => _api.post(
    '/api/auth/change-password',
    body: {'current_password': current, 'new_password': next},
  );

  Future<List<SignedInDevice>> devices() =>
      _api.getList('/api/auth/sessions', SignedInDevice.fromJson);

  Future<void> signOutDevice(String id) =>
      _api.delete('/api/auth/sessions/${Uri.encodeComponent(id)}');
}

final profileRepositoryProvider = Provider(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);
