import '../../analysis/models.dart';
import '../../core/theme/design.dart';
import '../widgets/widgets.dart';
import '../view_models/lens_view_model.dart';
export '../../core/theme/design.dart';
export '../../analysis/models.dart';
export '../widgets/widgets.dart';
export '../view_models/lens_view_model.dart';

const gap = SizedBox(height: 16);
const smallGap = SizedBox(height: 8);
const largeGap = SizedBox(height: 24);

class LensPage extends StatelessWidget {
  const LensPage({
    super.key,
    required this.children,
    this.back = true,
    this.itemCount,
    this.itemBuilder,
  });
  final List<Widget> children;
  final bool back;
  final int? itemCount;
  final IndexedWidgetBuilder? itemBuilder;
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (back) ...[
              IconButton(onPressed: m.back, icon: const BackButtonIcon()),
              const SizedBox(width: 6),
            ],
            const Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PolicyLensBrand(),
              ),
            ),
            IconButton(
              onPressed: () => m.language(!m.arabic),
              icon: const Icon(Icons.language, color: LensColors.navy),
            ),
          ],
        ),
        const SizedBox(height: 22),
        ...children,
      ],
    );
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: itemBuilder != null
              ? CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      sliver: SliverToBoxAdapter(child: header),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      sliver: SliverList.builder(
                        itemCount: itemCount,
                        itemBuilder: itemBuilder!,
                      ),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: header,
                ),
        ),
      ),
    );
  }
}

String policyLabel(BuildContext c, String kind) => switch (kind) {
  'privacy' => c.l('Privacy Policy', 'سياسة الخصوصية'),
  'terms' => c.l('Terms of Service', 'شروط الخدمة'),
  'both' => c.l('Privacy Policy and Terms', 'سياسة الخصوصية والشروط'),
  _ => c.l('Policy', 'السياسة'),
};

String demoNotice(BuildContext context) => context.l(
  'Illustrative demo data. No submitted policy was analyzed.',
  'بيانات تجريبية توضيحية. لم يتم تحليل أي سياسة مُرسلة.',
);

String sourceStatusLabel(BuildContext context, AnalysisReport report) {
  if (report.isDemo) {
    return context.l(
      'Illustrative sample · not verified',
      'نموذج توضيحي · غير متحقق منه',
    );
  }
  if (report.document.verified) {
    return context.l('Verified source', 'مصدر متحقق منه');
  }
  return switch (report.source) {
    PolicySource.text => context.l(
      'Submitted text · not independently verified',
      'نص مُقدّم · غير متحقق منه بشكل مستقل',
    ),
    _ => context.l(
      'Source retrieved · not independently verified',
      'تم جلب المصدر · غير متحقق منه بشكل مستقل',
    ),
  };
}
