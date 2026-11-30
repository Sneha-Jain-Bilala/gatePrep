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

/// GoRouter provider synchronized with authentication state, with explicit
/// named routes for every page and sub-page in the application.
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
      final isAuthRoute = location == '/auth' ||
          location == '/auth/register' ||
          location == '/auth/forgot-password';
      if (!isAuthenticated) {
        return isAuthRoute ? null : '/auth';
      }
      if (isAuthRoute || location == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        name: 'splash',
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        name: 'auth',
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
        routes: [
          GoRoute(
            name: 'register',
            path: 'register',
            builder: (context, state) =>
                const AuthScreen(initialRegisterMode: true),
          ),
          GoRoute(
            name: 'forgotPassword',
            path: 'forgot-password',
            builder: (context, state) => ForgotPasswordScreen(
              initialEmail: state.uri.queryParameters['email'] ?? '',
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: 'home',
                path: '/home',
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: 'papers',
                path: '/papers',
                builder: (context, state) => const PapersScreen(),
                routes: [
                  GoRoute(
                    name: 'paperUpload',
                    path: 'upload',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const UploadPaperScreen(),
                  ),
                  GoRoute(
                    name: 'paperDetail',
                    path: ':paperId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => PaperDetailScreen(
                      paperId: state.pathParameters['paperId'] ?? '',
                    ),
                    routes: [
                      GoRoute(
                        name: 'questionReview',
                        path: 'review/:questionId',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => QuestionReviewScreen(
                          paperId: state.pathParameters['paperId'] ?? '',
                          questionId:
                              state.pathParameters['questionId'] ?? '',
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
                name: 'practice',
                path: '/practice',
                builder: (context, state) => PracticeHubScreen(
                  initialSubjectId: state.uri.queryParameters['subject'],
                  initialFilter: state.uri.queryParameters['filter'],
                ),
                routes: [
                  GoRoute(
                    name: 'practiceBookmarks',
                    path: 'bookmarks',
                    builder: (context, state) => const PracticeHubScreen(
                      initialFilter: 'bookmarked',
                    ),
                  ),
                  GoRoute(
                    name: 'practiceIncorrect',
                    path: 'incorrect',
                    builder: (context, state) => const PracticeHubScreen(
                      initialFilter: 'incorrect',
                    ),
                  ),
                  GoRoute(
                    name: 'practiceReview',
                    path: 'review',
                    builder: (context, state) => const PracticeHubScreen(
                      initialFilter: 'review',
                    ),
                  ),
                  GoRoute(
                    name: 'practiceUnattempted',
                    path: 'unattempted',
                    builder: (context, state) => const PracticeHubScreen(
                      initialFilter: 'unattempted',
                    ),
                  ),
                  GoRoute(
                    name: 'practiceSubject',
                    path: 'subject/:subjectId',
                    builder: (context, state) => PracticeHubScreen(
                      initialSubjectId: state.pathParameters['subjectId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: 'performance',
                path: '/performance',
                builder: (context, state) => const PerformanceScreen(),
                routes: [
                  GoRoute(
                    name: 'attemptHistory',
                    path: 'history',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const AttemptHistoryScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: 'profile',
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        name: 'questionAttempt',
        parentNavigatorKey: _rootNavigatorKey,
        path: '/question/:questionId',
        builder: (context, state) => QuestionAttemptScreen(
          questionId: state.pathParameters['questionId'] ?? '',
        ),
      ),
    ],
  );
});
