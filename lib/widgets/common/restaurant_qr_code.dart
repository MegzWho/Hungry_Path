import 'package:flutter/material.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:qr_flutter/qr_flutter.dart';

class RestaurantQrCode extends StatelessWidget {
  const RestaurantQrCode({
    required this.restaurantId,
    required this.restaurantName,
    super.key,
    this.size = 200,
  });

  final int restaurantId;
  final String restaurantName;
  final double size;

  String get _deepLink => 'https://hungrypath.app/restaurant/$restaurantId';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: QrImageView(
            data: _deepLink,
            size: size,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.gradientStart,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          restaurantName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          'Scan to view restaurant',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class QrCodeDialog extends StatelessWidget {
  const QrCodeDialog({
    required this.restaurantId,
    required this.restaurantName,
    super.key,
  });

  final int restaurantId;
  final String restaurantName;

  static Future<void> show(
    BuildContext context, {
    required int restaurantId,
    required String restaurantName,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => QrCodeDialog(
        restaurantId: restaurantId,
        restaurantName: restaurantName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        contentPadding: const EdgeInsets.all(24),
        content: RestaurantQrCode(
          restaurantId: restaurantId,
          restaurantName: restaurantName,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
}
