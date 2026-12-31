import '../../core/theme/design.dart';
import 'application_icon.dart';
import 'lens_panel.dart';
import 'source_status_badge.dart';
import 'secondary_button.dart';

class ReportHeader extends StatelessWidget {
  const ReportHeader({
    super.key,
    required this.appName,
    required this.iconName,
    required this.policy,
    required this.onAction,
    required this.actionLabel,
    required this.sourceStatus,
    this.saved = false,
  });
  final String appName, iconName, policy, actionLabel, sourceStatus;
  final bool saved;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => LensPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ApplicationIcon(name: iconName, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(appName, style: Theme.of(context).textTheme.titleLarge),
                  Text(policy),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SourceStatusBadge(
          label: sourceStatus,
        ),
        const SizedBox(height: 16),
        SecondaryButton(
          label: actionLabel,
          icon: saved ? Icons.bookmark : Icons.bookmark_outline,
          active: saved,
          onPressed: onAction,
        ),
      ],
    ),
  );
}
