import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_message.dart';

class RegisterScreen extends StatefulWidget {
  final AuthViewModel viewModel;
  final VoidCallback onLogin;

  const RegisterScreen({
    super.key,
    required this.viewModel,
    required this.onLogin,
  });

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController =
  TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  AuthViewModel get _viewModel => widget.viewModel;

  // Handle registration form submission
  Future<void> _register() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final success = await _viewModel.register(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      TextInput.finishAutofillContext();
    }
  }

  // Return to the login screen
  void _openLogin() {
    if (_viewModel.isBusy) return;

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    widget.onLogin();
  }

  // Release text editing controllers
  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,

      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,

          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,

            title: const Text('Registration'),

            leading: IconButton(
              onPressed: _viewModel.isBusy
                  ? null
                  : _openLogin,

              tooltip: 'Back to login',

              icon: const Icon(
                Icons.arrow_back_rounded,
              ),
            ),
          ),

          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,

                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                  ),

                  child: AutofillGroup(
                    onDisposeAction:
                    AutofillContextAction.cancel,

                    child: Form(
                      key: _formKey,

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                        children: [
                          // Application logo
                          const AppLogo(size: 70),

                          const SizedBox(height: 30),

                          // Registration heading
                          const Text(
                            'Create Account',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Join DineGo and discover '
                                'amazing restaurants.',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Registration error message
                          if (_viewModel.errorMessage !=
                              null) ...[
                            ErrorMessage(
                              message:
                              _viewModel.errorMessage,
                              onDismiss:
                              _viewModel.clearError,
                            ),

                            const SizedBox(height: 16),
                          ],

                          // Full name field
                          CustomTextField(
                            controller: _fullNameController,
                            label: 'Full Name',
                            hintText: 'Enter your full name',

                            prefixIcon:
                            Icons.person_outline_rounded,

                            keyboardType: TextInputType.name,

                            validator:
                            Validators.validateFullName,

                            maxLength:
                            AppConstants.maxFullNameLength,

                            autofillHints: const [
                              AutofillHints.name,
                            ],

                            enabled: !_viewModel.isBusy,
                          ),

                          const SizedBox(height: 12),

                          // Email address field
                          CustomTextField(
                            controller: _emailController,
                            label: 'Email Address',
                            hintText: 'user@example.com',

                            prefixIcon:
                            Icons.email_outlined,

                            keyboardType:
                            TextInputType.emailAddress,

                            validator:
                            Validators.validateEmail,

                            autofillHints: const [
                              AutofillHints.email,
                            ],

                            enabled: !_viewModel.isBusy,
                          ),

                          const SizedBox(height: 18),

                          // Password field
                          CustomTextField(
                            controller: _passwordController,
                            label: 'Password',
                            hintText: 'Create a password',

                            prefixIcon:
                            Icons.lock_outline_rounded,

                            keyboardType:
                            TextInputType.visiblePassword,

                            obscureText: _obscurePassword,

                            validator:
                            Validators.validatePassword,

                            autofillHints: const [
                              AutofillHints.newPassword,
                            ],

                            enabled: !_viewModel.isBusy,

                            suffixIcon: IconButton(
                              onPressed: _viewModel.isBusy
                                  ? null
                                  : () {
                                setState(() {
                                  _obscurePassword =
                                  !_obscurePassword;
                                });
                              },

                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',

                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Confirm password field
                          CustomTextField(
                            controller:
                            _confirmPasswordController,

                            label: 'Confirm Password',
                            hintText: 'Re-enter your password',

                            prefixIcon:
                            Icons.lock_outline_rounded,

                            keyboardType:
                            TextInputType.visiblePassword,

                            obscureText:
                            _obscureConfirmPassword,

                            textInputAction:
                            TextInputAction.done,

                            validator: (value) {
                              return Validators
                                  .validateConfirmPassword(
                                value,
                                _passwordController.text,
                              );
                            },

                            enabled: !_viewModel.isBusy,

                            onFieldSubmitted: (_) {
                              _register();
                            },

                            suffixIcon: IconButton(
                              onPressed: _viewModel.isBusy
                                  ? null
                                  : () {
                                setState(() {
                                  _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                                });
                              },

                              tooltip: _obscureConfirmPassword
                                  ? 'Show password'
                                  : 'Hide password',

                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Password requirement
                          const Text(
                            'Password must contain at least '
                                '${AppConstants.minPasswordLength}'
                                ' characters.',

                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Registration button
                          CustomButton(
                            text: 'Create Account',

                            icon: Icons.person_add_alt_1_rounded,

                            onPressed: _viewModel.isBusy
                                ? null
                                : _register,

                            isLoading: _viewModel.isBusy,
                          ),

                          const SizedBox(height: 20),

                          // Login link
                          Wrap(
                            alignment: WrapAlignment.center,

                            crossAxisAlignment:
                            WrapCrossAlignment.center,

                            children: [
                              const Text(
                                'Already have an account?',

                                style: TextStyle(
                                  color:
                                  AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),

                              TextButton(
                                onPressed: _viewModel.isBusy
                                    ? null
                                    : _openLogin,

                                child: const Text(
                                  'Sign In',

                                  style: TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Application version
                          const Text(
                            '${AppConstants.appName} '
                                '· Version '
                                '${AppConstants.appVersion}',

                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}