import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_colors.dart';

class PageIndicator extends StatelessWidget {
  const PageIndicator({
    required this.pageCount,
    required this.currentPage,
    super.key,
    this.activeColor,
    this.inactiveColor,
  });

  final int pageCount;
  final int currentPage;
  final Color? activeColor;
  final Color? inactiveColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveActiveColor = activeColor ?? AppColors.gradientStart;
    final effectiveInactiveColor =
        inactiveColor ?? theme.colorScheme.onSurface.withValues(alpha: 0.2);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(pageCount, (index) {
        final isActive = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? effectiveActiveColor : effectiveInactiveColor,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
