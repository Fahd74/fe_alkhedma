import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    this.validator,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.textDirection = TextDirection.rtl,
    this.textAlign = TextAlign.start,
    this.autofillHints,
    this.maxLength,
    this.inputFormatters,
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
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextDirection textDirection;
  final TextAlign textAlign;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;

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
        child: TextFormField(
          controller: widget.controller,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          validator: widget.validator,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          textAlign: widget.textAlign,
          textDirection: widget.textDirection,
          autofillHints: widget.autofillHints,
          maxLength: widget.maxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          inputFormatters: widget.inputFormatters,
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
            counterText: widget.maxLength == null ? null : '',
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
