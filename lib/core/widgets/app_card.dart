import 'package:flutter/material.dart';

import '../tokens/app_dimensions.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_colors.dart';

class AppCard extends StatelessWidget {
  const AppCard({required this.child, this.padding, this.onTap, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.bgSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.largeBorderRadius,
        side: const BorderSide(color: AppColors.borderDefault),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.largeBorderRadius,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(AppDimensions.cardPadding),
          child: child,
        ),
      ),
    );
  }
}
