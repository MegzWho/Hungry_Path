import 'package:flutter/material.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg - AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            AppSpacing.verticalLg,
            _buildSection(
              theme,
              icon: Icons.info_outline,
              title: 'About HungryPath',
              content: 'HungryPath is a GPS-based restaurant locator designed to help '
                  'users discover local eateries in Santa Maria, Bulacan. This app was '
                  'developed as a thesis project at Immaculate Conception I-College of '
                  'Arts and Technology.',
            ),
            _buildSection(
              theme,
              icon: Icons.storage_outlined,
              title: 'Data We Collect',
              content: 'To provide our services, we collect:\n\n'
                  '• Location Data: Your GPS coordinates to show nearby restaurants\n'
                  '• Search Preferences: Cuisine types and distance filters you use\n'
                  '• Favorites: Restaurants you save as favorites\n'
                  '• Usage Analytics: App performance metrics (anonymized)',
            ),
            _buildSection(
              theme,
              icon: Icons.visibility_outlined,
              title: 'How We Use Your Data',
              content: 'Your data is used to:\n\n'
                  '• Display restaurants near your current location\n'
                  '• Provide personalized recommendations\n'
                  '• Improve app performance and user experience\n'
                  '• Generate anonymized usage statistics for research',
            ),
            _buildSection(
              theme,
              icon: Icons.security_outlined,
              title: 'Data Storage & Security',
              content: 'Your data is stored securely:\n\n'
                  '• Location data is processed in real-time and not permanently stored on our servers\n'
                  '• Preferences and favorites are stored locally on your device\n'
                  '• We use industry-standard encryption for data transmission\n'
                  '• We do not sell or share your personal data with third parties',
            ),
            _buildSection(
              theme,
              icon: Icons.schedule_outlined,
              title: 'Data Retention',
              content: 'We retain your data as follows:\n\n'
                  '• Location Data: Processed in real-time only, not stored\n'
                  '• Search History: Stored locally for 30 days, then auto-deleted\n'
                  '• Favorites: Stored until you delete them or uninstall the app\n'
                  '• Performance Metrics: Anonymized data retained for 1 year for research\n'
                  '• Account Data: Retained while account is active; deleted 30 days after account deletion request',
            ),
            _buildSection(
              theme,
              icon: Icons.check_circle_outline,
              title: 'Consent Management',
              content: 'You can manage your privacy preferences:\n\n'
                  '• Location Access: Can be revoked in device settings at any time\n'
                  '• Analytics: Can opt-out in Settings > Privacy > Analytics\n'
                  '• Notifications: Manageable in device settings\n\n'
                  'By using HungryPath, you consent to data collection as described. '
                  'You may withdraw consent at any time by adjusting settings or deleting your account.',
            ),
            _buildSection(
              theme,
              icon: Icons.map_outlined,
              title: 'Third-Party Services',
              content: 'HungryPath uses the following third-party services:\n\n'
                  '• Google Maps API: For navigation and map display\n'
                  '• Supabase: For restaurant database and authentication\n'
                  '• OpenStreetMap: For alternative map tiles\n\n'
                  'These services have their own privacy policies.',
            ),
            _buildSection(
              theme,
              icon: Icons.gavel_outlined,
              title: 'Your Rights',
              content: 'Under the Data Privacy Act of 2012 (Republic Act No. 10173), you have the right to:\n\n'
                  '• Access your personal data\n'
                  '• Correct inaccurate data\n'
                  '• Delete your data ("Right to be Forgotten")\n'
                  '• Object to data processing\n'
                  '• Data portability\n\n'
                  'You can exercise these rights through the app settings.',
            ),
            _buildSection(
              theme,
              icon: Icons.delete_outline,
              title: 'Data Deletion',
              content: 'You can delete your data at any time:\n\n'
                  '• Go to Settings > Delete My Data\n'
                  '• This will remove all locally stored preferences and favorites\n'
                  '• Uninstalling the app also removes all local data',
            ),
            _buildSection(
              theme,
              icon: Icons.contact_mail_outlined,
              title: 'Contact Us',
              content: 'For privacy-related inquiries, contact the developers:\n\n'
                  'Juan Miguel P. Losañez\n'
                  'Eiri Saki Aurelio\n\n'
                  'Immaculate Conception I-College of Arts and Technology\n'
                  'Santa Maria, Bulacan',
            ),
            _buildSection(
              theme,
              icon: Icons.science_outlined,
              title: 'Research Use',
              content: 'This application was developed as part of an academic thesis. '
                  'Anonymized usage data may be used for:\n\n'
                  '• ISO/IEC 25010 software quality evaluation\n'
                  '• Performance benchmarking research\n'
                  '• Academic publication\n\n'
                  'No personally identifiable information is included in research data.',
            ),
            AppSpacing.verticalMd,
            _buildLastUpdated(theme),
            AppSpacing.verticalXl,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) => Container(
      padding: const EdgeInsets.all(AppSpacing.lg - AppSpacing.xs),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.borderRadiusLarge),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppSpacing.sm + AppSpacing.xs),
            ),
            child: const Icon(
              Icons.privacy_tip_outlined,
              color: Colors.white,
              size: 32,
            ),
          ),
          AppSpacing.horizontalMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Privacy Matters',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                AppSpacing.verticalXs,
                Text(
                  'We are committed to protecting your personal data',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

  Widget _buildSection(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String content,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg - AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.gradientStart, size: AppSpacing.iconSize),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppSpacing.sm + AppSpacing.xs),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildLastUpdated(ThemeData theme) => Center(
      child: Text(
        'Last Updated: January 2026\nVersion 1.0',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
}
