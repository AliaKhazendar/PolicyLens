import '../../core/theme/design.dart';
import 'application_icon.dart';

class ReportCard extends StatelessWidget {
  const ReportCard({
    super.key,
    required this.name,
    required this.kind,
    required this.date,
    required this.onTap,
  });
  final String name, kind, date;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: const BorderSide(color: LensColors.line),
    ),
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.all(14),
      leading: ApplicationIcon(name: name),
      title: Text(name, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text('$kind · $date'),
      trailing: const Icon(Icons.chevron_right, color: LensColors.muted),
    ),
  );
}
