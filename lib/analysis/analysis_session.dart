import 'analysis_service.dart';
import 'models.dart';

/// Keeps the preview animation independent of service completion.
class AnalysisSession {
  AnalysisSession(this._service);
  final AnalysisService _service;
  int _generation = 0;
  AnalysisReport? _result;
  AnalysisStatus status = AnalysisStatus.preparing;

  AnalysisReport get report =>
      _result ?? (throw StateError('No active analysis report'));

  void clear() {
    _generation++;
    _result = null;
    status = AnalysisStatus.preparing;
  }

  Future<void> start(AnalysisRequest request) async {
    final generation = ++_generation;
    status = AnalysisStatus.preparing;
    _result = null;
    try {
      final result = await _service.analyze(request);
      if (generation == _generation) {
        _result = result;
        status = AnalysisStatus.complete;
      }
    } catch (_) {
      if (generation == _generation) {
        status = AnalysisStatus.failed;
        rethrow;
      }
    }
  }

  void show(AnalysisReport report) {
    _generation++;
    _result = report;
    status = AnalysisStatus.complete;
  }

  AnalysisStatus advance() {
    status = switch (status) {
      AnalysisStatus.preparing => AnalysisStatus.reviewing,
      AnalysisStatus.reviewing => AnalysisStatus.opening,
      AnalysisStatus.opening when _result != null => AnalysisStatus.complete,
      _ => status,
    };
    return status;
  }
}
