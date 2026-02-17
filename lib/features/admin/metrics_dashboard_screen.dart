import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hungry_path/core/analytics/analytics_service.dart';
import 'package:hungry_path/core/analytics/device_benchmark.dart';
import 'package:hungry_path/core/analytics/metrics_storage.dart';
import 'package:hungry_path/core/analytics/performance_event.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/widgets/common/app_card.dart';

/// Metrics dashboard for thesis data collection and analysis.
///
/// Displays performance metrics aligned with ISO/IEC 25010 quality characteristics:
/// - Performance Efficiency: response times, resource usage
/// - Reliability: success rates, error tracking
class MetricsDashboardScreen extends ConsumerStatefulWidget {
  const MetricsDashboardScreen({super.key});

  @override
  ConsumerState<MetricsDashboardScreen> createState() =>
      _MetricsDashboardScreenState();
}

class _MetricsDashboardScreenState
    extends ConsumerState<MetricsDashboardScreen> {
  bool _isExporting = false;
  DeviceInfo? _deviceInfo;

  @override
  void initState() {
    super.initState();
    _loadDeviceInfo();
  }

  Future<void> _loadDeviceInfo() async {
    final info = await DeviceBenchmark.instance.getDeviceInfo();
    if (mounted) {
      setState(() => _deviceInfo = info);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(metricsSummaryProvider);
    final sessionStats = ref.watch(sessionStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance Metrics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(metricsSummaryProvider),
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download),
            onPressed: _isExporting ? null : _exportToCsv,
            tooltip: 'Export CSV',
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (summary) => SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Device Info Card
              _buildSectionTitle(theme, 'Test Device'),
              _buildDeviceInfoCard(theme),
              AppSpacing.verticalLg,

              // Session Stats Card
              _buildSectionTitle(theme, 'Current Session'),
              _buildSessionStatsCard(theme, sessionStats),
              AppSpacing.verticalLg,

              // Overall Summary
              _buildSectionTitle(theme, 'Performance Summary'),
              _buildSummaryCard(theme, summary),
              AppSpacing.verticalLg,

              // Response Times by Type
              _buildSectionTitle(theme, 'Average Response Times'),
              _buildResponseTimesCard(theme, summary),
              AppSpacing.verticalLg,

              // Data Range
              if (summary.oldestEvent != null) ...[
                _buildSectionTitle(theme, 'Data Collection Period'),
                _buildDataRangeCard(theme, summary),
                AppSpacing.verticalLg,
              ],

              // Recent Events
              _buildSectionTitle(theme, 'Recent Events'),
              _buildRecentEventsCard(theme),
              AppSpacing.verticalLg,

              // Actions
              _buildActionsCard(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      );

  Widget _buildDeviceInfoCard(ThemeData theme) {
    if (_deviceInfo == null) {
      return const AppCard(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final info = _deviceInfo!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                info.platform == 'Android'
                    ? Icons.android
                    : info.platform == 'iOS'
                        ? Icons.apple
                        : Icons.computer,
                color: AppColors.gradientStart,
                size: 32,
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${info.manufacturer} ${info.model}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      info.osVersion,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              _buildDeviceTierBadge(theme, info.deviceTier),
            ],
          ),
          AppSpacing.verticalMd,
          Row(
            children: [
              _buildInfoChip(theme, 'SDK ${info.sdkVersion ?? "N/A"}'),
              AppSpacing.horizontalSm,
              _buildInfoChip(
                theme,
                info.isPhysicalDevice ? 'Physical Device' : 'Emulator',
              ),
              AppSpacing.horizontalSm,
              if (info.meetsMinimumRequirements)
                _buildInfoChip(theme, 'Requirements Met', Colors.green)
              else
                _buildInfoChip(theme, 'Below Min Req', Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceTierBadge(ThemeData theme, String tier) {
    final color = switch (tier) {
      'High-end' => Colors.green,
      'Mid-range' => Colors.blue,
      'Low-end' => Colors.orange,
      _ => Colors.grey,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppSpacing.borderRadiusSmall),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        tier,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildInfoChip(ThemeData theme, String label, [Color? color]) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: (color ?? theme.colorScheme.primary).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.borderRadiusSmall),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color ?? theme.colorScheme.primary,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

  Widget _buildSessionStatsCard(ThemeData theme, SessionStats stats) => AppCard(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  theme,
                  Icons.timer_outlined,
                  _formatDuration(stats.sessionDuration),
                  'Duration',
                ),
                _buildStatItem(
                  theme,
                  Icons.visibility_outlined,
                  stats.screenViewCount.toString(),
                  'Screens',
                ),
                _buildStatItem(
                  theme,
                  Icons.restaurant_outlined,
                  stats.restaurantViewCount.toString(),
                  'Restaurants',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  theme,
                  Icons.filter_list,
                  stats.filterApplyCount.toString(),
                  'Filters',
                ),
                _buildStatItem(
                  theme,
                  Icons.search,
                  stats.searchCount.toString(),
                  'Searches',
                ),
                const SizedBox(width: 80), // Spacer for alignment
              ],
            ),
          ],
        ),
      );

  Widget _buildStatItem(
    ThemeData theme,
    IconData icon,
    String value,
    String label,
  ) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.gradientStart),
          AppSpacing.verticalXs,
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      );

  Widget _buildSummaryCard(ThemeData theme, MetricsSummary summary) => AppCard(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  theme,
                  Icons.analytics_outlined,
                  summary.totalEvents.toString(),
                  'Total Events',
                ),
                _buildStatItem(
                  theme,
                  Icons.check_circle_outline,
                  '${summary.successRate.toStringAsFixed(1)}%',
                  'Success Rate',
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildResponseTimesCard(ThemeData theme, MetricsSummary summary) {
    final relevantTypes = [
      PerformanceEventType.appStartup,
      PerformanceEventType.mapLoad,
      PerformanceEventType.restaurantFetch,
      PerformanceEventType.restaurantDetailLoad,
      PerformanceEventType.locationFetch,
      PerformanceEventType.nearbyPlacesSearch,
    ];

    final items = relevantTypes
        .where((type) => summary.averageFor(type) > 0)
        .map(
          (type) => _ResponseTimeItem(
            type: type,
            avgMs: summary.averageFor(type),
          ),
        )
        .toList();

    if (items.isEmpty) {
      return AppCard(
        child: Text(
          'No response time data collected yet.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    return AppCard(
      child: Column(
        children: items.map((item) => _buildResponseTimeRow(theme, item)).toList(),
      ),
    );
  }

  Widget _buildResponseTimeRow(ThemeData theme, _ResponseTimeItem item) {
    final label = _eventTypeLabel(item.type);
    final color = _responseTimeColor(item.avgMs);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            flex: 3,
            child: LinearProgressIndicator(
              value: (item.avgMs / 5000).clamp(0.0, 1.0),
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            child: Text(
              '${item.avgMs.toStringAsFixed(0)} ms',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataRangeCard(ThemeData theme, MetricsSummary summary) => AppCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('From', style: theme.textTheme.bodySmall),
                Text(
                  _formatDate(summary.oldestEvent),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Icon(Icons.arrow_forward, color: AppColors.gradientStart),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('To', style: theme.textTheme.bodySmall),
                Text(
                  _formatDate(summary.newestEvent),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildRecentEventsCard(ThemeData theme) {
    final eventsAsync = ref.watch(allPerformanceEventsProvider);

    return eventsAsync.when(
      loading: () => const AppCard(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => AppCard(
        child: Text('Error loading events: $e'),
      ),
      data: (events) {
        final recent = events.reversed.take(10).toList();
        if (recent.isEmpty) {
          return AppCard(
            child: Text(
              'No events recorded yet.',
              style: theme.textTheme.bodyMedium,
            ),
          );
        }

        return AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: recent
                .map((event) => ListTile(
                      leading: Icon(
                        event.success ? Icons.check_circle : Icons.error,
                        color: event.success ? Colors.green : Colors.red,
                      ),
                      title: Text(_eventTypeLabel(event.eventType)),
                      subtitle: Text(_formatTime(event.timestamp)),
                      trailing: Text(
                        '${event.durationMs} ms',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),)
                .toList(),
          ),
        );
      },
    );
  }

  Widget _buildActionsCard(ThemeData theme) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Data Management',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _exportToCsv,
              icon: const Icon(Icons.download),
              label: const Text('Export to CSV'),
            ),
            AppSpacing.verticalSm,
            OutlinedButton.icon(
              onPressed: _copyToClipboard,
              icon: const Icon(Icons.copy),
                label: const Text('Copy CSV to Clipboard'),
              ),
              AppSpacing.verticalSm,
              OutlinedButton.icon(
                onPressed: _clearMetrics,
                icon: const Icon(Icons.delete_outline),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                ),
                label: const Text('Clear All Metrics'),
              ),
            ],
          ),
        );

  Future<void> _exportToCsv() async {
    setState(() => _isExporting = true);
    try {
      final analytics = ref.read(analyticsServiceProvider);
      final metricsCSv = await analytics.storage.exportToCsv();
      
      // Include device info in export
      final deviceInfo = await DeviceBenchmark.instance.getDeviceInfo();
      final deviceCsv = '# Device Info\n${DeviceInfo.csvHeader}\n${deviceInfo.toCsvRow()}\n\n';
      
      final fullCsv = '$deviceCsv# Performance Metrics\n$metricsCSv';
      
      await Clipboard.setData(ClipboardData(text: fullCsv));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV with device info copied to clipboard!')),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _copyToClipboard() async {
    final analytics = ref.read(analyticsServiceProvider);
    final csv = await analytics.storage.exportToCsv();
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CSV copied to clipboard!')),
      );
    }
  }

  Future<void> _clearMetrics() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Metrics?'),
        content: const Text(
          'This will permanently delete all collected performance data. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      final analytics = ref.read(analyticsServiceProvider);
      await analytics.storage.clear();
      ref.invalidate(metricsSummaryProvider);
      ref.invalidate(allPerformanceEventsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All metrics cleared.')),
        );
      }
    }
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) {
      return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    } else if (d.inMinutes > 0) {
      return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
    } else {
      return '${d.inSeconds}s';
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.month}/${date.day}/${date.year}';
  }

  String _formatTime(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}:'
      '${date.second.toString().padLeft(2, '0')}';

  String _eventTypeLabel(PerformanceEventType type) => switch (type) {
        PerformanceEventType.appStartup => 'App Startup',
        PerformanceEventType.mapLoad => 'Map Load',
        PerformanceEventType.restaurantFetch => 'Restaurant Fetch',
        PerformanceEventType.filterApply => 'Filter Apply',
        PerformanceEventType.restaurantDetailLoad => 'Detail Load',
        PerformanceEventType.nearbyPlacesSearch => 'Nearby Search',
        PerformanceEventType.distanceCalculation => 'Distance Calc',
        PerformanceEventType.locationFetch => 'Location Fetch',
        PerformanceEventType.cacheHit => 'Cache Hit',
        PerformanceEventType.cacheMiss => 'Cache Miss',
        PerformanceEventType.navigation => 'Navigation',
        PerformanceEventType.searchQuery => 'Search Query',
        PerformanceEventType.recommendationBuild => 'Recommendations',
        PerformanceEventType.other => 'Other',
      };

  Color _responseTimeColor(double ms) {
    if (ms < 500) return Colors.green;
    if (ms < 1500) return Colors.orange;
    return Colors.red;
  }
}

class _ResponseTimeItem {
  const _ResponseTimeItem({required this.type, required this.avgMs});
  final PerformanceEventType type;
  final double avgMs;
}
