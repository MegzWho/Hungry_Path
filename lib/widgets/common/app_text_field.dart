import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hungry_path/core/constants/app_spacing.dart';

/// Unified text field widget that provides consistent styling across the app.
///
/// Supports common text field patterns like email, password, and search fields.
///
/// Usage:
/// ```dart
/// AppTextField(
///   controller: _emailController,
///   label: 'Email',
///   hint: 'Enter your email',
///   prefixIcon: Icons.email_outlined,
///   keyboardType: TextInputType.emailAddress,
///   validator: (v) => v?.isEmpty == true ? 'Required' : null,
/// )
/// ```
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.suffix,
    this.prefix,
    this.obscureText = false,
    this.showPasswordToggle = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.onEditingComplete,
    this.filled,
    this.fillColor,
    this.borderRadius,
  });

  /// Controller for the text field
  final TextEditingController? controller;

  /// Focus node for controlling focus
  final FocusNode? focusNode;

  /// Label text shown above the field
  final String? label;

  /// Hint text shown inside the field when empty
  final String? hint;

  /// Helper text shown below the field
  final String? helperText;

  /// Error text shown below the field (overrides helper text)
  final String? errorText;

  /// Icon shown at the start of the field
  final IconData? prefixIcon;

  /// Icon shown at the end of the field
  final IconData? suffixIcon;

  /// Widget shown at the end of the field (overrides suffixIcon)
  final Widget? suffix;

  /// Widget shown at the start of the field (overrides prefixIcon)
  final Widget? prefix;

  /// Whether to obscure the text (for passwords)
  final bool obscureText;

  /// Whether to show a password visibility toggle
  /// Only applies when obscureText is true
  final bool showPasswordToggle;

  /// Whether the field is enabled
  final bool enabled;

  /// Whether the field is read-only
  final bool readOnly;

  /// Whether to autofocus when the widget is built
  final bool autofocus;

  /// Maximum number of lines
  final int? maxLines;

  /// Minimum number of lines
  final int? minLines;

  /// Maximum character length
  final int? maxLength;

  /// Type of keyboard to show
  final TextInputType? keyboardType;

  /// Action button on the keyboard
  final TextInputAction? textInputAction;

  /// Text capitalization behavior
  final TextCapitalization textCapitalization;

  /// Autofill hints for the field
  final Iterable<String>? autofillHints;

  /// Input formatters for restricting/formatting input
  final List<TextInputFormatter>? inputFormatters;

  /// Validator function for form validation
  final String? Function(String?)? validator;

  /// Callback when the text changes
  final ValueChanged<String>? onChanged;

  /// Callback when the field is submitted
  final ValueChanged<String>? onFieldSubmitted;

  /// Callback when the field is tapped
  final VoidCallback? onTap;

  /// Callback when editing is complete
  final VoidCallback? onEditingComplete;

  /// Whether the field has a filled background
  final bool? filled;

  /// Background fill color
  final Color? fillColor;

  /// Border radius for the field
  final double? borderRadius;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.obscureText != oldWidget.obscureText) {
      _obscureText = widget.obscureText;
    }
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBorderRadius = widget.borderRadius ?? AppSpacing.borderRadius;

    var effectiveSuffix = widget.suffix;
    if (effectiveSuffix == null && widget.showPasswordToggle && widget.obscureText) {
      effectiveSuffix = IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility : Icons.visibility_off,
        ),
        onPressed: _togglePasswordVisibility,
      );
    } else if (effectiveSuffix == null && widget.suffixIcon != null) {
      effectiveSuffix = Icon(widget.suffixIcon);
    }

    var effectivePrefix = widget.prefix;
    if (effectivePrefix == null && widget.prefixIcon != null) {
      effectivePrefix = Icon(widget.prefixIcon);
    }

    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: _obscureText,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      onTap: widget.onTap,
      onEditingComplete: widget.onEditingComplete,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.helperText,
        errorText: widget.errorText,
        prefixIcon: effectivePrefix,
        suffixIcon: effectiveSuffix,
        filled: widget.filled,
        fillColor: widget.fillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
          borderSide: BorderSide(
            color: theme.colorScheme.outline,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
          borderSide: BorderSide(
            color: theme.colorScheme.error,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
          borderSide: BorderSide(
            color: theme.colorScheme.error,
            width: 2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(effectiveBorderRadius),
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

/// A search-specific text field with search icon and clear button.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hint = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        hint: hint,
        prefixIcon: Icons.search,
        textInputAction: TextInputAction.search,
        autofocus: autofocus,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        suffix: controller != null
            ? ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller!,
                builder: (context, value, _) {
                  if (value.text.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      controller!.clear();
                      onClear?.call();
                      onChanged?.call('');
                    },
                  );
                },
              )
            : null,
      );
}

/// A password text field with built-in visibility toggle.
class AppPasswordField extends StatelessWidget {
  const AppPasswordField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.validator,
    this.onFieldSubmitted,
    this.textInputAction,
    this.autofillHints,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        focusNode: focusNode,
        label: label,
        hint: hint ?? 'Enter password',
        prefixIcon: Icons.lock_outline,
        obscureText: true,
        showPasswordToggle: true,
        validator: validator,
        onFieldSubmitted: onFieldSubmitted,
        textInputAction: textInputAction ?? TextInputAction.done,
        autofillHints: autofillHints ?? const [AutofillHints.password],
      );
}

/// An email text field with proper keyboard type and autofill hints.
class AppEmailField extends StatelessWidget {
  const AppEmailField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.validator,
    this.onFieldSubmitted,
    this.textInputAction,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        focusNode: focusNode,
        label: label,
        hint: hint ?? 'Enter email',
        prefixIcon: Icons.email_outlined,
        keyboardType: TextInputType.emailAddress,
        textInputAction: textInputAction ?? TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        validator: validator,
        onFieldSubmitted: onFieldSubmitted,
      );
}
