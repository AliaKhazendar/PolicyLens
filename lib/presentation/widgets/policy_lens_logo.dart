import '../../core/theme/design.dart';

class PolicyLensLogo extends StatelessWidget {
  const PolicyLensLogo({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 28, size.height / 28);
    final paint = Paint()..color = LensColors.navy;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 28, 28),
        const Radius.circular(9),
      ),
      paint,
    );
    for (final line in [
      (7.0, 15.0, Colors.white),
      (12.325, 10.2, LensColors.lightBlue),
      (17.6625, 12.6, Colors.white),
    ]) {
      paint.color = line.$3;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(6, line.$1, line.$2, 2),
          const Radius.circular(1),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
