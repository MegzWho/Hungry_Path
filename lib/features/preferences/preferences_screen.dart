import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/utils/distance_utils.dart';
import 'package:hungry_path/data/models/user_profile.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/services/consent_service.dart';
import 'package:hungry_path/services/map_tile_cache_service.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  static const int _maxCuisines = 5;
  final Set<String> _selectedCuisines = {};
  int? _selectedDistance;
  bool _openNow = false;
  bool _hiddenOnly = false;
  bool _initialized = false;
  bool _isSaving = false;

  void _seedFromProfile(UserProfile profile) {
    if (_initialized) return;
    _selectedCuisines
      ..clear()
      ..addAll(profile.favoriteCuisines);
    _selectedDistance = profile.preferredDistanceMeters;
    _openNow = profile.prefOpenNow;
    _hiddenOnly = profile.prefHiddenOnly;
    _initialized = true;
  }

  Future<void> _savePreferences() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final prefs = ref.read(userPreferenceServiceProvider);
      await prefs.saveFavoriteCuisines(_selectedCuisines.toList());
      await prefs.updateFilterPreferences(
        maxDistanceMeters: _selectedDistance,
        openNow: _openNow,
        hiddenOnly: _hiddenOnly,
      );
      ref.read(filterProvider.notifier).setMaxDistance(_selectedDistance);
      ref.read(filterProvider.notifier).setOpenNow(_openNow);
      ref.read(filterProvider.notifier).setHiddenOnly(_hiddenOnly);
      ref.invalidate(currentUserProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferences saved.')),
        );
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final cuisinesAsync = ref.watch(cuisineListProvider);
    final theme = Theme.of(context);

    if (!session.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Preferences')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Please log in to edit preferences.'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preferences'),
        centerTitle: false,
      ),
      body: profileAsync.when(
        data: (profile) {
          final effectiveProfile = profile ?? UserProfile(
            id: session.userId,
            displayName: session.userName,
            role: 'user',
            favoriteCuisines: const [],
            recentCuisines: const [],
            preferredDistanceMeters: null, // FIXED
            prefOpenNow: false,
            prefHiddenOnly: false,
          );

          if (!_initialized) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() => _seedFromProfile(effectiveProfile));
            });
          }

          return cuisinesAsync.when(
            data: (cuisines) {
              final options = cuisines
                  .where((item) => item.toLowerCase() != 'all')
                  .toSet()
                  .toList()
                ..sort();
              return SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            child: const Icon(Icons.person, color: AppColors.primary),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(session.userName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                              Text(session.userEmail, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ],
                      ),
                    ),

                    _buildSectionContainer(
                      context,
                      title: 'Taste Preferences',
                      icon: Icons.restaurant_menu,
                      children: [
                        Text(
                          'Pick up to $_maxCuisines cuisines to personalize recommendations.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.appColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: options.map((cuisine) {
                            final isSelected = _selectedCuisines.contains(cuisine);
                            final isDisabled =
                                _selectedCuisines.length >= _maxCuisines && !isSelected;
                            
                            return FilterChip(
                              label: Text(cuisine),
                              selected: isSelected,
                              selectedColor: AppColors.primary.withOpacity(0.15),
                              checkmarkColor: AppColors.primary,
                              onSelected: isDisabled
                                  ? null
                                  : (_) {
                                      setState(() {
                                        if (isSelected) {
                                          _selectedCuisines.remove(cuisine);
                                        } else {
                                          _selectedCuisines.add(cuisine);
                                        }
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    AppSpacing.verticalLg,

                    _buildSectionContainer(
                      context,
                      title: 'Default Filters',
                      icon: Icons.tune,
                      children: [
                        DropdownButtonFormField<String>(
                          value: _distanceLabel(_selectedDistance),
                          decoration: const InputDecoration(labelText: 'Search radius'),
                          items: DistanceUtils.distanceFilters.keys.map((label) => 
                            DropdownMenuItem(value: label, child: Text(label)),
                          ).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDistance = DistanceUtils.getDistanceMetersFromLabel(value ?? 'All');
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildSwitchTile(
                          context,
                          title: 'Open now',
                          value: _openNow,
                          onChanged: (val) => setState(() => _openNow = val),
                        ),
                        _buildSwitchTile(
                          context,
                          title: 'Hidden spots only',
                          value: _hiddenOnly,
                          onChanged: (val) => setState(() => _hiddenOnly = val),
                        ),
                      ],
                    ),
                    AppSpacing.verticalLg,

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : () => _savePreferences(),
                        child: _isSaving
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Save Preferences'),
                      ),
                    ),
                    AppSpacing.verticalLg,

                    _buildPrivacySection(context),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('Error: $error')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
      ),
    );
  }

  Widget _buildSectionContainer(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.inputBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      value: value,
      activeColor: AppColors.primary,
      onChanged: onChanged,
    );

  String _distanceLabel(int? meters) {
    if (meters == null) return 'All';
    for (final entry in DistanceUtils.distanceFilters.entries) {
      if (entry.value == meters) return entry.key;
    }
    return 'All';
  }

  Widget _buildPrivacySection(BuildContext context) => Column(
      children: [
        _buildPrivacyTile(context, icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', onTap: () => context.push('/privacy')),
        _buildPrivacyTile(context, icon: Icons.analytics_outlined, title: 'Performance Metrics', onTap: () => context.push('/metrics')),
        _buildPrivacyTile(context, icon: Icons.assignment_outlined, title: 'Quality Survey', onTap: () => context.push('/survey')),
      ],
    );

  Widget _buildPrivacyTile(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap}) => ListTile(
      leading: Icon(icon, color: AppColors.secondary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
}
