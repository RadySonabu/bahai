import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item.dart';
import 'tag_chip.dart';

class ItemCardWidget extends StatelessWidget {
  final Item item;
  final bool compact;

  const ItemCardWidget({super.key, required this.item, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/item/${item.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: compact ? _buildCompact() : _buildFull(),
      ),
    );
  }

  Widget _buildCompact() {
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: _buildPhoto(height: 90),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              item.name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFull() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _buildPhoto(width: 60, height: 60),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (item.tags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: item.tags
                        .take(3)
                        .map((t) => TagChip(label: t, small: true))
                        .toList(),
                  ),
                ],
                // Quantity + stock status
                if (item.quantity != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _QuantityBadge(
                          quantity: item.quantity!,
                          threshold: item.minQuantityThreshold),
                    ],
                  ),
                ],
                // Expiry indicator
                if (item.expiryDate != null) ...[
                  const SizedBox(height: 4),
                  _ExpiryChip(expiryDate: item.expiryDate!),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textSecondary, size: 20),
        ],
      ),
    );
  }

  Widget _buildPhoto({double? width, double? height}) {
    if (item.photoPath != null && File(item.photoPath!).existsSync()) {
      // cacheWidth caps the decoded bitmap at ~2× the display size (3× DPI
      // headroom). This avoids holding a 12 MP camera image in memory for a
      // 60–90 px thumbnail.
      final cacheW = width != null ? (width * 3).round() : 300;
      return Image.file(
        File(item.photoPath!),
        width: width,
        height: height,
        fit: BoxFit.cover,
        cacheWidth: cacheW,
      );
    }
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF0F0F0),
      child: const Icon(Icons.inventory_2_outlined, color: AppTheme.textSecondary, size: 24),
    );
  }
}

// ── Helper widgets ──────────────────────────────────────────────────────────

class _QuantityBadge extends StatelessWidget {
  final int quantity;
  final int? threshold;

  const _QuantityBadge({required this.quantity, this.threshold});

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = quantity == 0;
    final isLowStock =
        threshold != null && quantity > 0 && quantity <= threshold!;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            'x$quantity',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.grey[700],
            ),
          ),
        ),
        if (isOutOfStock) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.red[100],
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              'Out of stock',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.red[700],
              ),
            ),
          ),
        ] else if (isLowStock) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.amber[100],
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              'Low stock',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.amber[800],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ExpiryChip extends StatelessWidget {
  final DateTime expiryDate;

  const _ExpiryChip({required this.expiryDate});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry =
        DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    final daysLeft = expiry.difference(today).inDays;

    Color bgColor;
    Color textColor;
    String label;

    if (daysLeft < 0) {
      bgColor = Colors.red[100]!;
      textColor = Colors.red[700]!;
      label = 'Expired';
    } else if (daysLeft <= 7) {
      bgColor = Colors.red[100]!;
      textColor = Colors.red[700]!;
      label = 'Expiring soon';
    } else if (daysLeft <= 30) {
      bgColor = Colors.amber[100]!;
      textColor = Colors.amber[800]!;
      label = 'Expiring soon';
    } else {
      bgColor = Colors.green[100]!;
      textColor = Colors.green[700]!;
      label = 'Expires in $daysLeft days';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
