import 'models.dart';

abstract interface class AnalysisService {
  Future<AnalysisReport> analyze(AnalysisRequest request);
}
