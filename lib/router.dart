import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/admin/admin_page.dart';
import 'pages/competition_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';

final appRouter = GoRouter(
  refreshListenable: GoRouterRefreshStream(Supabase.instance.client.auth.onAuthStateChange),
  routes: [
    GoRoute(path: '/', builder: (_, _) => const HomePage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
    GoRoute(
      path: '/admin',
      redirect: (_, _) => Supabase.instance.client.auth.currentSession == null ? '/login' : null,
      builder: (_, _) => const AdminPage(),
    ),
    for (final v in CompetitionView.values)
      GoRoute(
        path: '/${v.slug}',
        builder: (_, state) => CompetitionPage(view: v, competitionId: state.uri.queryParameters['c']),
      ),
  ],
);

/// Κάνει το router να ξαναελέγχει τα redirects όταν αλλάζει η σύνδεση.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _sub = stream.asBroadcastStream().listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
