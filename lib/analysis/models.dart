enum PolicySource { sample, url, text }

enum PolicyType { privacy, terms }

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
        return true;
      case PolicySource.text:
        return input.trim().isNotEmpty;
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
  const PolicyEvidence({required this.wording, required this.verified});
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

class AnalysisReport {
  AnalysisReport({
    required this.application,
    required this.policy,
    required this.source,
    required List<LocalizedText> summary,
    required List<ReportSection> sections,
    required List<PrivacyConcern> concerns,
    required this.guidance,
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
}
