import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../modules/approvals/screens/cover_screen.dart';
import '../../modules/approvals/screens/inbox_screen.dart';
import '../../modules/approvals/screens/new_cover_screen.dart';
import '../../modules/authentication/screens/forgot_password_screen.dart';
import '../../modules/authentication/screens/login_screen.dart';
import '../../modules/authentication/screens/splash_screen.dart';
import '../../modules/companies/screens/company_screen.dart';
import '../../modules/dashboard/screens/dashboard_screen.dart';
import '../../modules/documents/data/document.dart';
import '../../modules/documents/screens/document_screen.dart';
import '../../modules/documents/screens/documents_screen.dart';
import '../../modules/documents/screens/revision_screen.dart';
import '../../modules/profile/screens/change_password_screen.dart';
import '../../modules/profile/screens/devices_screen.dart';
import '../../modules/profile/screens/profile_screen.dart';
import '../../modules/projects/screens/project_screen.dart';
import '../../modules/projects/screens/projects_screen.dart';
import '../../modules/requisitions/screens/requisition_form_screen.dart';
import '../authentication/auth_controller.dart';
import '../widgets/home_shell.dart';
import '../widgets/state_views.dart';
import 'guard.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  final changes = ValueNotifier(ref.read(authControllerProvider));
  ref.listen(authControllerProvider, (_, next) => changes.value = next);

  final router = GoRouter(
    navigatorKey: root,
    initialLocation: Routes.home,
    refreshListenable: changes,
    redirect: (_, state) => guard(ref.read(authControllerProvider), state.uri),
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(),
      body: MessageView(
        icon: Icons.link_off,
        title: 'This page does not exist',
        actionLabel: 'Go to home',
        onAction: () => context.go(Routes.home),
      ),
    ),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.home),
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: Routes.company, builder: (_, _) => const CompanyScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.approvals,
                builder: (_, _) => const InboxScreen(),
                routes: [
                  GoRoute(
                    path: 'cover',
                    parentNavigatorKey: root,
                    builder: (_, _) => const CoverScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: root,
                        builder: (_, _) => const NewCoverScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.documents,
                builder: (_, _) => const DocumentsScreen(),
                routes: [
                  GoRoute(
                    path: 'new-requisition',
                    parentNavigatorKey: root,
                    builder: (_, _) => const NewRequisitionScreen(),
                  ),
                  GoRoute(
                    path: ':company/:type/:id',
                    parentNavigatorKey: root,
                    builder: (_, state) => DocumentScreen(_document(state)),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: root,
                        builder: (_, state) =>
                            EditRequisitionScreen(_document(state)),
                      ),
                      GoRoute(
                        path: 'revisions/:number',
                        parentNavigatorKey: root,
                        builder: (_, state) => RevisionScreen(
                          _document(state),
                          int.tryParse(state.pathParameters['number']!) ?? 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.projects,
                builder: (_, _) => const ProjectsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: root,
                    builder: (_, state) =>
                        ProjectScreen(projectId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'password',
                    parentNavigatorKey: root,
                    builder: (_, _) => const ChangePasswordScreen(),
                  ),
                  GoRoute(
                    path: 'devices',
                    parentNavigatorKey: root,
                    builder: (_, _) => const DevicesScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    changes.dispose();
  });
  return router;
});

DocumentRef _document(GoRouterState state) => (
  companyId: state.pathParameters['company']!,
  type: state.pathParameters['type']!,
  id: state.pathParameters['id']!,
);
