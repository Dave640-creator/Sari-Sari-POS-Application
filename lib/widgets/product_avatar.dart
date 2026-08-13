import 'dart:io';
import 'package:flutter/material.dart';
import '../theme.dart';

/// Shows a product's photo if one was saved, otherwise falls back to a
/// styled icon tile — a soft, category-tinted rounded square with the
/// emoji centered, rather than a flat gray box. Used everywhere a product
/// is listed (POS grid, product list, cart, receipts) so photo support
/// and consistent icon styling "just work" without per-screen wiring.
class ProductAvatar extends StatelessWidget {
  final String? imagePath;
  final String emoji;
  final String? category;
  final double size;
  final double emojiFontSize;

  const ProductAvatar({
    super.key,
    required this.imagePath,
    required this.emoji,
    this.category,
    this.size = 44,
    this.emojiFontSize = 28,
  });

  // A small, consistent palette per category so products read as
  // organized at a glance instead of a wall of identical gray tiles.
  static const Map<String, List<Color>> _categoryPalette = {
    'Drinks':     [Color(0xFF60A5FA), Color(0xFF3B82F6)],
    'Noodles':    [Color(0xFFFBBF24), Color(0xFFF59E0B)],
    'Snacks':     [Color(0xFFFB923C), Color(0xFFEA580C)],
    'Canned':     [Color(0xFFF87171), Color(0xFFDC2626)],
    'Toiletries': [Color(0xFF2DD4BF), Color(0xFF0D9488)],
    'Tingi':      [Color(0xFFA78BFA), Color(0xFF7C3AED)],
  };
  static const List<Color> _defaultGradient = [Color(0xFF9CA3AF), Color(0xFF6B7280)];

  List<Color> _gradientFor(String? category, bool dark) {
    final base = _categoryPalette[category] ?? _defaultGradient;
    if (!dark) return base;
    // Slightly deeper/desaturated in dark mode so tiles don't glare against
    // a near-black background.
    return [base[0].withOpacity(0.85), base[1].withOpacity(0.85)];
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final path = imagePath;
    final radius = size * 0.28;

    if (path != null && path.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.file(
          File(path),
          width: size, height: size,
          fit: BoxFit.cover,
          // If the file went missing (e.g. app data cleared), fall back to
          // the styled emoji tile instead of a broken-image icon.
          errorBuilder: (_, __, ___) => _EmojiTile(
              emoji: emoji, size: size, emojiFontSize: emojiFontSize,
              radius: radius, gradient: _gradientFor(category, dark)),
        ),
      );
    }

    return _EmojiTile(
        emoji: emoji, size: size, emojiFontSize: emojiFontSize,
        radius: radius, gradient: _gradientFor(category, dark));
  }
}

class _EmojiTile extends StatelessWidget {
  final String emoji;
  final double size, emojiFontSize, radius;
  final List<Color> gradient;
  const _EmojiTile({required this.emoji, required this.size,
      required this.emojiFontSize, required this.radius, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [gradient[0].withOpacity(0.16), gradient[1].withOpacity(0.16)],
        ),
        border: Border.all(color: gradient[1].withOpacity(0.25), width: 1),
      ),
      child: Center(
        child: Text(emoji, style: TextStyle(fontSize: emojiFontSize * 0.86)),
      ),
    );
  }
}
