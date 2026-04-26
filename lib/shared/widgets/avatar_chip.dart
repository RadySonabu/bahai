import 'package:flutter/material.dart';

class AvatarChip extends StatelessWidget {
  final String name;
  final String colorHex;
  final bool showLabel;
  final bool small;
  final bool selected;

  const AvatarChip({
    super.key,
    required this.name,
    required this.colorHex,
    this.showLabel = false,
    this.small = false,
    this.selected = false,
  });

  Color _parseColor(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = small ? 24.0 : 36.0;
    final fontSize = small ? 10.0 : 14.0;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final color = _parseColor(colorHex);

    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: const Color(0xFF00B14F), width: 2.5)
            : null,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    if (!showLabel) return circle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        circle,
        const SizedBox(height: 4),
        Text(
          name.length > 8 ? '${name.substring(0, 7)}…' : name,
          style: const TextStyle(fontSize: 10, color: Color(0xFF666666)),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
