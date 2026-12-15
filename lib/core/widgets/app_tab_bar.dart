import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum AppTab { home, bookings, chats, requests, calendar, profile }

enum AppTabRole { customer, provider }

class AppTabBar extends StatelessWidget {
  const AppTabBar({
    required this.selected,
    required this.onSelected,
    this.role = AppTabRole.customer,
    super.key,
  });

  final AppTab selected;
  final ValueChanged<AppTab> onSelected;
  final AppTabRole role;

  List<({AppTab tab, String label, String asset})> get _tabs =>
      role == AppTabRole.customer
      ? const [
          (
            tab: AppTab.home,
            label: 'الرئيسية',
            asset: 'assets/icons/tab_icon_home.svg',
          ),
          (
            tab: AppTab.bookings,
            label: 'حجوزاتي',
            asset: 'assets/icons/tab_icon_bookings.svg',
          ),
          (
            tab: AppTab.chats,
            label: 'محادثاتي',
            asset: 'assets/icons/tab_icon_chats.svg',
          ),
          (
            tab: AppTab.profile,
            label: 'حسابي',
            asset: 'assets/icons/tab_icon_profile.svg',
          ),
        ]
      : const [
          (
            tab: AppTab.home,
            label: 'الرئيسية',
            asset: 'assets/icons/tab_icon_home.svg',
          ),
          (
            tab: AppTab.requests,
            label: 'الطلبات',
            asset: 'assets/icons/tab_icon_bookings.svg',
          ),
          (
            tab: AppTab.calendar,
            label: 'التقويم',
            asset: 'assets/icons/tab_icon_calendar.svg',
          ),
          (
            tab: AppTab.profile,
            label: 'حسابي',
            asset: 'assets/icons/tab_icon_profile.svg',
          ),
        ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'التنقل الرئيسي',
      child: ClipRRect(
        borderRadius: AppRadius.largeBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            height: AppDimensions.tabBarHeight,
            padding: const EdgeInsets.all(AppDimensions.tabBarPadding),
            decoration: BoxDecoration(
              color: AppColors.glassBarFill,
              borderRadius: AppRadius.largeBorderRadius,
              border: Border.all(color: AppColors.glassStrokeLight),
            ),
            child: Row(
              children: [
                for (final item in _tabs)
                  Expanded(
                    child: _TabItem(
                      label: item.label,
                      asset: item.asset,
                      selected: selected == item.tab,
                      isHome: item.tab == AppTab.home,
                      onTap: () => onSelected(item.tab),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.asset,
    required this.selected,
    required this.isHome,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool selected;
  final bool isHome;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textPrimary : AppColors.textSecondary;
    final iconWidget = SvgPicture.asset(
      asset,
      width: AppDimensions.tabIconSize,
      height: AppDimensions.tabIconSize,
      excludeFromSemantics: true,
      colorFilter: selected && isHome
          ? null
          : ColorFilter.mode(color, BlendMode.srcIn),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          height: AppDimensions.tabItemHeight,
          child: Material(
            color: selected ? AppColors.glassActiveTab : Colors.transparent,
            borderRadius: AppRadius.mediumBorderRadius,
            child: InkWell(
              borderRadius: AppRadius.mediumBorderRadius,
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  iconWidget,
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontVariations: selected
                          ? const [FontVariation('wght', 700)]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
