import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';

class EmailVerificationScreen extends StatefulWidget {
  final AuthViewModel viewModel;

  const EmailVerificationScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends State<EmailVerificationScreen> {
  AuthViewModel get viewModel => widget.viewModel;

  bool _isLogoutDialogOpen = false;
  bool _isPasswordDialogOpen = false;

  // Return to the registration correction screen
  Future<void> _openRegistrationCorrection() async {
    if (!mounted ||
        viewModel.isBusy ||
        _isLogoutDialogOpen ||
        _isPasswordDialogOpen) {
      return;
    }

    await viewModel.openRegistrationCorrection();
  }

  // Check the current email verification status
  Future<void> _checkVerification() async {
    if (viewModel.isBusy) return;

    await viewModel.checkEmailVerification();
  }

  // Request the current password when required
  Future<String?> _requestPassword(
      BuildContext context,
      ) async {
    if (!mounted ||
        !context.mounted ||
        _isPasswordDialogOpen) {
      return null;
    }

    _isPasswordDialogOpen = true;

    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return const _PasswordConfirmationDialog();
        },
      );
    } finally {
      _isPasswordDialogOpen = false;
    }
  }

  // Resend the verification email
  Future<void> _resendEmail(
      BuildContext context,
      ) async {
    if (!viewModel.canResendVerificationEmail ||
        _isPasswordDialogOpen ||
        _isLogoutDialogOpen) {
      return;
    }

    bool success =
    await viewModel.resendVerificationEmail();

    if (!mounted || !context.mounted) return;

    // Request password if recent login is required
    if (!success &&
        viewModel.requiresRecentLogin &&
        viewModel.requiresEmailVerification) {
      final password =
      await _requestPassword(context);

      if (!mounted || !context.mounted) return;

      if (password == null || password.isEmpty) {
        return;
      }

      success =
      await viewModel.resendVerificationEmail(
        password: password,
      );
    }

    if (!mounted || !context.mounted) return;

    if (success &&
        viewModel.requiresEmailVerification) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Verification email sent to '
                '${viewModel.verificationEmail ?? 'your email address'}.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  // Confirm before signing out
  Future<void> _confirmLogout(
      BuildContext context,
      ) async {
    if (!mounted ||
        !context.mounted ||
        viewModel.isBusy ||
        _isLogoutDialogOpen ||
        _isPasswordDialogOpen) {
      return;
    }

    _isLogoutDialogOpen = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Sign Out'),

            content: const Text(
              'Are you sure you want to sign out? '
                  'Your account will not be deleted. '
                  'You can continue your email '
                  'verification after signing in again.',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    false,
                  );
                },

                child: const Text('Cancel'),
              ),

              ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    true,
                  );
                },

                child: const Text('Sign Out'),
              ),
            ],
          );
        },
      );

      if (!mounted || !context.mounted) return;

      if (confirmed == true &&
          !viewModel.isBusy) {
        await viewModel.logout();
      }
    } finally {
      _isLogoutDialogOpen = false;
    }
  }

  // Display the back to registration button
  Widget _buildBackToRegistrationButton() {
    return Align(
      alignment: Alignment.centerLeft,

      child: TextButton.icon(
        onPressed: viewModel.isBusy
            ? null
            : _openRegistrationCorrection,

        icon: const Icon(
          Icons.arrow_back_rounded,
        ),

        label: const Text(
          'Back to Create Account',

          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),

        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
        ),
      ),
    );
  }

  // Display the application name
  Widget _buildLogo() {
    return const Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Dine',

            style: TextStyle(
              color: AppColors.textPrimary,
            ),
          ),

          TextSpan(
            text: 'Go',

            style: TextStyle(
              color: AppColors.primary,
            ),
          ),
        ],
      ),

      textAlign: TextAlign.center,

      style: TextStyle(
        fontSize: 38,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  // Display the email verification icon
  Widget _buildEmailIcon() {
    return Container(
      width: 100,
      height: 100,

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.12,
        ),

        shape: BoxShape.circle,
      ),

      child: const Icon(
        Icons.mark_email_unread_outlined,
        size: 52,
        color: AppColors.primaryDark,
      ),
    );
  }

  // Display the email address awaiting verification
  Widget _buildEmailAddress() {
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

      child: Row(
        children: [
          const Icon(
            Icons.email_outlined,
            color: AppColors.primaryDark,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: SelectableText(
              viewModel.verificationEmail ??
                  'Email address unavailable',

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Display the pending email change information
  Widget _buildPendingEmailNotice() {
    if (!viewModel.hasPendingEmailChange) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(top: 16),

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: AppColors.warning.withValues(
          alpha: 0.10,
        ),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: AppColors.warning.withValues(
            alpha: 0.30,
          ),
        ),
      ),

      child: const Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 23,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  'Email Change Pending',

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Your account email will be updated '
                      'after you verify the new email '
                      'address. Your full name and existing '
                      'password will remain unchanged. '
                      'If you are asked to sign in again '
                      'after verification, use your new '
                      'email address.',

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

  // Display authentication error messages
  Widget _buildErrorMessage() {
    final message = viewModel.errorMessage;

    if (message == null || message.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: AppColors.error.withValues(
          alpha: 0.08,
        ),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: AppColors.error.withValues(
            alpha: 0.25,
          ),
        ),
      ),

      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.error_outline,
            color: AppColors.error,
            size: 22,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              message,

              style: const TextStyle(
                color: AppColors.error,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),

          IconButton(
            onPressed: viewModel.clearError,

            icon: const Icon(
              Icons.close,
              size: 18,
              color: AppColors.error,
            ),

            tooltip: 'Dismiss error',
          ),
        ],
      ),
    );
  }

  // Display the verification confirmation button
  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,

      child: ElevatedButton.icon(
        onPressed: viewModel.isBusy
            ? null
            : _checkVerification,

        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textPrimary,

          shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(12),
          ),
        ),

        icon: viewModel.isBusy
            ? const SizedBox(
          width: 20,
          height: 20,

          child: CircularProgressIndicator(
            strokeWidth: 2,
          ),
        )
            : const Icon(
          Icons.check_circle_outline,
        ),

        label: Text(
          viewModel.isBusy
              ? 'Please Wait...'
              : "I've Verified My Email",

          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Display the resend button with cooldown
  Widget _buildResendButton(
      BuildContext context,
      ) {
    final remainingSeconds =
        viewModel.resendCooldownSeconds;

    final canResend =
        viewModel.canResendVerificationEmail;

    return SizedBox(
      width: double.infinity,
      height: 54,

      child: OutlinedButton.icon(
        onPressed: canResend
            ? () => _resendEmail(context)
            : null,

        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,

          side: BorderSide(
            color: canResend
                ? AppColors.primary
                : AppColors.border,
          ),

          shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(12),
          ),
        ),

        icon: const Icon(
          Icons.refresh_rounded,
        ),

        label: Text(
          remainingSeconds > 0
              ? 'Resend Email in ${remainingSeconds}s'
              : 'Resend Verification Email',

          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // Display the change email address button
  Widget _buildChangeEmailButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,

      child: OutlinedButton.icon(
        onPressed: viewModel.isBusy
            ? null
            : _openRegistrationCorrection,

        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,

          side: const BorderSide(
            color: AppColors.primary,
          ),

          shape: RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(12),
          ),
        ),

        icon: const Icon(
          Icons.edit_outlined,
        ),

        label: const Text(
          'Change Email Address',

          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // Display email verification instructions
  Widget _buildInstructions() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(12),
      ),

      child: const Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: AppColors.primaryDark,
                size: 21,
              ),

              SizedBox(width: 8),

              Expanded(
                child: Text(
                  'How to verify your email',

                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 12),

          Text(
            '1. Open your email inbox.\n'
                '2. Find the verification email from DineGo.\n'
                '3. Click the verification link.\n'
                '4. Return to DineGo and select '
                '"I\'ve Verified My Email".',

            style: TextStyle(
              fontSize: 14,
              height: 1.8,
              color: AppColors.textSecondary,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'If you cannot find the email, check '
                'your spam or junk folder, or request '
                'another verification email.',

            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Entered an incorrect email address? '
                'Select Back to Create Account or '
                'Change Email Address to correct it '
                'without registering again.',

            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  // Display the email verification form
  Widget _buildVerificationCard(
      BuildContext context,
      ) {
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      elevation: 3,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),

      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,

          children: [
            Center(
              child: _buildEmailIcon(),
            ),

            const SizedBox(height: 24),

            const Text(
              'Verify Your Email',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              viewModel.hasPendingEmailChange
                  ? 'Please verify your new email '
                  'address to continue using DineGo.'
                  : 'Please verify your email address '
                  'before continuing to DineGo.',

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 24),

            _buildEmailAddress(),

            _buildPendingEmailNotice(),

            const SizedBox(height: 20),

            _buildInstructions(),

            const SizedBox(height: 24),

            _buildErrorMessage(),

            _buildVerifyButton(),

            const SizedBox(height: 14),

            _buildResendButton(context),

            const SizedBox(height: 14),

            _buildChangeEmailButton(),

            const SizedBox(height: 20),

            const Divider(
              color: AppColors.border,
            ),

            const SizedBox(height: 8),

            TextButton.icon(
              onPressed: viewModel.isBusy
                  ? null
                  : () => _confirmLogout(context),

              icon: const Icon(
                Icons.logout_rounded,
              ),

              label: const Text(
                'Sign Out',

                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              style: TextButton.styleFrom(
                foregroundColor:
                AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,

      builder: (context, child) {
        // Return to registration when Android Back
        // navigation is requested
        return PopScope<Object?>(
          canPop: false,

          onPopInvokedWithResult:
              (didPop, result) async {
            if (didPop ||
                viewModel.isBusy ||
                _isLogoutDialogOpen ||
                _isPasswordDialogOpen) {
              return;
            }

            await _openRegistrationCorrection();
          },

          child: Scaffold(
            backgroundColor: AppColors.background,

            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),

                  child: ConstrainedBox(
                    constraints:
                    const BoxConstraints(
                      maxWidth: 520,
                    ),

                    child: Column(
                      children: [
                        _buildBackToRegistrationButton(),

                        const SizedBox(height: 12),

                        _buildLogo(),

                        const SizedBox(height: 6),

                        const Text(
                          'Discover. Dine. Review.',

                          textAlign:
                          TextAlign.center,

                          style: TextStyle(
                            fontSize: 14,
                            color:
                            AppColors.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 28),

                        _buildVerificationCard(
                          context,
                        ),

                        const SizedBox(height: 24),

                        const Row(
                          mainAxisAlignment:
                          MainAxisAlignment.center,

                          children: [
                            Icon(
                              Icons
                                  .verified_user_outlined,
                              size: 17,
                              color: AppColors.success,
                            ),

                            SizedBox(width: 8),

                            Flexible(
                              child: Text(
                                'Secure account verification',

                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors
                                      .textSecondary,
                                ),
                              ),
                            ),
                          ],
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

// Password confirmation dialog for recent login
class _PasswordConfirmationDialog
    extends StatefulWidget {
  const _PasswordConfirmationDialog();

  @override
  State<_PasswordConfirmationDialog> createState() =>
      _PasswordConfirmationDialogState();
}

class _PasswordConfirmationDialogState
    extends State<_PasswordConfirmationDialog> {
  final _formKey = GlobalKey<FormState>();

  final _passwordController =
  TextEditingController();

  bool _obscurePassword = true;

  // Confirm the entered password
  void _submitPassword() {
    if (!(_formKey.currentState?.validate() ??
        false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    Navigator.pop(
      context,
      _passwordController.text,
    );
  }

  @override
  void dispose() {
    _passwordController.clear();
    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Confirm Your Identity',
      ),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,

          child: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [
              const Text(
                'Please enter your current password '
                    'to securely resend the email change '
                    'verification link.',
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _passwordController,

                obscureText: _obscurePassword,

                keyboardType:
                TextInputType.visiblePassword,

                textInputAction:
                TextInputAction.done,

                decoration: InputDecoration(
                  labelText: 'Current Password',

                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                  ),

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

                validator: (value) {
                  if (value == null ||
                      value.isEmpty) {
                    return 'Please enter your password.';
                  }

                  return null;
                },

                onFieldSubmitted: (_) {
                  _submitPassword();
                },
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },

          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: _submitPassword,

          child: const Text('Confirm'),
        ),
      ],
    );
  }
}