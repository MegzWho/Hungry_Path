import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/app_card.dart';

/// ISO/IEC 25010 Software Quality Evaluation Survey.
///
/// This screen presents a Likert-scale questionnaire for evaluating
/// the app against ISO/IEC 25010 quality characteristics as required
/// by the thesis methodology.
class QualitySurveyScreen extends StatefulWidget {
  const QualitySurveyScreen({super.key});

  @override
  State<QualitySurveyScreen> createState() => _QualitySurveyScreenState();
}

class _QualitySurveyScreenState extends State<QualitySurveyScreen> {
  final Map<String, int> _responses = {};
  String _respondentType = 'End User';
  bool _isSubmitting = false;

  /// ISO/IEC 25010 quality characteristics and questions.
  static const List<_QualityCategory> _categories = [
    _QualityCategory(
      name: 'Functional Suitability',
      description: 'Does the app provide complete and correct information?',
      questions: [
        'The app displays accurate restaurant information (name, address, hours).',
        'The GPS location is accurate and reliable.',
        'The filtering system works correctly.',
        'The search feature returns relevant results.',
      ],
    ),
    _QualityCategory(
      name: 'Performance Efficiency',
      description: 'How fast and responsive is the application?',
      questions: [
        'The app loads quickly on startup.',
        'The map displays restaurants without noticeable delay.',
        'Filtering and search respond quickly.',
        'Navigating between screens is smooth.',
      ],
    ),
    _QualityCategory(
      name: 'Compatibility',
      description: 'Does the app work well on different devices?',
      questions: [
        'The app works properly on my device.',
        'The layout displays correctly on my screen size.',
        'All features function as expected.',
      ],
    ),
    _QualityCategory(
      name: 'Usability',
      description: 'How easy is the app to learn and use?',
      questions: [
        'The app is easy to navigate.',
        'I can find restaurants without difficulty.',
        'The icons and buttons are self-explanatory.',
        'The overall design is visually appealing.',
        'I would recommend this app to others.',
      ],
    ),
    _QualityCategory(
      name: 'Reliability',
      description: 'Does the app work consistently without errors?',
      questions: [
        'The app runs without crashing.',
        'Restaurant data loads consistently.',
        'The app recovers gracefully from errors.',
      ],
    ),
    _QualityCategory(
      name: 'Security',
      description: 'How well does the app protect user data?',
      questions: [
        'I feel my location data is handled securely.',
        'The privacy policy is clear and understandable.',
        'I trust the app with my information.',
      ],
    ),
  ];

  String _getQuestionKey(int categoryIndex, int questionIndex) =>
      '${categoryIndex}_$questionIndex';

  double? _getCategoryAverage(int categoryIndex) {
    final category = _categories[categoryIndex];
    final responses = <int>[];
    for (var i = 0; i < category.questions.length; i++) {
      final key = _getQuestionKey(categoryIndex, i);
      if (_responses.containsKey(key)) {
        responses.add(_responses[key]!);
      }
    }
    if (responses.isEmpty) return null;
    return responses.reduce((a, b) => a + b) / responses.length;
  }

  double? get _overallAverage {
    if (_responses.isEmpty) return null;
    final sum = _responses.values.reduce((a, b) => a + b);
    return sum / _responses.length;
  }

  int get _totalQuestions =>
      _categories.fold(0, (sum, cat) => sum + cat.questions.length);

  bool get _isComplete => _responses.length == _totalQuestions;

