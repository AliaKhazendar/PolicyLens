import 'package:supabase_flutter/supabase_flutter.dart';
import 'analysis_service.dart';
import 'models.dart';

class MissingPolicyTextException implements Exception {
  const MissingPolicyTextException();
}

/// Maps the Edge Function response envelope into the app's report model.
class SupabaseAnalysisService implements AnalysisService {
  SupabaseAnalysisService(this.client);
  final SupabaseClient client;
  int _lookupEpoch = 0;

  // A catalog lookup can outlive sign-out, even if the same user signs back in.
  void invalidatePendingLookups() => _lookupEpoch++;

  static const _columns =
      'name_en,privacy_policy_url,terms_url,app_store_url,google_play_url';
  final _policyLinks = <String, ({Map<String, String> urls, bool hasStore})>{};

  ({Map<String, String> urls, bool hasStore}) _links(Map<String, dynamic>? row) {
    String link(String key) => (row?[key] as String?)?.trim() ?? '';
    final privacy = link('privacy_policy_url');
    final terms = link('terms_url');
    return (
      urls: {
        if (privacy.isNotEmpty) 'privacy': privacy,
        if (terms.isNotEmpty) 'terms': terms,
      },
      hasStore: link('app_store_url').isNotEmpty ||
          link('google_play_url').isNotEmpty,
    );
  }

  bool _catalogLoaded = false;
  Future<void>? _preloadTask;

  Future<void> preloadPolicies() => _preloadTask ??= _loadPolicyLinks();

