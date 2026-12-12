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
  final bool isCorrection;

  const RegisterScreen({
    super.key,
    required this.viewModel,
    required this.onLogin,
    this.isCorrection = false,
  });

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState
    extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController =
  TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _showReauthentication = false;

  AuthViewModel get _viewModel => widget.viewModel;

  bool get _isCorrection => widget.isCorrection;

  @override
  void initState() {
    super.initState();

    // Restore registration details when correcting email
    if (_isCorrection) {
      _fullNameController.text =
          _viewModel.registrationFullName;

      _emailController.text =
          _viewModel.registrationEmail;

      _showReauthentication =
          _viewModel.requiresRecentLogin;
    }
  }

  // Handle registration form submission
  Future<void> _register() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (_isCorrection &&
        _viewModel.requiresRecentLogin &&
        !_showReauthentication) {
      setState(() {
        _showReauthentication = true;
      });

      return;
    }

    _viewModel.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Update the existing account instead of creating
    // another Firebase Authentication account
    if (_isCorrection) {
      await _changeEmail();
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

      _passwordController.clear();
      _confirmPasswordController.clear();
    }
  }

  // Request verification for the corrected email
  Future<void> _changeEmail() async {
    final success =
    await _viewModel.changeRegistrationEmail(
      newEmail: _emailController.text.trim(),

      password: _showReauthentication
          ? _passwordController.text
          : null,
    );

    if (!mounted) return;

    _passwordController.clear();

    if (success) {
      _viewModel.closeRegistrationCorrection();
      return;
    }

    if (_viewModel.requiresRecentLogin) {
      setState(() {
        _showReauthentication = true;
        _obscurePassword = true;
      });
    }
  }

  // Return to the previous authentication screen
  void _openLogin() {
    if (_viewModel.isBusy) return;

    FocusScope.of(context).unfocus();

    _passwordController.clear();
    _confirmPasswordController.clear();

    _viewModel.clearError();

    if (_isCorrection) {
      _viewModel.closeRegistrationCorrection();
      return;
    }

    widget.onLogin();
  }

  // Display information about email correction
  Widget _buildCorrectionNotice() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.08,
        ),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: AppColors.primary.withValues(
            alpha: 0.25,
          ),
        ),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.primaryDark,
            size: 24,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  'Update Your Email Address',

                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Your account has already been created. '
                      'You can correct your email address '
                      'without registering again. Your '
                      'existing full name and password '
                      'will remain unchanged.',

                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display the existing password information
  Widget _buildExistingPasswordNotice() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: const Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            color: AppColors.success,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  'Existing Password',

                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Your current password will remain '
                      'unchanged. You only need to enter '
                      'it again if Firebase requires '
                      'identity confirmation.',

                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display the full name field
  Widget _buildFullNameField() {
    return CustomTextField(
      controller: _fullNameController,

      label: 'Full Name',

      hintText: 'Enter your full name',

      prefixIcon: Icons.person_outline_rounded,

      keyboardType: TextInputType.name,

      validator: _isCorrection
          ? null
          : Validators.validateFullName,

      maxLength: AppConstants.maxFullNameLength,

      autofillHints: const [
        AutofillHints.name,
      ],

      enabled: !_viewModel.isBusy &&
          !_isCorrection,
    );
  }

  // Display the email address field
  Widget _buildEmailField() {
    return CustomTextField(
      controller: _emailController,

      label: 'Email Address',

      hintText: 'user@example.com',

      prefixIcon: Icons.email_outlined,

      keyboardType: TextInputType.emailAddress,

      validator: Validators.validateEmail,

      autofillHints: const [
        AutofillHints.email,
      ],

      enabled: !_viewModel.isBusy,
    );
  }

  // Display the password field
  Widget _buildPasswordField() {
    return CustomTextField(
      controller: _passwordController,

      label: _isCorrection
          ? 'Current Password'
          : 'Password',

      hintText: _isCorrection
          ? 'Enter your current password'
          : 'Create a password',

      prefixIcon: Icons.lock_outline_rounded,

      keyboardType: TextInputType.visiblePassword,

      obscureText: _obscurePassword,

      validator: _isCorrection
          ? Validators.validateLoginPassword
          : Validators.validatePassword,

      autofillHints: _isCorrection
          ? const [AutofillHints.password]
          : const [AutofillHints.newPassword],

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
    );
  }

  // Display the confirm password field
  Widget _buildConfirmPasswordField() {
    return CustomTextField(
      controller: _confirmPasswordController,

      label: 'Confirm Password',

      hintText: 'Re-enter your password',

      prefixIcon: Icons.lock_outline_rounded,

      keyboardType: TextInputType.visiblePassword,

      obscureText: _obscureConfirmPassword,

      textInputAction: TextInputAction.done,

      validator: (value) {
        return Validators.validateConfirmPassword(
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
    );
  }

  // Display the registration or correction button
  Widget _buildSubmitButton() {
    return CustomButton(
      text: _isCorrection
          ? 'Send Verification Link'
          : 'Create Account',

      icon: _isCorrection
          ? Icons.mark_email_read_outlined
          : Icons.person_add_alt_1_rounded,

      onPressed: _viewModel.isBusy
          ? null
          : _register,

      isLoading: _viewModel.isBusy,
    );
  }

  // Display the bottom navigation option
  Widget _buildBottomNavigation() {
    if (_isCorrection) {
      return TextButton.icon(
        onPressed: _viewModel.isBusy
            ? null
            : _openLogin,

        icon: const Icon(
          Icons.arrow_back_rounded,
        ),

        label: const Text(
          'Return to Email Verification',

          style: TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,

      crossAxisAlignment:
      WrapCrossAlignment.center,

      children: [
        const Text(
          'Already have an account?',

          style: TextStyle(
            color: AppColors.textSecondary,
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
    );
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
        return PopScope<Object?>(
          canPop: !_isCorrection,

          onPopInvokedWithResult: (didPop, result) {
            if (didPop ||
                _viewModel.isBusy ||
                !_isCorrection) {
              return;
            }

            _openLogin();
          },

          child: Scaffold(
            backgroundColor: AppColors.background,

            appBar: AppBar(
              backgroundColor: AppColors.background,

              elevation: 0,

              title: Text(
                _isCorrection
                    ? 'Edit Registration'
                    : 'Registration',
              ),

              leading: IconButton(
                onPressed: _viewModel.isBusy
                    ? null
                    : _openLogin,

                tooltip: _isCorrection
                    ? 'Back to email verification'
                    : 'Back to login',

                icon: const Icon(
                  Icons.arrow_back_rounded,
                ),
              ),
            ),

            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior
                      .onDrag,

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

                            Text(
                              _isCorrection
                                  ? 'Correct your email address '
                                  'and continue your '
                                  'account verification.'
                                  : 'Join DineGo and discover '
                                  'amazing restaurants.',

                              style: const TextStyle(
                                fontSize: 15,
                                color:
                                AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Registration correction notice
                            if (_isCorrection) ...[
                              _buildCorrectionNotice(),

                              const SizedBox(height: 20),
                            ],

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
                            _buildFullNameField(),

                            const SizedBox(height: 12),

                            // Email address field
                            _buildEmailField(),

                            const SizedBox(height: 18),

                            // Display normal registration
                            // password fields
                            if (!_isCorrection) ...[
                              _buildPasswordField(),

                              const SizedBox(height: 18),

                              _buildConfirmPasswordField(),

                              const SizedBox(height: 10),

                              const Text(
                                'Password must contain at least '
                                    '${AppConstants.minPasswordLength}'
                                    ' characters.',

                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],

                            // Preserve the existing password
                            // during email correction
                            if (_isCorrection &&
                                !_showReauthentication &&
                                !_viewModel.requiresRecentLogin)
                              _buildExistingPasswordNotice(),

                            // Request password only when
                            // recent authentication is required
                            if (_isCorrection &&
                                (_showReauthentication ||
                                    _viewModel
                                        .requiresRecentLogin)) ...[
                              const Text(
                                'Confirm Your Identity',

                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),

                              const SizedBox(height: 8),

                              const Text(
                                'Please enter your current '
                                    'password to securely change '
                                    'your email address.',

                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color:
                                  AppColors.textSecondary,
                                ),
                              ),

                              const SizedBox(height: 14),

                              _buildPasswordField(),
                            ],

                            const SizedBox(height: 24),

                            // Registration or correction button
                            _buildSubmitButton(),

                            const SizedBox(height: 20),

                            // Authentication navigation
                            _buildBottomNavigation(),

                            const SizedBox(height: 24),

                            // Application version
                            const Text(
                              '${AppConstants.appName} '
                                  '· Version '
                                  '${AppConstants.appVersion}',

                              textAlign: TextAlign.center,

                              style: TextStyle(
                                fontSize: 12,
                                color:
                                AppColors.textSecondary,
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
          ),
        );
      },
    );
  }
}