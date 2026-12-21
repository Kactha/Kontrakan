import 'package:flutter/material.dart';
import '../models/kontrakan_model.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final UnitStatus status;
  final String? note;
  final bool isCompact;

  const StatusBadge({
    super.key,
    required this.status,
    this.note,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;
    String label;

    switch (status) {
      case UnitStatus.tersedia:
        bg = AppTheme.statusGreenBg;
        fg = AppTheme.statusGreenText;
        border = AppTheme.statusGreenBorder;
        label = 'Tersedia';
        break;
      case UnitStatus.sedangDisurvei:
        bg = AppTheme.statusAmberBg;
        fg = AppTheme.statusAmberText;
        border = AppTheme.statusAmberBorder;
        label = 'Sedang Disurvei';
        break;
      case UnitStatus.penuh:
        bg = AppTheme.statusRedBg;
        fg = AppTheme.statusRedText;
        border = AppTheme.statusRedBorder;
        label = 'Penuh';
        break;
    }

    final displayText = (note != null && !isCompact) ? '$label • $note' : label;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 10,
        vertical: isCompact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: fg,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            displayText,
            style: TextStyle(
              color: fg,
              fontSize: isCompact ? 11 : 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class CustomStatusBadge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  final IconData? icon;

  const CustomStatusBadge({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
    this.icon,
  });

  factory CustomStatusBadge.success({required String label, IconData? icon}) {
    return CustomStatusBadge(
      label: label,
      bg: AppTheme.statusGreenBg,
      fg: AppTheme.statusGreenText,
      border: AppTheme.statusGreenBorder,
      icon: icon,
    );
  }

  factory CustomStatusBadge.warning({required String label, IconData? icon}) {
    return CustomStatusBadge(
      label: label,
      bg: AppTheme.statusAmberBg,
      fg: AppTheme.statusAmberText,
      border: AppTheme.statusAmberBorder,
      icon: icon,
    );
  }

  factory CustomStatusBadge.danger({required String label, IconData? icon}) {
    return CustomStatusBadge(
      label: label,
      bg: AppTheme.statusRedBg,
      fg: AppTheme.statusRedText,
      border: AppTheme.statusRedBorder,
      icon: icon,
    );
  }

  factory CustomStatusBadge.neutral({required String label, IconData? icon}) {
    return CustomStatusBadge(
      label: label,
      bg: const Color(0xFFF1F5F9),
      fg: AppTheme.textSecondary,
      border: AppTheme.border,
      icon: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