  Future<void> _loadPolicyLinks() async {
    final rows = await client.from('applications').select(_columns);
    for (final row in rows) {
      final name = (row['name_en'] as String?)?.trim().toLowerCase();
      if (name == null || name.isEmpty) continue;
      _policyLinks[name] = _links(row);
    }
    _catalogLoaded = true;
  }

  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) async {
    if (request.source == PolicySource.automatic) {
      final owner = client.auth.currentUser?.id;
      final epoch = _lookupEpoch;
      void checkAccount() {
        if (_lookupEpoch != epoch || client.auth.currentUser?.id != owner) {
          throw StateError('Account changed');
        }
      }
      if (!_catalogLoaded && _preloadTask != null) {
        try {
          await _preloadTask;
        } catch (_) {
          // Fall through to the direct lookup below.
        }
      }
      checkAccount();
      var links = _policyLinks[request.application.toLowerCase()];
      if (links == null) {
        final row = await client
            .from('applications')
            .select(_columns)
            .ilike('name_en', request.application)
            .maybeSingle();
        checkAccount();
        links = _links(row);
      }
      if (links.urls.isNotEmpty) {
        return _invoke(request, source: 'combined', sourceUrls: links.urls);
      }
      if (links.hasStore) {
        return _invoke(request, source: 'automatic');
      }
      if (request.input.trim().isEmpty) {
        throw const MissingPolicyTextException();
      }
      return _invoke(request, source: 'text', policyText: request.input);
    }
    if (!request.isValid) throw const FormatException('Invalid source');
    return _invoke(request, source: request.source.name,
      sourceUrl: request.source == PolicySource.url || request.source == PolicySource.store ? request.input.trim() : null,
      policyText: request.source == PolicySource.text ? request.input : null);
  }

  Future<AnalysisReport> _invoke(AnalysisRequest request, {required String source, String? sourceUrl, Map<String, String>? sourceUrls, String? policyText}) async {
    try {
      final response = await client.functions.invoke(
        'analyze-policy',
        body: {
          'application': request.application,
          'policy_type': request.policy.name,
          'source_type': source,
          'source_url': sourceUrl,
          'source_urls': sourceUrls,
          'policy_text': policyText,
        },
      );
      return decodeReport(Map<String, dynamic>.from(response.data as Map));
    } on FunctionException catch (error) {
      final details = error.details;
      final analysis = details is Map ? details['analysis'] : null;
      final issues = analysis is Map ? analysis['issues'] : null;
      final issue = issues is List && issues.isNotEmpty ? issues.first : null;
      if (issue is Map &&
          issue['message_en'] is String &&
          issue['message_ar'] is String) {
        throw AnalysisFailureException(
          issue['message_en'], issue['message_ar'], error.status == 401,
        );
      }
      if (error.status == 401) {
        throw const AnalysisFailureException(
          'Sign in to analyze a policy.',
          'سجّل الدخول لتحليل السياسة.',
          true,
        );
      }
      if (error.status == 429) {
        throw const AnalysisFailureException(
          'Request limit reached. Try again later.',
          'بلغت حد الطلبات. حاول لاحقًا.',
        );
      }
      rethrow;
    }
  }

  static AnalysisReport decodeReport(Map<String, dynamic> envelope) {
    final a = Map<String, dynamic>.from(envelope['analysis'] as Map);
    final d = Map<String, dynamic>.from(envelope['source_document'] as Map);
    List<Map<String, dynamic>> rows(String key) => (a[key] as List)
        .map((v) => Map<String, dynamic>.from(v as Map))
        .toList();
    LocalizedText pair(Map<String, dynamic> row, String prefix) =>
        LocalizedText(
          row['${prefix}_en'] as String,
          row['${prefix}_ar'] as String,
        );
    DateTime? date(dynamic value) =>
        value is String ? DateTime.tryParse(value) : null;
    final evidence = {
      for (final e in rows('policy_evidence')) e['concern_position'] as int: e,
    };
    final status = a['status'] as String;
    final issues = [
      for (final i in rows('issues'))
        AnalysisIssue(i['code'] as String, pair(i, 'message')),
    ];
    if (status == 'error') {
      throw AnalysisFailureException(
        issues.isEmpty ? 'Analysis failed' : issues.first.message.en,
        issues.isEmpty ? 'تعذر التحليل.' : issues.first.message.ar,
      );
    }
    if (status != 'success' && status != 'partial')
      throw const FormatException('Invalid status');
    final guidance = a['decision_guidance'];
    final concerns = <PrivacyConcern>[];
    for (final c in rows('privacy_concerns')) {
      final e = evidence[c['position']];
      final priority = c['priority'] as int;
      if (e == null || priority < 0 || priority > 2)
        throw const FormatException('Invalid concern');
      concerns.add(
        PrivacyConcern(
          title: pair(c, 'title'),
          priority: priority,
          explanation: pair(c, 'explanation'),
          example: pair(c, 'example'),
          precaution: pair(c, 'precaution'),
          evidence: PolicyEvidence(
            wording: pair(e, 'wording'),
            verified: e['verified'] == true,
            matchesText: e['matches_submitted_text'] == true,
            originalExcerpt: e['original_excerpt'] as String,
            sourceLocation: e['source_location'] as String,
          ),
        ),
      );
    }
    return AnalysisReport(
      id: envelope['id'] as String?,
      application: envelope['application'] as String,
      policy: PolicyType.values.byName(envelope['policy_type'] as String),
      source: PolicySource.values.byName(d['source_type'] as String),
      status: status,
      issues: issues,
      document: SourceDocument(
        url: d['url'] as String?,
        verified: d['verified'] == true,
        version: d['version'] as String?,
        publishedAt: date(d['published_at']),
        retrievedAt: date(d['retrieved_at']),
      ),
      summary: [for (final r in rows('analysis_summary')) pair(r, 'body')],
      sections: [
        for (final r in rows('report_sections'))
          (title: pair(r, 'title'), body: pair(r, 'body')),
      ],
      concerns: concerns,
      guidance: DecisionGuidance(
        guidance == null
            ? const LocalizedText(
                'Review the available information.',
                'راجع المعلومات المتاحة.',
              )
            : pair(Map<String, dynamic>.from(guidance as Map), 'message'),
      ),
    );
  }
}
