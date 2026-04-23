import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/room.dart';

class RoomCardWidget extends StatelessWidget {
  final Room room;
  final int itemCount;
  final bool highlight;

  const RoomCardWidget({
    super.key,
    required this.room,
    required this.itemCount,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/room/${room.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: highlight ? AppTheme.primary : AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              Icons.door_front_door_outlined,
              color: highlight ? Colors.white70 : AppTheme.primary,
              size: 26,
            ),
            const SizedBox(height: 8),
            Text(
              room.name,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: highlight ? Colors.white : AppTheme.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '$itemCount item${itemCount == 1 ? '' : 's'}',
              style: TextStyle(
                fontSize: 12,
                color: highlight ? Colors.white70 : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
