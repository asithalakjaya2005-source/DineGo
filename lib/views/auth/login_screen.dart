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

class LoginScreen extends StatefulWidget {
  final AuthViewModel viewModel;
  final VoidCallback onRegister;
  final VoidCallback onForgotPassword;

  const LoginScreen({
    super.key,
    required this.viewModel,
    required this.onRegister,
    required this.onForgotPassword,
  });

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  AuthViewModel get _viewModel => widget.viewModel;

  // Handle login form submission
  Future<void> _login() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final success = await _viewModel.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      TextInput.finishAutofillContext();
    }
  }

  // Open registration screen
  void _openRegister() {
    if (_viewModel.isBusy) return;

    FocusScope.of(context).unfocus();
    _viewModel.clearError();

    widget.onRegister();
  }

  // Open forgot password screen
  void _openForgotPassword() {
    if (_viewModel.isBusy) return;

    FocusScope.of(context).unfocus();
    _viewModel.clearError();

    widget.onForgotPassword();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,

          builder: (context, child) {
            return Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,

                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                  ),

                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                        children: [
                          // Application logo
                          const AppLogo(size: 85),

                          const SizedBox(height: 40),

                          // Welcome heading
                          const Text(
                            'Welcome Back!',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Sign in to discover your next '
                                'favourite restaurant.',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Authentication error message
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

                          // Email address field
                          CustomTextField(
                            controller: _emailController,
                            label: 'Email Address',
                            hintText: 'user@example.com',
                            prefixIcon:
                            Icons.email_outlined,
                            keyboardType:
                            TextInputType.emailAddress,
                            textInputAction:
                            TextInputAction.next,
                            validator:
                            Validators.validateEmail,
                            autofillHints: const [
                              AutofillHints.email,
                              AutofillHints.username,
                            ],
                            enabled: !_viewModel.isBusy,
                          ),

                          const SizedBox(height: 18),

                          // Password field
                          CustomTextField(
                            controller:
                            _passwordController,
                            label: 'Password',
                            hintText: 'Enter your password',
                            prefixIcon:
                            Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction:
                            TextInputAction.done,
                            validator: Validators
                                .validateLoginPassword,
                            autofillHints: const [
                              AutofillHints.password,
                            ],
                            enabled: !_viewModel.isBusy,

                            onFieldSubmitted: (_) {
                              _login();
                            },

                            suffixIcon: IconButton(
                              onPressed: () {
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

                          const SizedBox(height: 8),

                          // Forgot password link
                          Align(
                            alignment:
                            Alignment.centerRight,

                            child: TextButton(
                              onPressed:
                              _viewModel.isBusy
                                  ? null
                                  : _openForgotPassword,

                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  color:
                                  AppColors.primaryDark,
                                  fontWeight:
                                  FontWeight.w600,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Login button
                          CustomButton(
                            text: 'Sign In',
                            icon: Icons.login_rounded,
                            onPressed:
                            _viewModel.isBusy
                                ? null
                                : _login,
                            isLoading:
                            _viewModel.isBusy,
                          ),

                          const SizedBox(height: 24),

                          // Registration link
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment:
                            WrapCrossAlignment.center,

                            children: [
                              const Text(
                                "Don't have an account?",
                                style: TextStyle(
                                  color:
                                  AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),

                              TextButton(
                                onPressed:
                                _viewModel.isBusy
                                    ? null
                                    : _openRegister,

                                child: const Text(
                                  'Create Account',
                                  style: TextStyle(
                                    color:
                                    AppColors.primaryDark,
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 32),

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
            );
          },
        ),
      ),
    );
  }
}