import 'package:flutter/material.dart';

class KitapCircleButton extends StatelessWidget {
  const KitapCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 48,
    this.iconSize = 24,
    this.backgroundColor = const Color(0xFFF2F1EA),
    this.iconColor = const Color(0xFF151713),
    this.elevation = 8,
    this.borderColor = const Color(0x14000000),
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;
  final double elevation;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: elevation,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(size / 2),
          onTap: onTap,
          child: Icon(icon, size: iconSize, color: iconColor),
        ),
      ),
    );
  }
}

class KitapBackButton extends StatelessWidget {
  const KitapBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return KitapCircleButton(
      icon: Icons.arrow_back_rounded,
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}

class KitapBookmarkButton extends StatelessWidget {
  const KitapBookmarkButton({
    super.key,
    required this.isSaved,
    required this.onTap,
  });

  final bool isSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return KitapCircleButton(
      icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
      onTap: onTap,
      backgroundColor: isSaved
          ? const Color(0xFFDDECD4)
          : const Color(0xFFF2F1EA),
      iconColor: isSaved ? const Color(0xFF3F7D3A) : const Color(0xFF151713),
    );
  }
}
