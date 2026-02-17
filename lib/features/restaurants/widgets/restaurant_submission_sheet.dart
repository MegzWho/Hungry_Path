import 'package:flutter/material.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/data/models/restaurant.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';

enum SubmissionMode { update, report }

class RestaurantSubmissionPayload {

  const RestaurantSubmissionPayload({
    required this.submissionType,
    required this.name,
    required this.address,
    required this.cuisine,
    required this.phone,
    required this.openTime,
    required this.closeTime,
    required this.openingHours,
    required this.services,
    required this.priceLevel,
    required this.notes,
  });
  final String submissionType;
  final String name;
  final String address;
  final String cuisine;
  final String phone;
  final String openTime;
  final String closeTime;
  final String? openingHours;
  final List<String> services;
  final int? priceLevel;
  final String notes;
}

class RestaurantSubmissionSheet extends StatefulWidget {

  const RestaurantSubmissionSheet({
    required this.restaurant, required this.mode, super.key,
  });
  final Restaurant restaurant;
  final SubmissionMode mode;

  @override
  State<RestaurantSubmissionSheet> createState() =>
      _RestaurantSubmissionSheetState();
}

class _RestaurantSubmissionSheetState extends State<RestaurantSubmissionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _cuisineController;
  late final TextEditingController _phoneController;
  late final TextEditingController _openTimeController;
  late final TextEditingController _closeTimeController;
  late final TextEditingController _openingHoursController;
  late final TextEditingController _servicesController;
  late final TextEditingController _priceLevelController;
  late final TextEditingController _notesController;
  String _issueType = 'Incorrect info';

  @override
  void initState() {
    super.initState();
    final restaurant = widget.restaurant;
    _nameController = TextEditingController(text: restaurant.name);
    _addressController = TextEditingController(text: restaurant.address);
    _cuisineController = TextEditingController(text: restaurant.cuisine);
    _phoneController = TextEditingController(text: restaurant.phone);
    _openTimeController = TextEditingController(text: restaurant.openTime);
    _closeTimeController = TextEditingController(text: restaurant.closeTime);
    _openingHoursController =
        TextEditingController(text: restaurant.openingHours ?? '');
    _servicesController =
        TextEditingController(text: restaurant.services.join(', '));
    _priceLevelController = TextEditingController(
      text: restaurant.priceLevel?.toString() ?? '',
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cuisineController.dispose();
    _phoneController.dispose();
    _openTimeController.dispose();
    _closeTimeController.dispose();
    _openingHoursController.dispose();
    _servicesController.dispose();
    _priceLevelController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _parsePriceLevel(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final parsed = int.tryParse(value);
    if (parsed == null || parsed < 1 || parsed > 4) {
      return 'Use 1-4';
    }
    return null;
  }

  String? _requiredIfUpdate(String? value) {
    if (widget.mode == SubmissionMode.report) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _requiredTimeField(String? value) {
    if (widget.mode == SubmissionMode.report) {
      return null;
    }
    if (_openingHoursController.text.trim().isNotEmpty) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  void _submit() {
    if (widget.mode == SubmissionMode.update) {
      final isValid = _formKey.currentState?.validate() ?? false;
      if (!isValid) return;
    }

    final services = _servicesController.text
        .split(',')
        .map((service) => service.trim())
        .where((service) => service.isNotEmpty)
        .toList();

    final notes = widget.mode == SubmissionMode.report
        ? 'Issue: $_issueType. ${_notesController.text.trim()}'
        : _notesController.text.trim();

    Navigator.of(context).pop(
      RestaurantSubmissionPayload(
        submissionType: widget.mode == SubmissionMode.report ? 'report' : 'update',
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        cuisine: _cuisineController.text.trim(),
        phone: _phoneController.text.trim(),
        openTime: _openTimeController.text.trim(),
        closeTime: _closeTimeController.text.trim(),
        openingHours: _openingHoursController.text.trim().isEmpty
            ? null
            : _openingHoursController.text.trim(),
        services: services,
        priceLevel: _priceLevelController.text.trim().isEmpty
            ? null
            : int.tryParse(_priceLevelController.text.trim()),
        notes: notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isReport = widget.mode == SubmissionMode.report;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                isReport ? 'Report Issue' : 'Suggest Update',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (isReport) ...[
                DropdownButtonFormField<String>(
                  initialValue: _issueType,
                  items: const [
                    DropdownMenuItem(value: 'Incorrect info', child: Text('Incorrect info')),
                    DropdownMenuItem(value: 'Closed', child: Text('Closed')),
                    DropdownMenuItem(value: 'Duplicate', child: Text('Duplicate')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _issueType = value);
                  },
                  decoration: const InputDecoration(labelText: 'Issue type'),
                ),
                AppSpacing.verticalSm,
              ],
              AppTextField(
                controller: _nameController,
                enabled: !isReport,
                label: 'Name',
                validator: _requiredIfUpdate,
              ),
              AppTextField(
                controller: _addressController,
                enabled: !isReport,
                label: 'Address',
                validator: _requiredIfUpdate,
              ),
              AppTextField(
                controller: _cuisineController,
                enabled: !isReport,
                label: 'Cuisine',
                validator: _requiredIfUpdate,
              ),
              AppTextField(
                controller: _phoneController,
                enabled: !isReport,
                label: 'Phone',
                validator: _requiredIfUpdate,
              ),
              AppTextField(
                controller: _openTimeController,
                enabled: !isReport,
                label: 'Open time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _closeTimeController,
                enabled: !isReport,
                label: 'Close time (HH:mm)',
                validator: _requiredTimeField,
              ),
              AppTextField(
                controller: _openingHoursController,
                enabled: !isReport,
                label: 'Opening hours (e.g. Mo-Su 08:00-20:00)',
              ),
              AppTextField(
                controller: _servicesController,
                enabled: !isReport,
                label: 'Services (comma separated)',
              ),
              AppTextField(
                controller: _priceLevelController,
                enabled: !isReport,
                label: 'Price level (1-4)',
                keyboardType: TextInputType.number,
                validator: _parsePriceLevel,
              ),
              AppSpacing.verticalSm,
              AppTextField(
                controller: _notesController,
                label: 'Notes (optional)',
                maxLines: 3,
              ),
              AppSpacing.verticalMd,
              AppButton(
                onPressed: _submit,
                label: isReport ? 'Submit Report' : 'Submit Update',
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
