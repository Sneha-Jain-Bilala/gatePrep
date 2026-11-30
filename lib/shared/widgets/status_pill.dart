import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

enum PillTone { success, warning, error, info, accent, neutral }

/// Pill-shaped status badge following the light-only Swiss Minimalist tokens.
/// Always pairs high-contrast text with optional icons (never color alone).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = PillTone.neutral,
    this.icon,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _colors();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color, Color) _colors() {
    switch (tone) {
      case PillTone.success:
        return (
          AppTheme.successBg,
          AppTheme.successGreen,
          AppTheme.successBorder,
        );
      case PillTone.warning:
        return (
          AppTheme.warningBg,
          AppTheme.warningAmber,
          AppTheme.warningBorder,
        );
      case PillTone.error:
        return (
          AppTheme.destructiveBg,
          AppTheme.destructiveRed,
          AppTheme.destructiveBorder,
        );
      case PillTone.info:
        return (
          const Color(0xFFEFF6FF),
          AppTheme.primaryBlue,
          AppTheme.accentBorder,
        );
      case PillTone.accent:
        return (
          AppTheme.accentPurpleBg,
          AppTheme.accentPurple,
          AppTheme.accentPurpleBorder,
        );
      case PillTone.neutral:
        return (
          AppTheme.mutedSurface,
          AppTheme.inkMuted,
          AppTheme.subtleBorder,
        );
    }
  }
}
