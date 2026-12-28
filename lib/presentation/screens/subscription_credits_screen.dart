import 'screen_support.dart';

class SubscriptionCreditsScreen extends StatelessWidget {
  const SubscriptionCreditsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Subscription & Credits', 'الاشتراك والأرصدة'),
          subtitle: l(
            'Pricing preview · checkout is not connected.',
            'معاينة الأسعار · الدفع غير متصل.',
          ),
        ),
        gap,
        SourceStatusBadge(
          label: l('5 demo credits available', '5 أرصدة تجريبية متاحة'),
        ),
        largeGap,
        for (final plan in [
          (l('Base subscription', 'الاشتراك الأساسي'), r'$4.99'),
          (l('Additional credit pack', 'حزمة أرصدة إضافية'), r'$2.50'),
        ]) ...[
          LensPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.$1, style: Theme.of(context).textTheme.titleLarge),
                smallGap,
                Text(
                  plan.$2,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (plan.$2 == r'$2.50')
                  Text(l('5 additional credits', '5 أرصدة إضافية')),
                gap,
                SecondaryButton(
                  label: l('Review option', 'مراجعة الخيار'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(plan.$1),
                      content: Text(
                        l(
                          'This is a pricing preview. No payment will be taken.',
                          'هذه معاينة للأسعار. لن يتم إجراء دفع.',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(c).pop(),
                          child: Text(l('Close', 'إغلاق')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          gap,
        ],
      ],
    );
  }
}
