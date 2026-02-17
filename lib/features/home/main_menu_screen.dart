import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/providers/favorites_providers.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/widgets/common/app_card.dart';

class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning!';
    if (hour < 17) return 'Good Afternoon!';
    return 'Good Evening!';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final userProfile = ref.watch(currentUserProfileProvider).valueOrNull;
    final isAdmin = userProfile?.isAdmin ?? false;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              _buildHeader(context, userProfile),
              AppSpacing.verticalLg,

              // Search Bar
              _buildSearchBar(context),
              AppSpacing.verticalLg,

              // Navigation Grid
              _buildNavigationGrid(context, ref, isAdmin),
              AppSpacing.verticalLg,

              // Featured / Quick Action (Map Preview)
              _buildMapPreview(context),
              AppSpacing.verticalXl,

              // Bottom Actions (Logout)
              _buildBottomActions(context, ref),
              AppSpacing.verticalMd,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, dynamic userProfile) {
    final colors = context.appColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _greeting,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            AppSpacing.verticalXs,
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  size: 16,
                  color: AppColors.primary,
                ),
                AppSpacing.horizontalXs,
                Text(
                  'Santa Maria, Bulacan',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Text(
            userProfile?.displayName?.substring(0, 1).toUpperCase() ?? 'U',
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final colors = context.appColors;
    return GestureDetector(
      onTap: () => context.push('/restaurants'),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: colors.inputBackground,
          borderRadius: BorderRadius.circular(AppSpacing.borderRadiusLarge),
          border: Border.all(color: colors.inputBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: colors.textSecondary),
            AppSpacing.horizontalMd,
            Text(
              'Search restaurants...',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationGrid(BuildContext context, WidgetRef ref, bool isAdmin) =>
    GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.1,
      children: [
        _MenuCard(
          title: 'Map View',
          icon: Icons.map_outlined,
          color: AppColors.primary,
          onTap: () => context.push('/map'),
          description: 'Explore visually',
        ),
        _MenuCard(
          title: 'Browse',
          icon: Icons.restaurant_menu,
          color: AppColors.secondary,
          onTap: () => context.push('/restaurants'),
          description: 'All eateries',
        ),
        Consumer(
          builder: (context, ref, child) {
            final count = ref.watch(favoriteCountProvider);
            return _MenuCard(
              title: 'Favorites',
              icon: count > 0 ? Icons.favorite : Icons.favorite_border,
              color: Colors.redAccent,
              onTap: () => context.push('/favorites'),
              badgeCount: count,
              description: 'Your top picks',
            );
          },
        ),
        // If Admin, show Admin Dashboard card, else show Preferences
        if (isAdmin)
          _MenuCard(
            title: 'Admin Panel',
            icon: Icons.admin_panel_settings,
            color: Colors.deepPurple,
            onTap: () => context.push('/admin'),
            description: 'Manage app data',
          )
        else
          _MenuCard(
            title: 'Preferences',
            icon: Icons.tune,
            color: Colors.blueGrey,
            onTap: () => context.push('/preferences'),
            description: 'Customize app',
          ),
      ],
    );

  Widget _buildMapPreview(BuildContext context) => AppCard(
      padding: EdgeInsets.zero,
      borderRadius: AppSpacing.borderRadiusLarge,
      onTap: () => context.push('/map'),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadiusLarge),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE3F2FD),
              Color(0xFFBBDEFB),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(
                Icons.map,
                size: 140,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            Padding(
              padding: AppSpacing.cardPadding,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
                    ),
                    child: const Icon(
                      Icons.near_me,
                      color: AppColors.primary,
                    ),
                  ),
                  AppSpacing.horizontalMd,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Nearby Restaurants',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1565C0),
                            ),
                      ),
                      Text(
                        'Find spots near you',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF1976D2),
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

  Widget _buildBottomActions(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final userProfile = ref.watch(currentUserProfileProvider).valueOrNull;
    final isAdmin = userProfile?.isAdmin ?? false;

    return Column(
      children: [
        // Preferences link for Admins (since Panel replaces it in grid)
        if (isAdmin)
          TextButton.icon(
            onPressed: () => context.push('/preferences'),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('App Preferences'),
          ),

        // Logout Button
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () async {
              await ref.read(sessionProvider.notifier).logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: Icon(Icons.logout, color: colors.textSecondary),
            label: Text(
              'Log Out',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 16,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badgeCount = 0,
    this.description,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final int badgeCount;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return AppCard(
      onTap: onTap,
      elevation: AppCardElevation.low,
      padding: AppSpacing.cardPadding,
      borderRadius: AppSpacing.borderRadiusLarge,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: color,
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
              ),
              if (description != null) ...[
                AppSpacing.verticalXs,
                Text(
                  description!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 11,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
          if (badgeCount > 0)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : badgeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
