import 'package:supabase_flutter/supabase_flutter.dart';
import '../analysis/models.dart';
import '../analysis/supabase_analysis_service.dart';

class SupabaseService {
  const SupabaseService(this._client);

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthChangeEvent> get authChanges =>
      _client.auth.onAuthStateChange.map((state) => state.event);

  DateTime? get sessionExpiry {
    final seconds = _client.auth.currentSession?.expiresAt;
    return seconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
  }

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

  Future<String?> policyUrlFor(String application, PolicyType policy) async {
    final column = policy == PolicyType.privacy ? 'privacy_policy_url' : 'terms_url';
    final row = await _client.from('applications').select(column)
        .ilike('name_en', application).maybeSingle();
    final value = row?[column];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  Future<void> saveReport(String id) async {
    await _client.from('saved_reports').upsert(
      {'analysis_id': id},
      onConflict: 'analysis_id',
      ignoreDuplicates: true,
    );
  }

  Future<void> removeReport(String id) async {
    await _client.from('saved_reports').delete().eq('analysis_id', id);
  }

  Future<List<(AnalysisReport, DateTime)>> savedReports() async {
    final rows = await _client
        .from('saved_reports')
        .select(
          'saved_at,analyses(*,applications(name_en),analysis_summary(*),report_sections(*),privacy_concerns(*),policy_evidence(*),decision_guidance(*),analysis_issues(*))',
        )
        .order('saved_at', ascending: false);
    final analyses = <Map<String, dynamic>>[
      for (final row in rows)
        if (row['analyses'] is Map)
          Map<String, dynamic>.from(row['analyses'] as Map)
        else if (row['analyses'] is List &&
            (row['analyses'] as List).isNotEmpty &&
            (row['analyses'] as List).first is Map)
          Map<String, dynamic>.from((row['analyses'] as List).first as Map),
    ];
    if (analyses.isNotEmpty) {
      final ids = analyses.map((a) => a['id'] as String).toList();
      final evidenceRows = await _client
          .from('policy_evidence')
          .select('*')
          .inFilter('analysis_id', ids);
      final evidenceByAnalysis = <String, List<dynamic>>{};
      for (final item in evidenceRows) {
        final evidence = Map<String, dynamic>.from(item);
        (evidenceByAnalysis[evidence['analysis_id'] as String] ??= [])
            .add(evidence);
      }
      for (final analysis in analyses) {
        final embedded = analysis['policy_evidence'];
        if (embedded is! List || embedded.isEmpty) {
          analysis['policy_evidence'] =
              evidenceByAnalysis[analysis['id'] as String] ?? const [];
        }
      }
    }
    var analysisIndex = 0;
    return [
      for (final row in rows)
        if (row['analyses'] != null)
          _decodeSaved(
            Map<String, dynamic>.from(row),
            analyses[analysisIndex++],
          ),
    ];
  }

  (AnalysisReport, DateTime) _decodeSaved(
    Map<String, dynamic> row,
    Map<String, dynamic> a,
  ) {
    Map<String, dynamic> object(dynamic value, String field) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      if (value is List && value.isNotEmpty && value.first is Map) {
        return Map<String, dynamic>.from(value.first as Map);
      }
      throw FormatException('Saved report is missing $field.');
    }

    List<dynamic> ordered(String key) =>
        (a[key] is List ? List<dynamic>.from(a[key] as List) : <dynamic>[])..sort(
          (x, y) => ((x['position'] ?? x['concern_position']) as int).compareTo(
            (y['position'] ?? y['concern_position']) as int,
          ),
        );
    final guidance = a['decision_guidance'];
    final application = a['custom_application_name'] ??
        object(a['applications'], 'application')['name_en'];
    final report = SupabaseAnalysisService.decodeReport({
      'id': a['id'],
      'application': application,
      'policy_type': a['policy_type'],
      'source_document': {
        'source_type': a['source_type'],
        'url': a['source_url'],
        'verified': a['verified'],
        'version': a['document_version'],
        'published_at': a['published_at'],
        'retrieved_at': a['retrieved_at'],
      },
      'analysis': {
        'status': a['status'] == 'complete' ? 'success' : 'partial',
        'analysis_summary': ordered('analysis_summary'),
        'report_sections': ordered('report_sections'),
        'privacy_concerns': ordered('privacy_concerns'),
        'policy_evidence': ordered('policy_evidence'),
        'issues': ordered('analysis_issues'),
        'decision_guidance': guidance is List
            ? (guidance.isEmpty ? null : guidance.first)
            : guidance,
      },
    });
    return (report, DateTime.parse(row['saved_at'] as String));
  }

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

  Future<List<Map<String, dynamic>>> readApplications() => _client
      .from('applications')
      .select('name_en,name_ar,category_en,category_ar')
      .order('name_en', ascending: true)
      .timeout(const Duration(seconds: 10));

  Future<List<Map<String, dynamic>>> readCatalog() => _client
      .from('applications')
      .select('id,name_en')
      .order('name_en', ascending: true)
      .timeout(const Duration(seconds: 10));
}
