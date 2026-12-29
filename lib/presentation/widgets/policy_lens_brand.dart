import '../../core/theme/design.dart';
import 'policy_lens_logo.dart';

class PolicyLensBrand extends StatelessWidget {
  const PolicyLensBrand({super.key});
  @override
  Widget build(BuildContext context) => const Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PolicyLensLogo(),
        SizedBox(width: 9),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'PolicyLens',
                style: TextStyle(color: LensColors.navy),
              ),
              TextSpan(
                text: '.',
                style: TextStyle(color: LensColors.blue),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
        ),
      ],
    ),
  );
}
