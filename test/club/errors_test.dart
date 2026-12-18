import 'package:amatero/club/data/repositories/supabase_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('database errors become specific messages', () {
    test('position not allowed yet -> run SQL 0004', () {
      final f = postgrestFailure(
        '23514',
        'new row for relation "profiles" violates check constraint "profiles_position_check"',
        null,
      );
      expect(f.code, 'needs_migration_0004');
      expect(f.message, contains('0004'));
      expect(f.details, contains('profiles_position_check'));
    });

    test('missing column or function -> run SQL 0004/0005', () {
      for (final code in ['PGRST204', '42703', '42883', 'PGRST202']) {
        expect(postgrestFailure(code, 'x', null).code, 'needs_migration');
      }
    });

    test('player-profile columns or stats view missing -> run SQL 0008', () {
      final f = postgrestFailure(
        'PGRST204',
        "Could not find the 'height_cm' column of 'profiles' in the schema cache",
        null,
      );
      expect(f.code, 'needs_migration_0008');
      expect(f.message, contains('0008'));
      expect(
        postgrestFailure(
          'PGRST205',
          "Could not find the table 'public.member_season_stats'",
          null,
        ).code,
        'needs_migration_0008',
      );
    });

    test('duplicate shirt number', () {
      final f = postgrestFailure(
        '23505',
        'duplicate key value violates unique constraint "profiles_active_shirt_number_key"',
        null,
      );
      expect(f.code, 'duplicate_shirt_number');
    });

    test('guard trigger refusal', () {
      expect(
        postgrestFailure('42501', 'Only an admin…', null).code,
        'forbidden',
      );
    });

    test('unknown errors stay generic but keep the details', () {
      final f = postgrestFailure('XX000', 'boom', {'hint': 'h'});
      expect(f.code, 'database');
      expect(f.details, contains('XX000: boom'));
    });
  });

  test('missing Edge Function is named clearly', () {
    final f = functionMissing('manage-member HTTP 404');
    expect(f.code, 'function_missing');
    expect(f.message, contains('manage-member'));
  });
}
