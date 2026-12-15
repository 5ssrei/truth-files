import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// 放在紙張上的輸入欄（墨色文字、底線樣式）。
class PaperTextField extends StatelessWidget {
  const PaperTextField({
    super.key,
    required this.label,
    this.controller,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofillHints,
    this.icon,
    this.fieldKey,
  });

  final String label;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final Iterable<String>? autofillHints;
  final IconData? icon;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    const underline = UnderlineInputBorder(borderSide: BorderSide(color: AppColors.inkMuted));
    return TextFormField(
      key: fieldKey,
      controller: controller,
      validator: validator,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      autofillHints: autofillHints,
      cursorColor: AppColors.red,
      style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 16)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted)),
        floatingLabelStyle: AppFonts.typewriter(const TextStyle(color: AppColors.red)),
        prefixIcon: icon == null ? null : Icon(icon, color: AppColors.inkMuted, size: 20),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.35),
        enabledBorder: underline,
        border: underline,
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.red, width: 2)),
        errorStyle: AppFonts.serif(const TextStyle(color: AppColors.stamp)),
        errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.stamp)),
        focusedErrorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.stamp, width: 2)),
      ),
    );
  }
}
