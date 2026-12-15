import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

const double kMinTouch = 44;

/// 主按鈕：深紅。
class RedButton extends StatelessWidget {
  const RedButton({super.key, required this.label, this.onPressed, this.icon, this.loading = false, this.expand = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return _BaseButton(
      label: label,
      icon: icon,
      loading: loading,
      expand: expand,
      onPressed: onPressed,
      background: AppColors.red,
      foreground: AppColors.paper,
      border: const Color(0xFF5E1A12),
    );
  }
}

/// 金色紙條按鈕。
class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, this.onPressed, this.icon, this.loading = false, this.expand = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return _BaseButton(
      label: label,
      icon: icon,
      loading: loading,
      expand: expand,
      onPressed: onPressed,
      background: AppColors.gold,
      foreground: AppColors.ink,
      border: AppColors.goldDeep,
    );
  }
}

/// 外框按鈕（次要動作）。[onPaper] 為 true 時用墨色，放在紙張上使用。
class FileOutlineButton extends StatelessWidget {
  const FileOutlineButton({super.key, required this.label, this.onPressed, this.icon, this.onPaper = false, this.expand = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool onPaper;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final color = onPaper ? AppColors.ink : AppColors.gold;
    return _BaseButton(
      label: label,
      icon: icon,
      expand: expand,
      onPressed: onPressed,
      background: Colors.transparent,
      foreground: color,
      border: color,
    );
  }
}

class _BaseButton extends StatelessWidget {
  const _BaseButton({
    required this.label,
    required this.onPressed,
    required this.background,
    required this.foreground,
    required this.border,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final Color border;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final child = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: foreground))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: foreground), const SizedBox(width: 8)],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.serif(TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ),
              ),
            ],
          );
    final button = Opacity(
      opacity: enabled || loading ? 1 : 0.5,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3), side: BorderSide(color: border, width: 1.5)),
        elevation: background == Colors.transparent ? 0 : 3,
        shadowColor: Colors.black,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(3),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTouch, minWidth: kMinTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Center(widthFactor: expand ? null : 1, child: child),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
