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
    final color =
        const {
          'facebook': Color(0xff1877f2),
          'instagram': Color(0xffb83177),
          'whatsapp': Color(0xff158653),
          'youtube': Color(0xffff0033),
          'tiktok': Color(0xff171a25),
          'google': Colors.white,
          'netflix': Color(0xff141419),
        }[id] ??
        LensColors.blue;
    final icon =
        const {
          'facebook': Icons.facebook,
          'instagram': Icons.camera_alt_outlined,
          'whatsapp': Icons.chat_outlined,
          'youtube': Icons.play_arrow_rounded,
          'tiktok': Icons.music_note,
          'google': Icons.g_mobiledata,
          'netflix': Icons.movie_outlined,
        }[id] ??
        Icons.description_outlined;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(size * .25),
      ),
      child: Icon(
        icon,
        size: size * .62,
        color: id == 'google' ? LensColors.blue : Colors.white,
      ),
    );
  }
}
