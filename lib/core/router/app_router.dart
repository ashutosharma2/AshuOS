import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/design_gallery/presentation/design_gallery_screen.dart';
import '../../features/efforts/presentation/effort_screen.dart';
import '../../features/goals/presentation/goal_screen.dart';
import '../../features/goals/presentation/goals_screen.dart';
import '../../features/habits/presentation/habits_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/memories/presentation/memories_screen.dart';
import '../../features/numbers/presentation/number_screen.dart';
import '../../features/planner/presentation/plan_screen.dart';
import '../../features/planner/presentation/planner_settings_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/tasks/presentation/tasks_screen.dart';
import '../../features/vision/presentation/vision_screen.dart';
import '../../features/wake_up/presentation/wake_up_screen.dart';
import '../../features/year/domain/month_view.dart';
import '../../features/year/presentation/month_screen.dart';
import '../../features/year/presentation/year_screen.dart';
import '../shell/ashu_shell.dart';
import '../widgets/ashu_page.dart';
import '../widgets/ashu_states.dart';
import 'destinations.dart';

/// Addresses that are not one of the five main sections.
abstract final class AppRoutes {
  static final tasks = '${Destination.home.path}/tasks';
  static final vision = '${Destination.goals.path}/vision';
  static final year = '${Destination.goals.path}/year';
  static final history = '${Destination.profile.path}/history';
  static final wakeUp = '${Destination.profile.path}/morning';
  static final planner = '${Destination.profile.path}/plans';
  static final designGallery = '${Destination.profile.path}/design';

  static String goal(String id) =>
      '${Destination.goals.path}/${Uri.encodeComponent(id)}';

  /// The suggested plan for a goal.
  static String goalPlan(String id, {String? systemId}) => systemId == null
      ? '${goal(id)}/plan'
      : '${goal(id)}/plan?system=${Uri.encodeQueryComponent(systemId)}';

  /// One month of the year at a glance.
  static String month(DateTime month) => '$year/${monthKey(month)}';

  /// One number and its graph.
  static String number(String id) =>
      '${Destination.habits.path}/numbers/${Uri.encodeComponent(id)}';

  /// A project or a system.
  static String effort(String id) =>
      '${Destination.goals.path}/work/${Uri.encodeComponent(id)}';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Destination.home.path,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Destination.home.path),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AshuShell(navigationShell: shell),
        branches: [
          for (final item in Destination.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: item.path,
                  pageBuilder: (_, state) => NoTransitionPage(
                    key: state.pageKey,
                    child: _screenFor(item),
                  ),
                  routes: [
                    if (item == Destination.home)
                      GoRoute(
                        path: 'tasks',
                        builder: (_, _) => const Scaffold(body: TasksScreen()),
                      ),
                    if (item == Destination.goals) ...[
                      // Before the goals, or they would be taken for one.
                      GoRoute(
                        path: 'vision',
                        builder: (_, _) => const VisionScreen(),
                      ),
                      GoRoute(
                        path: 'year',
                        builder: (_, _) => const Scaffold(body: YearScreen()),
                        routes: [
                          GoRoute(
                            path: ':month',
                            builder: (_, state) => Scaffold(
                              body: MonthScreen(
                                monthKey: state.pathParameters['month']!,
                              ),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'work/:id',
                        builder: (_, state) => Scaffold(
                          body: EffortScreen(
                            effortId: state.pathParameters['id']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (_, state) => Scaffold(
                          body: GoalScreen(goalId: state.pathParameters['id']!),
                        ),
                        routes: [
                          GoRoute(
                            path: 'plan',
                            builder: (_, state) => Scaffold(
                              body: PlanScreen(
                                goalId: state.pathParameters['id']!,
                                systemId: state.uri.queryParameters['system'],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (item == Destination.habits)
                      GoRoute(
                        path: 'numbers/:id',
                        builder: (_, state) => Scaffold(
                          body: NumberScreen(
                            measureId: state.pathParameters['id']!,
                          ),
                        ),
                      ),
                    if (item == Destination.profile) ...[
                      GoRoute(
                        path: 'history',
                        builder: (_, _) =>
                            const Scaffold(body: HistoryScreen()),
                      ),
                      GoRoute(
                        path: 'morning',
                        builder: (_, _) => const Scaffold(body: WakeUpScreen()),
                      ),
                      GoRoute(
                        path: 'plans',
                        builder: (_, _) =>
                            const Scaffold(body: PlannerSettingsScreen()),
                      ),
                      GoRoute(
                        path: 'design',
                        builder: (_, _) =>
                            const Scaffold(body: DesignGalleryScreen()),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    ],
    errorBuilder: (context, _) => Scaffold(
      body: AshuPage(
        title: 'Page not found',
        children: [
          AshuErrorState(
            title: 'There is nothing at this address',
            message: 'Go back to Home to carry on.',
            retryLabel: 'Go to Home',
            onRetry: () => context.go(Destination.home.path),
          ),
        ],
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

Widget _screenFor(Destination item) => switch (item) {
  Destination.home => const HomeScreen(),
  Destination.goals => const GoalsScreen(),
  Destination.habits => const HabitsScreen(),
  Destination.memories => const MemoriesScreen(),
  Destination.profile => const ProfileScreen(),
};
