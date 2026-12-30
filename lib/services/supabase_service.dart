import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  const SupabaseService(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) => _client.auth.signInWithPassword(email: email, password: password);

  Future<void> signOut() => _client.auth.signOut();

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) => _client.auth.signUp(
    email: email,
    password: password,
    data: {'full_name': fullName},
  );

  static Future<SupabaseService?> initialize({
    String url = const String.fromEnvironment('SUPABASE_URL'),
    String key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  }) async {
    if (url.isEmpty && key.isEmpty) return null;

    final origin = validateConfiguration(url, key);
    final instance = await Supabase.initialize(
      url: origin,
      publishableKey: key,
      debug: false,
    );
    return SupabaseService(instance.client);
  }

  static String validateConfiguration(String url, String key) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        !RegExp(r'^sb_publishable_[a-zA-Z0-9_-]+$').hasMatch(key)) {
      throw const FormatException(
        'Expected HTTPS project URL and publishable key.',
      );
    }

    return uri.origin;
  }

  /// An empty result still confirms that the REST endpoint responded.
  Future<bool> checkCatalog() async => (await readCatalog()).isNotEmpty;

  Future<List<Map<String, dynamic>>> readCatalog() => _client
      .from('applications')
      .select('id,name_en')
      .order('name_en', ascending: true)
      .timeout(const Duration(seconds: 10));
}
