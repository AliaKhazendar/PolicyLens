import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'live public catalog contains exactly the seven PolicyLens apps',
    () async {
      const url = String.fromEnvironment('SUPABASE_URL');
      const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
      if (url.isEmpty || key.isEmpty) {
        fail('Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via Dart defines.');
      }
      final client = SupabaseClient(
        SupabaseService.validateConfiguration(url, key),
        key,
        accessToken: () async => null,
      );
      addTearDown(client.dispose);
      final rows = await SupabaseService(client).readCatalog();
      final names = rows.map((row) => row['name_en']).toList();
      expect(rows, hasLength(7));
      expect(names, unorderedEquals(demoApplications.map((app) => app.name)));
      expect(rows.map((row) => row['id'] as String).toSet(), hasLength(7));
      printOnFailure('Received ${rows.length} rows.');
      // ignore: avoid_print
      print('Verified ${rows.length} applications: ${names.join(', ')}');
    },
  );
}
