import 'package:go_router/go_router.dart';
import '../../screens/shell/shell_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/floors/floors_screen.dart';
import '../../screens/search/search_screen.dart';
import '../../screens/room_detail/room_detail_screen.dart';
import '../../screens/add_edit_item/add_edit_item_screen.dart';
import '../../screens/item_detail/item_detail_screen.dart';
import '../../screens/settings/settings_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => ShellScreen(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/floors', builder: (context, state) => const FloorsScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/search', builder: (context, state) => const SearchScreen()),
        ]),
      ],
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
  ],
);
