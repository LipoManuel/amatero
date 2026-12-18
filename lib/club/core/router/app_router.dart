import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/auth/set_password_screen.dart';
import '../../features/equipment/equipment_items_screen.dart';
import '../../features/equipment/equipment_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/lineup/lineup_view_screen.dart';
import '../../features/manage/cup/cup_admin_screen.dart';
import '../../features/manage/announcements/manage_announcements_screen.dart';
import '../../features/manage/manage_hub_screen.dart';
import '../../features/manage/matches/manage_matches_screen.dart';
import '../../features/manage/members/members_screen.dart';
import '../../features/manage/opponents/opponents_screen.dart';
import '../../features/manage/rules/rules_editor_screen.dart';
import '../../features/manage/settings/club_settings_screen.dart';
import '../../features/manage/standings/standings_editor_screen.dart';
import '../../features/manage/trainings/manage_trainings_screen.dart';
import '../../features/matches/matches_screen.dart';
import '../../features/player/player_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/rules/rules_providers.dart';
import '../../features/rules/rules_screen.dart';
import '../../features/team/team_screen.dart';
import '../../features/training/training_screen.dart';
import '../permissions/permissions.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const loading = '/loading';
  static const setPassword = '/set-password';
  static const home = '/home';
  static const team = '/team';
  static const training = '/training';
  static const matches = '/matches';
  static const equipment = '/equipment';
  static const profile = '/profile';
  static const rules = '/rules';
  static const manage = '/manage';
  static const manageMembers = '/manage/members';
  static const manageTrainings = '/manage/trainings';
  static const manageMatches = '/manage/matches';
  static const manageOpponents = '/manage/opponents';
  static const manageStandings = '/manage/standings';
  static const manageCup = '/manage/cup';
  static const manageAnnouncements = '/manage/announcements';
  static const manageRules = '/manage/rules';
  static const manageSettings = '/manage/settings';
  static const manageEquipment = '/manage/equipment';

  /// A player's card (profile page).
  static String player(String memberId) => '/player/$memberId';

  /// What a player has received from the club (coach/admin).
  static String playerEquipment(String memberId) =>
      '/player/$memberId/equipment';

  /// The squad and starting eleven of a match.
  static String lineup(String matchId) => '/match/$matchId/lineup';
}

final routerProvider = Provider<GoRouter>((ref) {
  // Re-runs the redirect when login, password setup or rules status change.
  final refresh = ValueNotifier<int>(0);
  void bump() => refresh.value++;
  ref.listen(authControllerProvider, (_, _) => bump());
  ref.listen(passwordSetupProvider, (_, _) => bump());
  ref.listen(rulesAcceptedStatusProvider, (_, _) => bump());
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final member = ref.read(authControllerProvider);
      final loggedIn = member != null;

      // 1. Logged out: only the login screen.
      if (!loggedIn) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      // 2. Invite/reset link or temporary password: choose a password first.
      if (ref.read(passwordSetupProvider) || member.mustChangePassword) {
        return location == AppRoutes.setPassword ? null : AppRoutes.setPassword;
      }

      // 3. The current rules must be accepted before anything else.
      final accepted = ref.read(rulesAcceptedStatusProvider);
      if (accepted == false) {
        return location == AppRoutes.rules ? null : AppRoutes.rules;
      }

      // Just logged in and the rules check is still loading: wait on a
      // splash screen instead of guessing.
      final arriving =
          location == AppRoutes.login ||
          location == AppRoutes.setPassword ||
          location == AppRoutes.loading;
      if (arriving && accepted == null) {
        return location == AppRoutes.loading ? null : AppRoutes.loading;
      }
      if (arriving) return AppRoutes.home;

      // 4. Management is for admins and coaches.
      if (location.startsWith(AppRoutes.manage) &&
          !canOpenManagement(member.permissionLevel)) {
        return AppRoutes.home;
      }
      // The kinds of kit are the admin's; another player's kit is for
      // coach and admin.
      if (location == AppRoutes.manageEquipment &&
          !member.can(AppAction.manageEquipment)) {
        return AppRoutes.home;
      }
      if (location.startsWith('/player/') &&
          location.endsWith('/equipment') &&
          !member.can(AppAction.viewAllEquipment)) {
        return AppRoutes.equipment;
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AppRoutes.loading, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.setPassword,
        builder: (_, _) => const SetPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          _branch(AppRoutes.home, const HomeScreen()),
          _branch(AppRoutes.team, const TeamScreen()),
          _branch(AppRoutes.training, const TrainingScreen()),
          _branch(AppRoutes.matches, const MatchesScreen()),
          _branch(AppRoutes.equipment, const EquipmentScreen()),
          _branch(AppRoutes.profile, const ProfileScreen()),
        ],
      ),
      GoRoute(path: AppRoutes.rules, builder: (_, _) => const RulesScreen()),
      GoRoute(
        path: '/player/:id',
        builder: (_, state) =>
            PlayerProfileScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/player/:id/equipment',
        builder: (_, state) =>
            PlayerEquipmentScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/match/:id/lineup',
        builder: (_, state) =>
            LineupViewScreen(matchId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.manage,
        builder: (_, _) => const ManageHubScreen(),
        routes: [
          GoRoute(path: 'members', builder: (_, _) => const MembersScreen()),
          GoRoute(
            path: 'trainings',
            builder: (_, _) => const ManageTrainingsScreen(),
          ),
          GoRoute(
            path: 'matches',
            builder: (_, _) => const ManageMatchesScreen(),
          ),
          GoRoute(
            path: 'opponents',
            builder: (_, _) => const OpponentsScreen(),
          ),
          GoRoute(
            path: 'standings',
            builder: (_, _) => const StandingsEditorScreen(),
          ),
          GoRoute(path: 'cup', builder: (_, _) => const CupAdminScreen()),
          GoRoute(
            path: 'announcements',
            builder: (_, _) => const ManageAnnouncementsScreen(),
          ),
          GoRoute(path: 'rules', builder: (_, _) => const RulesEditorScreen()),
          GoRoute(
            path: 'settings',
            builder: (_, _) => const ClubSettingsScreen(),
          ),
          GoRoute(
            path: 'equipment',
            builder: (_, _) => const EquipmentItemsScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);
