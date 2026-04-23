import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class TagChip extends StatelessWidget {
  final String label;
  final VoidCallback? onDeleted;
  final bool small;

  const TagChip({
    super.key,
    required this.label,
    this.onDeleted,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: AppTheme.chipBg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: small ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (onDeleted != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onDeleted,
              child: const Icon(Icons.close, size: 14, color: AppTheme.primary),
            ),
          ],
        ],
      ),
    );
  }
}
