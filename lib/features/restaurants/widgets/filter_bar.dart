import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';

/// Filter bar widget for restaurant list
/// Migrated from spinnerCuisine, spinnerDistance, and checkOpenNow in Java
class FilterBar extends StatelessWidget {

  const FilterBar({
    required this.cuisines, required this.selectedCuisine, required this.selectedDistance, required this.maxPriceLevel, required this.openNowOnly, required this.hiddenOnly, required this.services, required this.selectedServices, required this.onCuisineChanged, required this.onDistanceChanged, required this.onPriceLevelChanged, required this.onOpenNowChanged, required this.onHiddenOnlyChanged, required this.onServiceToggled, super.key,
    this.hiddenCount,
  });
  final List<String> cuisines;
  final String selectedCuisine;
  final int? selectedDistance;
  final int? maxPriceLevel;
  final bool openNowOnly;
  final bool hiddenOnly;
  final int? hiddenCount;
  final List<String> services;
  final List<String> selectedServices;
  final ValueChanged<String> onCuisineChanged;
  final ValueChanged<int?> onDistanceChanged;
  final ValueChanged<int?> onPriceLevelChanged;
  final ValueChanged<bool> onOpenNowChanged;
  final ValueChanged<bool> onHiddenOnlyChanged;
  final ValueChanged<String> onServiceToggled;

  @override
  Widget build(BuildContext context) {
    final priceLabels = _priceFilters.keys.toList();
    return Padding(
      padding: AppSpacing.screenPaddingHorizontal,
      child: Column(
        children: [
          // Dropdowns Row
          Row(
            children: [
              // Cuisine Dropdown
              Expanded(
                child: _buildDropdown<String>(
                  context,
                  value: selectedCuisine,
                  items: cuisines,
                  onChanged: (value) {
                    if (value != null) onCuisineChanged(value);
                  },
                  labelBuilder: (item) => item,
                ),
              ),
              AppSpacing.horizontalSm,

              // Distance Dropdown
              Expanded(
                child: _buildDropdown<String>(
                  context,
                  value: _getDistanceLabel(selectedDistance),
                  items: DistanceUtils.distanceFilters.keys.toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onDistanceChanged(DistanceUtils.getDistanceMetersFromLabel(value));
                    }
                  },
                  labelBuilder: (item) => item,
                ),
            ),
          ],
        ),
        AppSpacing.verticalSm,

        // Budget Dropdown
        _buildDropdown<String>(
            context,
            value: _getPriceLabel(maxPriceLevel),
            items: priceLabels,
            onChanged: (value) {
              if (value != null) {
                onPriceLevelChanged(_priceFilters[value]);
              }
            },
          labelBuilder: (item) => item,
        ),
        AppSpacing.verticalSm,

        // Open Now Checkbox
        Row(
            children: [
              Checkbox(
                value: openNowOnly,
                onChanged: (value) => onOpenNowChanged(value ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              GestureDetector(
                onTap: () => onOpenNowChanged(!openNowOnly),
                child: const Text(
                  AppStrings.openNow,
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Checkbox(
                value: hiddenOnly,
                onChanged: (value) => onHiddenOnlyChanged(value ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              GestureDetector(
                onTap: () => onHiddenOnlyChanged(!hiddenOnly),
                child: const Text(
                  AppStrings.hiddenOnly,
                  style: TextStyle(fontSize: 14),
                ),
              ),
            if (hiddenCount != null && hiddenCount! > 0) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppSpacing.borderRadiusCircular),
                ),
                  child: Text(
                    '$hiddenCount',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.teal,
                    ),
                  ),
                ),
              ],
          ],
        ),
        if (services.isNotEmpty) ...[
          AppSpacing.verticalXs,
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppStrings.services,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          AppSpacing.verticalSm,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: services.map((service) => FilterChip(
                label: Text(service),
                selected: selectedServices.contains(service),
                onSelected: (_) => onServiceToggled(service),
              ),).toList(),
          ),
        ],
        AppSpacing.verticalSm,
      ],
    ),
  );
  }

  String _getDistanceLabel(int? meters) {
    if (meters == null) return 'All';
    for (final entry in DistanceUtils.distanceFilters.entries) {
      if (entry.value == meters) return entry.key;
    }
    return 'All';
  }

  String _getPriceLabel(int? priceLevel) {
    if (priceLevel == null) return 'Any';
    for (final entry in _priceFilters.entries) {
      if (entry.value == priceLevel) return entry.key;
    }
    return 'Any';
  }

  Widget _buildDropdown<T>(
    BuildContext context, {
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    required String Function(T) labelBuilder,
  }) => Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + AppSpacing.xs),
      decoration: BoxDecoration(
        border: Border.all(color: context.appColors.inputBorder),
        borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          items: items.map((item) => DropdownMenuItem<T>(
              value: item,
              child: Text(
                labelBuilder(item),
                overflow: TextOverflow.ellipsis,
              ),
            ),).toList(),
          onChanged: onChanged,
        ),
      ),
    );

  static const Map<String, int?> _priceFilters = {
    'Any': null,
    r'$': 1,
    r'$$': 2,
    r'$$$': 3,
    r'$$$$': 4,
  };
}
