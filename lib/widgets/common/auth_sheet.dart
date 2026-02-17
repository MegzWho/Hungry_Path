import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthSheet extends ConsumerStatefulWidget {
  const AuthSheet({
    super.key,
    this.title = 'Sign in to continue',
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  static Future<bool> show(
    BuildContext context, {
    String title = 'Sign in to continue',
    String? subtitle,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AuthSheet(
        title: title,
        subtitle: subtitle,
      ),
    );
    return result ?? false;
  }

  @override
  ConsumerState<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends ConsumerState<AuthSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isSignUp = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        child: Padding(
          padding: AppSpacing.dialogPadding,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                  Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: context.appColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  widget.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                if (widget.subtitle != null) ...[
                  AppSpacing.verticalSm,
                  Text(
                    widget.subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.appColors.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
                AppSpacing.verticalLg,
                AppEmailField(
                  controller: _emailController,
                  hint: 'Email',
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                AppSpacing.verticalMd,
                AppPasswordField(
                  controller: _passwordController,
                  hint: 'Password',
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                if (_errorMessage != null) ...[
                  AppSpacing.verticalMd,
                  Container(
                    padding: AppSpacing.cardPaddingCompact,
                    decoration: BoxDecoration(
                      color: AppColors.closed.withValues(alpha: 0.1),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.borderRadius),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.closed,
                          size: 20,
                        ),
                        AppSpacing.horizontalSm,
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: AppColors.closed,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                AppSpacing.verticalLg,
                AppButton(
                  label: _isSignUp ? 'Create Account' : 'Sign In',
                  onPressed: _submit,
                  isLoading: _isLoading,
                  fullWidth: true,
                ),
                AppSpacing.verticalMd,
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isSignUp
                          ? 'Already have an account?'
                          : "Don't have an account?",
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isSignUp = !_isSignUp;
                          _errorMessage = null;
                        });
                      },
                      child: Text(
                        _isSignUp ? 'Sign In' : 'Sign Up',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                AppSpacing.verticalSm,
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Continue as Guest'),
                ),
                AppSpacing.verticalMd,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final client = ref.read(supabaseClientProvider);
      if (client == null) {
        throw Exception('Supabase not configured');
      }

      if (_isSignUp) {
        await client.auth.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await client.auth.signInWithPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on AuthException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } on Exception {
      setState(() {
        _errorMessage = 'An error occurred. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

Future<bool> requireAuth(
  BuildContext context,
  WidgetRef ref, {
  String? actionName,
}) async {
  final session = ref.read(sessionProvider);
  if (session.isLoggedIn) return true;

  final subtitle = actionName != null ? 'Sign in to $actionName' : null;

  return AuthSheet.show(
    context,
    title: 'Sign in required',
    subtitle: subtitle,
  );
}
