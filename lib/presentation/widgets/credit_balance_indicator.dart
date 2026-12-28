import '../../core/theme/design.dart';
import 'source_status_badge.dart';

class CreditBalanceIndicator extends StatelessWidget {
  const CreditBalanceIndicator({super.key, required this.credits});
  final int credits;
  @override
  Widget build(BuildContext context) => SourceStatusBadge(
    label: context.l('$credits demo credits', '$credits أرصدة تجريبية'),
  );
}
