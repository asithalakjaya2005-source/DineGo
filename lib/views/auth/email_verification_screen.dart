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

  // Check the current email verification status
  Future<void> _checkVerification(
      BuildContext context,
      ) async {
    await viewModel.checkEmailVerification();
  }

  // Resend the verification email
  Future<void> _resendEmail(
      BuildContext context,
      ) async {
    final success =
    await viewModel.resendVerificationEmail();

    if (!context.mounted) return;

    if (success &&
        viewModel.requiresEmailVerification) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Verification email sent successfully.',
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
        _isLogoutDialogOpen) {
      return;
    }

    _isLogoutDialogOpen = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Back to Login'),

            content: const Text(
              'Are you sure you want to return to '
                  'the login screen? Your account will '
                  'not be deleted. You can verify your '
                  'email and sign in again later.',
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

  // Display the back to login button
  Widget _buildBackToLoginButton(
      BuildContext context,
      ) {
    return Align(
      alignment: Alignment.centerLeft,

      child: TextButton.icon(
        onPressed: viewModel.isBusy
            ? null
            : () => _confirmLogout(context),

        icon: const Icon(
          Icons.arrow_back_rounded,
        ),

        label: const Text(
          'Back to Login',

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

  // Display the registered email address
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
              viewModel.currentUserEmail ??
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
  Widget _buildVerifyButton(
      BuildContext context,
      ) {
    return SizedBox(
      width: double.infinity,
      height: 54,

      child: ElevatedButton.icon(
        onPressed: viewModel.isBusy
            ? null
            : () => _checkVerification(context),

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

            const Text(
              'Please verify your email address '
                  'before continuing to DineGo.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 24),

            _buildEmailAddress(),

            const SizedBox(height: 20),

            _buildInstructions(),

            const SizedBox(height: 24),

            _buildErrorMessage(),

            _buildVerifyButton(context),

            const SizedBox(height: 14),

            _buildResendButton(context),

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
        // Handle Android system back navigation.
        // Device-level behaviour requires final testing.
        return PopScope<Object?>(
          canPop: false,

          onPopInvokedWithResult:
              (didPop, result) async {
            if (didPop ||
                viewModel.isBusy ||
                _isLogoutDialogOpen) {
              return;
            }

            await _confirmLogout(context);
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
                        _buildBackToLoginButton(
                          context,
                        ),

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