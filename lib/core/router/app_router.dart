import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import '../../core/constants/app_constants.dart';
import '../../screens/shell/shell_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/floors/floors_screen.dart';
import '../../screens/search/search_screen.dart';
import '../../screens/activity_log/activity_log_screen.dart';
import '../../screens/room_detail/room_detail_screen.dart';
import '../../screens/add_edit_item/add_edit_item_screen.dart';
import '../../screens/item_detail/item_detail_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/household/household_screen.dart';
import '../../screens/onboarding/onboarding_screen.dart';
import '../../screens/sync/conflict_resolution_screen.dart';
import '../../screens/sync/discovery_diagnostics_screen.dart';
import '../../screens/sync/join_household_screen.dart';
import '../../screens/utilities/utilities_screen.dart';
import '../../screens/shopping_list/shopping_list_screen.dart';
import '../../screens/lending/lending_screen.dart';
import '../../screens/lending/lending_detail_screen.dart';
import '../../screens/moving/moving_screen.dart';
import '../../screens/tasks/tasks_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/chores/chore_board_screen.dart';
import '../../screens/chores/add_chore_screen.dart';
import '../../screens/chores/chore_detail_screen.dart';
import '../../screens/chores/leaderboard_screen.dart';
import '../../screens/safety/home_safety_screen.dart';
import '../../screens/safety/safety_item_detail_screen.dart';
import '../../screens/emergency/emergency_info_screen.dart';
import '../../screens/emergency/edit_household_emergency_screen.dart';
import '../../screens/emergency/edit_member_profile_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    try {
      final box = Hive.box(AppConstants.settingsBox);
      final onboardingDone =
          box.get(AppConstants.onboardingCompleteKey, defaultValue: false)
              as bool;
      final isOnboarding = state.uri.path == '/onboarding';
      if (!onboardingDone && !isOnboarding) {
        return '/onboarding';
      }
      if (onboardingDone && isOnboarding) {
        return '/';
      }
    } catch (_) {
      // Box not open yet — allow navigation to proceed
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => ShellScreen(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/',
              builder: (context, state) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/floors',
              builder: (context, state) => const FloorsScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/utilities',
            builder: (context, state) => const UtilitiesScreen(),
            routes: [
              GoRoute(
                  path: 'shopping',
                  builder: (ctx, st) => const ShoppingListScreen()),
              GoRoute(
                path: 'lending',
                builder: (ctx, st) => const LendingScreen(),
                routes: [
                  GoRoute(
                    path: ':lendingId',
                    builder: (context, state) => LendingDetailScreen(
                        lendingId:
                            state.pathParameters['lendingId']!),
                  ),
                ],
              ),
              GoRoute(
                  path: 'moving',
                  builder: (ctx, st) => const MovingScreen()),
              GoRoute(
                  path: 'tasks',
                  builder: (ctx, st) => const TasksScreen()),
              GoRoute(
                path: 'chores',
                builder: (ctx, st) => const ChoreBoardScreen(),
                routes: [
                  GoRoute(
                      path: 'add',
                      builder: (ctx, st) => const AddChoreScreen()),
                  GoRoute(
                    path: ':choreId',
                    builder: (ctx, st) => ChoreDetailScreen(
                        choreId: st.pathParameters['choreId']!),
                  ),
                  GoRoute(
                      path: 'leaderboard',
                      builder: (ctx, st) => const LeaderboardScreen()),
                ],
              ),
              GoRoute(
                path: 'safety',
                builder: (ctx, st) => const HomeSafetyScreen(),
                routes: [
                  GoRoute(
                    path: ':safetyItemId',
                    builder: (ctx, st) => SafetyItemDetailScreen(
                        itemId: st.pathParameters['safetyItemId']!),
                  ),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/activity',
              builder: (context, state) =>
                  const ActivityLogScreen()),
        ]),
      ],
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) => const SearchScreen(),
    ),
    GoRoute(
      path: '/room/:roomId',
      builder: (context, state) =>
          RoomDetailScreen(roomId: state.pathParameters['roomId']!),
    ),
    GoRoute(
      path: '/item/add',
      builder: (context, state) => AddEditItemScreen(
        roomId: state.uri.queryParameters['roomId'],
        floorId: state.uri.queryParameters['floorId'],
      ),
    ),
    GoRoute(
      path: '/item/:itemId',
      builder: (context, state) =>
          ItemDetailScreen(itemId: state.pathParameters['itemId']!),
    ),
    GoRoute(
      path: '/item/:itemId/edit',
      builder: (context, state) => AddEditItemScreen(
        itemId: state.pathParameters['itemId'],
      ),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/household',
      builder: (context, state) => const HouseholdScreen(),
    ),
    GoRoute(
      path: '/emergency',
      builder: (context, state) => const EmergencyInfoScreen(),
    ),
    GoRoute(
      path: '/emergency/edit-household',
      builder: (context, state) => const EditHouseholdEmergencyScreen(),
    ),
    GoRoute(
      path: '/emergency/edit-member/:userId',
      builder: (context, state) => EditMemberProfileScreen(
          userId: state.pathParameters['userId']!),
    ),
    GoRoute(
      path: '/sync/conflicts',
      builder: (context, state) => const ConflictResolutionScreen(),
    ),
    GoRoute(
      path: '/sync/join',
      builder: (context, state) => const JoinHouseholdScreen(),
    ),
    GoRoute(
      path: '/sync/diagnostics',
      builder: (context, state) => const DiscoveryDiagnosticsScreen(),
    ),
  ],
);
