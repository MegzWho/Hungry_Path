import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/extensions/context_extensions.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';

/// Hidden Admin Login Screen
/// Uses a distinct color scheme (Deep Purple)
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  // Admin Theme Colors
  static const Color adminPrimary = Color(0xFF673AB7); // Deep Purple
  static const Color adminSecondary = Color(0xFF512DA8);
  static const Color adminAccent = Color(0xFF00BFA5); // Teal accent

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _adminLogin() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _isSubmitting = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      
      // 1. Authenticate with Supabase
      await ref.read(sessionProvider.notifier).login(email, password);
      
      // 2. Fetch the profile immediately to check role
      // We use ref.refresh to ensure we get the latest data from the DB
      final profile = await ref.refresh(currentUserProfileProvider.future);
      
      if (profile != null && profile.isAdmin) {
        // SUCCESS: User is an admin
        if (mounted) {
          context.showSuccessSnackBar('Welcome, Admin');
          context.go('/admin'); // Go to dashboard
        }
      } else {
        // FAILURE: User is authenticated but NOT an admin
        // Log them out immediately
        await ref.read(sessionProvider.notifier).logout();
        if (mounted) {
          context.showErrorSnackBar('Access Denied: This portal is for Administrators only.');
        }
      }
    } on Exception catch (e) {
      if (mounted) {
        context.showErrorSnackBar('Login Failed: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F5F7),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Admin Header
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 280,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [adminPrimary, adminSecondary],
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(40),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 80,
                        color: Colors.white,
                      ),
                      AppSpacing.verticalMd,
                      const Text(
                        'HP Admin Portal',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        'Authorized Personnel Only',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Form
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Secure Sign In',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: adminPrimary,
                        ),
                      ),
                      AppSpacing.verticalLg,
                      
                      AppEmailField(
                        controller: _emailController,
                        hint: 'Admin Email',
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      
                      AppPasswordField(
                        controller: _passwordController,
                        hint: 'Security Password',
                        onFieldSubmitted: (_) => _adminLogin(),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Admin Styled Button
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _adminLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: adminPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Enter Dashboard',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Return to User Login
                      Center(
                        child: TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text(
                            'Return to user login',
                            style: TextStyle(
                              color: adminAccent,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
