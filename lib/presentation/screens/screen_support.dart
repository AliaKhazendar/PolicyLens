import '../../core/theme/design.dart';
import '../widgets/widgets.dart';
import '../view_models/lens_view_model.dart';
export '../../core/theme/design.dart';
export '../widgets/widgets.dart';
export '../view_models/lens_view_model.dart';

const gap = SizedBox(height: 16);
const smallGap = SizedBox(height: 8);
const largeGap = SizedBox(height: 24);

class LensPage extends StatelessWidget {
  const LensPage({super.key, required this.children, this.back = true});
  final List<Widget> children;
  final bool back;
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (back) ...[
                      IconButton(
                        onPressed: m.back,
                        icon: const BackButtonIcon(),
                      ),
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
            ),
          ),
        ),
      ),
    );
  }
}

String policyLabel(BuildContext c, String kind) => kind == 'privacy'
    ? c.l('Privacy Policy', 'سياسة الخصوصية')
    : c.l('Terms of Service', 'شروط الخدمة');
String concernTitle(BuildContext c, int i) => [
  c.l('Activity-based advertising', 'الإعلانات المبنية على النشاط'),
  c.l('Activity from partner websites', 'النشاط من مواقع الشركاء'),
  c.l('Retention after deletion', 'الاحتفاظ بعد الحذف'),
][i];
