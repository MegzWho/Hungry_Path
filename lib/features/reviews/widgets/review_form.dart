import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/features/reviews/widgets/star_rating_input.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/app_card.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';

class ReviewForm extends StatefulWidget {
  const ReviewForm({
    required this.onSubmit,
    super.key,
    this.isLoading = false,
  });

  final Future<void> Function(double rating, String? comment) onSubmit;
  final bool isLoading;

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  double _rating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final comment = _commentController.text.trim();
      await widget.onSubmit(_rating, comment.isEmpty ? null : comment);
      if (mounted) {
        _commentController.clear();
        setState(() => _rating = 0);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLoading = widget.isLoading || _isSubmitting;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Write a Review',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalMd,
          Center(
            child: StarRatingInput(
              rating: _rating,
              onRatingChanged: (value) => setState(() => _rating = value),
            ),
          ),
          AppSpacing.verticalMd,
          AppTextField(
            controller: _commentController,
            maxLines: 3,
            hint: 'Share your experience (optional)',
            enabled: !isLoading,
          ),
          AppSpacing.verticalMd,
          AppButton(
            label: 'Submit Review',
            onPressed: isLoading ? null : _handleSubmit,
            isLoading: isLoading,
            fullWidth: true,
            size: AppButtonSize.large,
          ),
        ],
      ),
    );
  }
}
