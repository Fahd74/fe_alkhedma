import 'package:flutter/material.dart';

import 'app_button.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  String? confirmLabel,
  String cancelLabel = 'إغلاق',
  VoidCallback? onConfirm,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: AppTypography.headingSection),
      content: content,
      actions: [
        if (confirmLabel != null)
          AppButton(
            label: confirmLabel,
            variant: AppButtonVariant.primary,
            expand: false,
            onPressed: onConfirm,
          ),
        const SizedBox(width: AppSpacing.sm),
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.secondary,
          expand: false,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
