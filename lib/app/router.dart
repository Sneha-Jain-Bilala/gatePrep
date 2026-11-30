import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/analytics/presentation/performance_screen.dart';
import '../features/auth/data/auth_provider.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/dashboard/presentation/home_dashboard_screen.dart';
import '../features/papers/presentation/paper_detail_screen.dart';
import '../features/papers/presentation/papers_screen.dart';
import '../features/practice/presentation/practice_hub_screen.dart';
import '../features/practice/presentation/question_attempt_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../shared/widgets/main_shell_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// GoRouter provider synchronized with authentication state.
final routerProvider = Provider<GoRouter>((ref) {
  final isInitializing = ref.watch(
    authProvider.select((state) => state.isInitializing),
  );
  final isAuthenticated = ref.watch(
    authProvider.select((state) => state.isAuthenticated),
  );

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (isInitializing) {
        return location == '/splash' ? null : '/splash';
      }
      final loggingIn = location == '/auth';
      if (!isAuthenticated) {
        return loggingIn ? null : '/auth';
      }
      if (loggingIn || location == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/papers',
                builder: (context, state) => const PapersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (context, state) => PracticeHubScreen(
                  initialSubjectId: state.uri.queryParameters['subject'],
                  initialFilter: state.uri.queryParameters['filter'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/performance',
                builder: (context, state) => const PerformanceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/papers/:paperId',
        builder: (context, state) => PaperDetailScreen(
          paperId: state.pathParameters['paperId'] ?? '',
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/question/:questionId',
        builder: (context, state) => QuestionAttemptScreen(
          questionId: state.pathParameters['questionId'] ?? '',
        ),
      ),
    ],
  );
});
