import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_message.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AuthViewModel viewModel;
  final VoidCallback onLogin;

  const ForgotPasswordScreen({
    super.key,
    required this.viewModel,
    required this.onLogin,
  });

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();

  bool _resetRequested = false;

  AuthViewModel get _viewModel => widget.viewModel;

  // Request a password reset email
  Future<void> _sendResetLink() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    setState(() {
      _resetRequested = false;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final success = await _viewModel.resetPassword(
      _emailController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _resetRequested = true;
      });
    }
  }

  // Return to the login screen
  void _openLogin() {
    if (_viewModel.isBusy) return;

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    widget.onLogin();
  }

  @override
  void dispose() {
    _emailController.dispose();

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

            title: const Text('Reset Password'),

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
                  vertical: 32,
                ),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                  ),

                  child: Form(
                    key: _formKey,

                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,

                      children: [
                        // Password reset icon
                        Center(
                          child: Container(
                            width: 100,
                            height: 100,

                            decoration: BoxDecoration(
                              color: AppColors.primary
                                  .withValues(alpha: 0.12),

                              shape: BoxShape.circle,
                            ),

                            child: const Icon(
                              Icons.lock_reset_rounded,
                              size: 54,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Screen heading
                        const Text(
                          'Forgot Password?',

                          textAlign: TextAlign.center,

                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Instructions
                        const Text(
                          'Enter your registered email '
                              'address to receive a password '
                              'reset link.',

                          textAlign: TextAlign.center,

                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Error message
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

                        // Password reset confirmation
                        if (_resetRequested) ...[
                          Semantics(
                            liveRegion: true,

                            child: Container(
                              padding:
                              const EdgeInsets.all(14),

                              decoration: BoxDecoration(
                                color: AppColors.success
                                    .withValues(alpha: 0.08),

                                borderRadius:
                                BorderRadius.circular(12),

                                border: Border.all(
                                  color: AppColors.success
                                      .withValues(alpha: 0.30),
                                ),
                              ),

                              child: const Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,

                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    color: AppColors.success,
                                    size: 26,
                                  ),

                                  SizedBox(width: 12),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,

                                      children: [
                                        Text(
                                          'Reset Request Submitted',

                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight:
                                            FontWeight.bold,
                                            color:
                                            AppColors.success,
                                          ),
                                        ),

                                        SizedBox(height: 6),

                                        Text(
                                          'If an account exists '
                                              'with this email address, '
                                              'you will receive a '
                                              'password reset link. '
                                              'Please check your inbox '
                                              'and spam folder.',

                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.5,
                                            color: AppColors
                                                .textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],

                        // Email address field
                        CustomTextField(
                          controller: _emailController,

                          label: 'Email Address',

                          hintText: 'user@example.com',

                          prefixIcon: Icons.email_outlined,

                          keyboardType:
                          TextInputType.emailAddress,

                          textInputAction:
                          TextInputAction.done,

                          validator: Validators.validateEmail,

                          autofillHints: const [
                            AutofillHints.email,
                          ],

                          enabled: !_viewModel.isBusy,

                          onFieldSubmitted: (_) {
                            _sendResetLink();
                          },
                        ),

                        const SizedBox(height: 24),

                        // Send reset link button
                        CustomButton(
                          text: _resetRequested
                              ? 'Resend Reset Link'
                              : 'Send Reset Link',

                          icon: Icons.send_rounded,

                          onPressed: _viewModel.isBusy
                              ? null
                              : _sendResetLink,

                          isLoading: _viewModel.isBusy,
                        ),

                        const SizedBox(height: 24),

                        // Return to login
                        TextButton.icon(
                          onPressed: _viewModel.isBusy
                              ? null
                              : _openLogin,

                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryDark,
                            size: 20,
                          ),

                          label: const Text(
                            'Back to Sign In',

                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
          ),
        );
      },
    );
  }
}