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

  final Map<String, Map<String, String>> _policyLinks = {};
  bool _catalogLoaded = false;
  Future<void>? _preloadTask;

  Future<void> preloadPolicies() => _preloadTask ??= _loadPolicyLinks();

  Future<void> _loadPolicyLinks() async {
    final rows = await client
        .from('applications')
        .select('name_en,privacy_policy_url,terms_url');
    for (final row in rows) {
      final name = (row['name_en'] as String?)?.trim().toLowerCase();
      if (name == null || name.isEmpty) continue;
      final links = <String, String>{};
      for (final key in ['privacy_policy_url', 'terms_url']) {
        final value = row[key];
        if (value is String && value.trim().isNotEmpty) {
          links[key == 'privacy_policy_url' ? 'privacy' : 'terms'] = value.trim();
        }
      }
      _policyLinks[name] = links;
    }
    _catalogLoaded = true;
  }

  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) async {
    if (request.source == PolicySource.automatic) {
      if (!_catalogLoaded && _preloadTask != null) {
        try {
          await _preloadTask;
        } catch (_) {
          // Fall through to the direct lookup below.
        }
      }
      var urls = _policyLinks[request.application.toLowerCase()];
      if (urls == null) {
        final row = await client.from('applications').select('privacy_policy_url,terms_url')
            .ilike('name_en', request.application).maybeSingle();
        final privacyUrl = row?['privacy_policy_url'];
        final termsUrl = row?['terms_url'];
        urls = {
          if (privacyUrl is String && privacyUrl.trim().isNotEmpty)
            'privacy': privacyUrl.trim(),
          if (termsUrl is String && termsUrl.trim().isNotEmpty)
            'terms': termsUrl.trim(),
        };
      }
      urls ??= const {};
      if (urls.isNotEmpty) {
        return _invoke(request, source: 'combined', sourceUrls: urls);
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
    final report = decodeReport(Map<String, dynamic>.from(response.data as Map));
    if (report.status == 'error') {
      throw AnalysisFailureException(
        report.issues.isEmpty ? 'Analysis could not be completed.' : report.issues.first.message.en,
      );
    }
    return report;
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
    if (status == 'error')
      throw FormatException(
        issues.isEmpty ? 'Analysis failed' : issues.first.message.en,
      );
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
