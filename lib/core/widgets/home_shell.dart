import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../modules/approvals/providers/approval_providers.dart';
import '../authentication/auth_controller.dart';
import '../authentication/auth_state.dart';

/// The bottom navigation around the main screens.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // New work arrives while nothing is tapped here.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _count();
        _watch();
      },
      onPause: () => _timer?.cancel(),
    );
    _watch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _watch() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _count());
  }

  void _count() => ref.invalidate(inboxCountProvider);

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final waiting = auth is SignedIn
        ? ref.watch(inboxCountProvider(auth.me.id)).value ?? 0
        : 0;
    final shell = widget.shell;
    return Scaffold(
      body: shell,
      // Five names fit side by side only at normal size. Holding one down shows
      // it in large text.
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1,
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Badge.count(
                  count: waiting,
                  isLabelVisible: waiting > 0,
                  child: const Icon(Icons.task_alt),
                ),
                label: 'Approvals',
                tooltip: waiting > 0 ? 'Approvals, $waiting waiting' : null,
              ),
              const NavigationDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description),
                label: 'Documents',
              ),
              const NavigationDestination(
                icon: Icon(Icons.apartment_outlined),
                selectedIcon: Icon(Icons.apartment),
                label: 'Projects',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
