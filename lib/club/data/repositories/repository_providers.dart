import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/config/env.dart';
import '../../features/auth/auth_controller.dart';
import '../models/member.dart';
import 'mock_repository.dart';
import 'read_only_backend.dart';
import 'repositories.dart';
import 'supabase_repository.dart';

/// Supabase when env.json has credentials, otherwise the in-memory mock
/// (debug builds and tests only). main.dart initialises Supabase first.
final backendProvider = Provider<Backend>((ref) {
  if (Env.hasSupabase) return SupabaseRepository(Supabase.instance.client);
  if (kReleaseMode) {
    // ClubApp shows ConfigMissingScreen instead of getting here.
    throw StateError('Release build without SUPABASE_URL / key');
  }
  return MockRepository(DateTime.now());
});

/// The backend for club data. A spectator (read-only demo account) gets a
/// [ReadOnlyBackend]: reads work, every write is refused.
final dataBackendProvider = Provider<Backend>((ref) {
  final backend = ref.watch(backendProvider);
  final spectator = ref.watch(
    authControllerProvider.select(
      (m) => m?.permissionLevel == PermissionLevel.spectator,
    ),
  );
  return spectator ? ReadOnlyBackend(backend) : backend;
});

// Login itself never depends on the member (authControllerProvider reads it).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(backendProvider),
);

final memberRepositoryProvider = Provider<MemberRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final trainingRepositoryProvider = Provider<TrainingRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final rulesRepositoryProvider = Provider<RulesRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final equipmentRepositoryProvider = Provider<EquipmentRepository>(
  (ref) => ref.watch(dataBackendProvider),
);
