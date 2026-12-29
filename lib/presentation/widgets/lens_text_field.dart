import '../../core/theme/design.dart';

class LensTextField extends StatefulWidget {
  const LensTextField({
    super.key,
    required this.label,
    this.hint,
    this.icon,
    this.obscure = false,
    this.maxLines = 1,
    this.onChanged,
    this.controller,
    this.error,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
  });
  final String label;
  final String? hint, error;
  final IconData? icon;
  final bool obscure;
  final int maxLines;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  @override
  State<LensTextField> createState() => _LensTextFieldState();
}

class _LensTextFieldState extends State<LensTextField> {
  bool visible = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      TextField(
        controller: widget.controller,
        onChanged: widget.onChanged,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.textCapitalization,
        obscureText: widget.obscure && !visible,
        maxLines: widget.obscure ? 1 : widget.maxLines,
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: widget.error,
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, color: LensColors.muted),
          suffixIcon: widget.obscure
              ? IconButton(
                  onPressed: () => setState(() => visible = !visible),
                  icon: Icon(
                    visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                )
              : null,
        ),
      ),
    ],
  );
}
