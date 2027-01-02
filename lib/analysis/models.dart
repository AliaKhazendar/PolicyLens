enum PolicySource { sample, url, text, store, automatic }

enum PolicyType { privacy, terms, both }

enum AnalysisStatus { preparing, reviewing, opening, complete, failed }

class AnalysisRequest {
  const AnalysisRequest({
    required this.application,
    required this.policy,
    required this.source,
    this.input = '',
  });
  final String application;
  final PolicyType policy;
  final PolicySource source;
  final String input;

  bool get isValid {
    switch (source) {
      case PolicySource.sample:
      case PolicySource.automatic:
        return true;
      case PolicySource.text:
        return input.trim().isNotEmpty;
      case PolicySource.store:
        final uri = Uri.tryParse(input.trim());
        if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
          return false;
        }
        final apple =
            uri.host == 'apps.apple.com' &&
            uri.pathSegments.any(
              (part) => RegExp(r'^id[0-9]+$').hasMatch(part),
            );
        final google =
            uri.host == 'play.google.com' &&
            uri.path == '/store/apps/details' &&
            (uri.queryParameters['id']?.trim().isNotEmpty ?? false);
        return apple || google;
      case PolicySource.url:
        final uri = Uri.tryParse(input.trim());
        return uri != null &&
            ['http', 'https'].contains(uri.scheme) &&
            uri.host.contains('.') &&
            !uri.host.startsWith('.') &&
            !uri.host.contains('..');
    }
  }
}

class LocalizedText {
  const LocalizedText(this.en, this.ar);
  final String en, ar;
  String resolve(bool arabic) => arabic ? ar : en;
}

class PolicyEvidence {
  const PolicyEvidence({required this.wording, required this.verified,
    this.originalExcerpt = '', this.sourceLocation = '', this.matchesText = false});
  final String originalExcerpt, sourceLocation;
  final bool matchesText;
  final LocalizedText wording;
  final bool verified;
}

class PrivacyConcern {
  const PrivacyConcern({
    required this.title,
    required this.priority,
    required this.explanation,
    required this.example,
    required this.precaution,
    required this.evidence,
  });
  final LocalizedText title, explanation, example, precaution;
  final int priority;
  final PolicyEvidence evidence;
}

class DecisionGuidance {
  const DecisionGuidance(this.message);
  final LocalizedText message;
}

typedef ReportSection = ({LocalizedText title, LocalizedText body});

class AnalysisIssue {
  const AnalysisIssue(this.code, this.message);
  final String code;
  final LocalizedText message;
}

class AnalysisFailureException implements Exception {
  const AnalysisFailureException(this.message, [this.messageAr, this.unauthorized = false]);
  final String message;
  final String? messageAr;
  final bool unauthorized;
  @override
  String toString() => message;
}

class SourceDocument {
  const SourceDocument({this.url, this.verified = false, this.version,
    this.publishedAt, this.retrievedAt});
  final String? url, version;
  final bool verified;
  final DateTime? publishedAt, retrievedAt;
}

class AnalysisReport {
  AnalysisReport({
    required this.application,
    required this.policy,
    required this.source,
    required List<LocalizedText> summary,
    required List<ReportSection> sections,
    required List<PrivacyConcern> concerns,
    required this.guidance,
    this.status = 'success',
    this.document = const SourceDocument(),
    this.issues = const [],
    this.id,
  }) : summary = List.unmodifiable(summary),
       sections = List.unmodifiable(sections),
       concerns = List.unmodifiable(concerns);
  final String application;
  final PolicyType policy;
  // The source actually used for the report, independent of the submitted input.
  final PolicySource source;
  bool get isDemo => source == PolicySource.sample;
  final List<LocalizedText> summary;
  final List<ReportSection> sections;
  final List<PrivacyConcern> concerns;
  final DecisionGuidance guidance;
  final String status;
  final String? id;
  final SourceDocument document;
  final List<AnalysisIssue> issues;
}
