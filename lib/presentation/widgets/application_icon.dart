import '../../core/theme/design.dart';

class ApplicationIcon extends StatelessWidget {
  const ApplicationIcon({super.key, required this.name, this.size = 44});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final id =
        const {
          'فيسبوك': 'facebook',
          'إنستغرام': 'instagram',
          'واتساب': 'whatsapp',
          'يوتيوب': 'youtube',
          'تيك توك': 'tiktok',
          'جوجل': 'google',
          'نتفليكس': 'netflix',
        }[name] ??
        name.toLowerCase();
    final color = const {
      'facebook': Color(0xff1877f2),
      'instagram': Color(0xffb83177),
      'whatsapp': Color(0xff158653),
      'youtube': Color(0xffff0033),
      'tiktok': Color(0xff171a25),
      'google': Colors.white,
      'netflix': Color(0xff141419),
    }[id];
    final icon = const {
      'facebook': Icons.facebook,
      'instagram': Icons.camera_alt_outlined,
      'whatsapp': Icons.chat_outlined,
      'youtube': Icons.play_arrow_rounded,
      'tiktok': Icons.music_note,
      'google': Icons.g_mobiledata,
      'netflix': Icons.movie_outlined,
    }[id];
    const palette = [
      Color(0xff3457a1),
      Color(0xff7652a3),
      Color(0xff087f8c),
      Color(0xffa34e28),
      Color(0xff39764c),
      Color(0xffa03967),
    ];
    final hash = id.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words
        .take(2)
        .map((w) => String.fromCharCode(w.runes.first))
        .join()
        .toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? palette[hash % palette.length],
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(size * .25),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(
              icon,
              size: size * .62,
              color: id == 'google' ? LensColors.blue : Colors.white,
            )
          : Text(
              initials.isEmpty ? '?' : initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * .36,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
