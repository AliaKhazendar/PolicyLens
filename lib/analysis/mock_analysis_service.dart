import 'analysis_service.dart';
import 'models.dart';

class MockAnalysisService implements AnalysisService {
  const MockAnalysisService();

  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) async {
    if (!request.isValid) throw ArgumentError('Invalid policy source');
    // Never copy submitted text or URLs into illustrative reports.
    return sample(request.application, request.policy);
  }

  AnalysisReport sample(String application, PolicyType policy) {
    final intro = reportExamples[application];
    if (intro == null) throw ArgumentError('Unknown demo application');
    return AnalysisReport(
      application: application,
      policy: policy,
      source: PolicySource.sample,
      summary: [
        intro,
        policy == PolicyType.privacy
            ? const LocalizedText(
                'Activity may influence personalized content and ads.',
                'قد يؤثر النشاط على المحتوى والإعلانات المخصصة.',
              )
            : const LocalizedText(
                'The example terms describe account use and service limitations.',
                'تصف الشروط النموذجية استخدام الحساب وحدود الخدمة.',
              ),
        const LocalizedText(
          'Some records may be retained after deletion.',
          'قد يتم الاحتفاظ ببعض السجلات بعد الحذف.',
        ),
      ],
      sections: const [
        (
          title: LocalizedText('Data Collection', 'جمع البيانات'),
          body: LocalizedText(
            'Account details, device information and activity are examples in this preview.',
            'تفاصيل الحساب ومعلومات الجهاز والنشاط أمثلة في هذه المعاينة.',
          ),
        ),
        (
          title: LocalizedText('Data Usage', 'استخدام البيانات'),
          body: LocalizedText(
            'The example describes using activity to personalize features.',
            'يصف المثال استخدام النشاط لتخصيص الميزات.',
          ),
        ),
        (
          title: LocalizedText('Data Sharing', 'مشاركة البيانات'),
          body: LocalizedText(
            'Review the sample discussion of service providers and partners.',
            'راجع المثال المتعلق بمقدمي الخدمات والشركاء.',
          ),
        ),
      ],
      concerns: const [
        PrivacyConcern(
          title: LocalizedText(
            'Activity-based advertising',
            'الإعلانات المبنية على النشاط',
          ),
          priority: 1,
          explanation: LocalizedText(
            'Activity may personalize advertising.',
            'قد يخصص النشاط الإعلانات.',
          ),
          example: LocalizedText(
            'After watching bicycle videos, you may see ads for bike helmets.',
            'بعد مشاهدة فيديوهات الدراجات قد ترى إعلانات لخوذات الدراجات.',
          ),
          precaution: LocalizedText(
            'Review advertising preferences.',
            'راجع تفضيلات الإعلانات.',
          ),
          evidence: PolicyEvidence(
            verified: false,
            wording: LocalizedText(
              'Illustrative wording only. No official clause has been verified.',
              'نص توضيحي فقط. لم يتم التحقق من بند رسمي.',
            ),
          ),
        ),
        PrivacyConcern(
          title: LocalizedText(
            'Activity from partner websites',
            'النشاط من مواقع الشركاء',
          ),
          priority: 2,
          explanation: LocalizedText(
            'Activity on partner sites may be associated with an account.',
            'قد يرتبط النشاط على مواقع الشركاء بالحساب.',
          ),
          example: LocalizedText(
            'A visit to a shopping site might inform suggestions in the app.',
            'قد تؤثر زيارة متجر على الاقتراحات داخل التطبيق.',
          ),
          precaution: LocalizedText(
            'Review off-app activity and sharing controls.',
            'راجع إعدادات النشاط خارج التطبيق ومشاركة البيانات.',
          ),
          evidence: PolicyEvidence(
            verified: false,
            wording: LocalizedText(
              'Illustrative wording only. No official clause has been verified.',
              'نص توضيحي فقط. لم يتم التحقق من بند رسمي.',
            ),
          ),
        ),
        PrivacyConcern(
          title: LocalizedText(
            'Retention after deletion',
            'الاحتفاظ بعد الحذف',
          ),
          priority: 0,
          explanation: LocalizedText(
            'Some records may remain after deletion.',
            'قد تبقى بعض السجلات بعد الحذف.',
          ),
          example: LocalizedText(
            'A dispute record might be kept after an account is removed.',
            'قد يحتفظ بسجل نزاع بعد إزالة الحساب.',
          ),
          precaution: LocalizedText(
            'Check retention exceptions and available deletion options.',
            'تحقق من استثناءات الاحتفاظ وخيارات الحذف المتاحة.',
          ),
          evidence: PolicyEvidence(
            verified: false,
            wording: LocalizedText(
              'Illustrative wording only. No official clause has been verified.',
              'نص توضيحي فقط. لم يتم التحقق من بند رسمي.',
            ),
          ),
        ),
      ],
      guidance: const DecisionGuidance(
        LocalizedText(
          'Review the concerns and your privacy preferences before deciding. The choice is yours.',
          'راجع المخاوف وتفضيلات الخصوصية قبل اتخاذ قرارك. الخيار لك.',
        ),
      ),
    );
  }
}

// Illustrative content for the local design preview.
const reportExamples = <String, LocalizedText>{
  'Facebook': LocalizedText(
    'Posts, reactions and device data can shape the feed.',
    'قد تشكل المنشورات والتفاعلات وبيانات الجهاز موجز الأخبار.',
  ),
  'Instagram': LocalizedText(
    'Views and interactions can personalize the photo feed.',
    'قد تخصص المشاهدات والتفاعلات موجز الصور.',
  ),
  'WhatsApp': LocalizedText(
    'Account and connection details can support messaging features.',
    'قد تدعم تفاصيل الحساب والاتصال ميزات المراسلة.',
  ),
  'YouTube': LocalizedText(
    'Watch history can influence video recommendations.',
    'قد يؤثر سجل المشاهدة على اقتراحات الفيديو.',
  ),
  'TikTok': LocalizedText(
    'Viewing activity can influence the videos shown in the feed.',
    'قد يؤثر نشاط المشاهدة على مقاطع الفيديو في الموجز.',
  ),
  'Google': LocalizedText(
    'Search activity can personalize results and suggestions.',
    'قد يخصص نشاط البحث النتائج والاقتراحات.',
  ),
  'Netflix': LocalizedText(
    'Viewing history can help recommend films and series.',
    'قد يساعد سجل المشاهدة في اقتراح الأفلام والمسلسلات.',
  ),
};
