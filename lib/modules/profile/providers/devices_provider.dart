import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/auth_controller.dart';
import '../data/profile_repository.dart';
import '../data/signed_in_device.dart';

final devicesProvider = FutureProvider.autoDispose<List<SignedInDevice>>((ref) {
  ref.requireScope();
  return ref.watch(profileRepositoryProvider).devices();
});