  String _interpretScore(double score) {
    if (score >= 4.21) return 'Highly Acceptable';
    if (score >= 3.41) return 'Acceptable';
    if (score >= 2.61) return 'Moderately Acceptable';
    if (score >= 1.81) return 'Slightly Acceptable';
    return 'Not Acceptable';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quality Evaluation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _responses.isNotEmpty ? _exportResults : null,
            tooltip: 'Export Results',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            AppSpacing.verticalLg,
            _buildRespondentTypeSelector(theme),
            AppSpacing.verticalLg,
            _buildLikertScaleLegend(theme),
            AppSpacing.verticalLg,
            ..._categories.asMap().entries.map(
                  (entry) => _buildCategorySection(theme, entry.key, entry.value),
                ),
            AppSpacing.verticalLg,
            if (_isComplete) _buildResultsSummary(theme),
            AppSpacing.verticalLg,
            _buildSubmitButton(),
            AppSpacing.verticalXl,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) => Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
          ),
          borderRadius: BorderRadius.circular(AppSpacing.borderRadiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.assignment, color: Colors.white, size: 32),
                AppSpacing.horizontalMd,
                Expanded(
                  child: Text(
                    'ISO/IEC 25010 Evaluation',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.verticalSm,
            Text(
              'Please rate each statement using the 5-point scale. '
              'Your feedback helps evaluate the software quality.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      );

  Widget _buildRespondentTypeSelector(ThemeData theme) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Respondent Type',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            AppSpacing.verticalSm,
            Wrap(
              spacing: AppSpacing.sm,
              children: ['End User', 'IT Expert'].map((type) {
                final isSelected = _respondentType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _respondentType = type),
                );
              }).toList(),
            ),
          ],
        ),
      );

  Widget _buildLikertScaleLegend(ThemeData theme) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rating Scale',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            AppSpacing.verticalSm,
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ScaleItem(value: 1, label: 'Strongly\nDisagree'),
                _ScaleItem(value: 2, label: 'Disagree'),
                _ScaleItem(value: 3, label: 'Neutral'),
                _ScaleItem(value: 4, label: 'Agree'),
                _ScaleItem(value: 5, label: 'Strongly\nAgree'),
              ],
            ),
          ],
        ),
      );

  Widget _buildCategorySection(
    ThemeData theme,
    int categoryIndex,
    _QualityCategory category,
  ) {
    final average = _getCategoryAverage(categoryIndex);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.gradientStart,
                        ),
                      ),
                      Text(
                        category.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                if (average != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: _getScoreColor(average).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppSpacing.borderRadiusSmall),
                    ),
                    child: Text(
                      average.toStringAsFixed(2),
                      style: TextStyle(
                        color: _getScoreColor(average),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            AppSpacing.verticalMd,
            ...category.questions.asMap().entries.map(
                  (entry) => _buildQuestionItem(
                    theme,
                    categoryIndex,
                    entry.key,
                    entry.value,
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionItem(
    ThemeData theme,
    int categoryIndex,
    int questionIndex,
    String question,
  ) {
    final key = _getQuestionKey(categoryIndex, questionIndex);
    final selectedValue = _responses[key];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${questionIndex + 1}. $question',
            style: theme.textTheme.bodyMedium,
          ),
          AppSpacing.verticalSm,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(5, (index) {
              final value = index + 1;
              final isSelected = selectedValue == value;
              return GestureDetector(
                onTap: () => setState(() => _responses[key] = value),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.gradientStart
                        : theme.colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.gradientStart
                          : theme.dividerColor,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    value.toString(),
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSummary(ThemeData theme) {
    final overall = _overallAverage!;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Evaluation Summary',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalMd,
          Center(
            child: Column(
              children: [
                Text(
                  overall.toStringAsFixed(2),
                  style: theme.textTheme.displayMedium?.copyWith(
                    color: _getScoreColor(overall),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _interpretScore(overall),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _getScoreColor(overall),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.verticalMd,
          ..._categories.asMap().entries.map((entry) {
            final avg = _getCategoryAverage(entry.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.value.name),
                  Text(
                    avg?.toStringAsFixed(2) ?? '-',
                    style: TextStyle(
                      color: avg != null ? _getScoreColor(avg) : null,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() => SizedBox(
        width: double.infinity,
        child: AppButton(
          label: _isComplete
              ? 'Export Results (${_responses.length}/$_totalQuestions)'
              : 'Complete All Questions (${_responses.length}/$_totalQuestions)',
          onPressed: _isComplete ? _exportResults : null,
          isLoading: _isSubmitting,
        ),
      );

  Color _getScoreColor(double score) {
    if (score >= 4.21) return Colors.green;
    if (score >= 3.41) return Colors.blue;
    if (score >= 2.61) return Colors.orange;
    return Colors.red;
  }

  Future<void> _exportResults() async {
    setState(() => _isSubmitting = true);
    try {
      final buffer = StringBuffer()
        ..writeln('# ISO/IEC 25010 Quality Evaluation Results')
        ..writeln('Respondent Type,$_respondentType')
        ..writeln('Date,${DateTime.now().toIso8601String()}')
        ..writeln('Overall Score,${_overallAverage?.toStringAsFixed(2)}')
        ..writeln('Interpretation,${_interpretScore(_overallAverage!)}')
        ..writeln()
        ..writeln('# Category Scores')
        ..writeln('Category,Average Score,Interpretation');

      for (var i = 0; i < _categories.length; i++) {
        final avg = _getCategoryAverage(i);
        buffer.writeln(
          '${_categories[i].name},${avg?.toStringAsFixed(2)},${avg != null ? _interpretScore(avg) : ""}',
        );
      }

      buffer
        ..writeln()
        ..writeln('# Individual Responses')
        ..writeln('Category,Question,Score');

      for (var catIndex = 0; catIndex < _categories.length; catIndex++) {
        final category = _categories[catIndex];
        for (var qIndex = 0; qIndex < category.questions.length; qIndex++) {
          final key = _getQuestionKey(catIndex, qIndex);
          buffer.writeln(
            '"${category.name}","${category.questions[qIndex]}",${_responses[key]}',
          );
        }
      }

      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Survey results copied to clipboard!')),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}

class _QualityCategory {
  const _QualityCategory({
    required this.name,
    required this.description,
    required this.questions,
  });

  final String name;
  final String description;
  final List<String> questions;
}

class _ScaleItem extends StatelessWidget {
  const _ScaleItem({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.gradientStart.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              value.toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gradientStart,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      );
}
