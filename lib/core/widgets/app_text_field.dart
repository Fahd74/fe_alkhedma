import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.enabled = true,
    this.readOnly = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.semanticLabel,
    this.suffixIcon,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final bool enabled;
  final bool readOnly;
  final int minLines;
  final int? maxLines;
  final String? semanticLabel;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: widget.semanticLabel ?? widget.label,
      hint: widget.errorText == null
          ? widget.hint
          : [if (widget.hint != null) widget.hint, widget.errorText].join('، '),
      child: Focus(
        onFocusChange: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        child: TextField(
          controller: widget.controller,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          textAlign: TextAlign.start,
          textDirection: TextDirection.rtl,
          style: AppTypography.inputLabel.copyWith(
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.glassInputFill,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelText: widget.label,
            hintText: widget.hint,
            errorText: widget.errorText,
            suffixIcon: widget.suffixIcon,
            constraints: const BoxConstraints(
              minHeight: AppDimensions.inputHeight,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            labelStyle: AppTypography.inputLabel.copyWith(
              color: AppColors.textSecondary,
            ),
            floatingLabelStyle: AppTypography.inputLabel.copyWith(
              color: widget.errorText != null
                  ? AppColors.statusDanger
                  : _focused
                  ? AppColors.brandPrimary
                  : AppColors.textSecondary,
            ),
            hintStyle: AppTypography.inputLabel.copyWith(
              color: AppColors.textSecondary,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.mediumBorderRadius,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mediumBorderRadius,
              borderSide: const BorderSide(color: AppColors.brandPrimary),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mediumBorderRadius,
              borderSide: const BorderSide(
                color: AppColors.brandPrimary,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.mediumBorderRadius,
              borderSide: const BorderSide(color: AppColors.statusDanger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppRadius.mediumBorderRadius,
              borderSide: const BorderSide(
                color: AppColors.statusDanger,
                width: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
