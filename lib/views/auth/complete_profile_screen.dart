import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/error_message.dart';

class CompleteProfileScreen extends StatefulWidget {
  final AuthViewModel viewModel;

  const CompleteProfileScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState
    extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();

  AuthViewModel get _viewModel => widget.viewModel;

  // Complete the user's Firestore profile
  Future<void> _completeProfile() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    _viewModel.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await _viewModel.completeProfile(
      _fullNameController.text.trim(),
    );
  }

  // Sign out of the current account
  Future<void> _logout() async {
    if (_viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    await _viewModel.logout();
  }

  // Release the text editing controller
  @override
  void dispose() {
    _fullNameController.dispose();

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

                  child: Form(
                    key: _formKey,

                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,

                      children: [
                        // Profile setup icon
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
                              Icons.manage_accounts_outlined,
                              size: 54,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Screen heading
                        const Text(
                          'Complete Your Profile',

                          textAlign: TextAlign.center,

                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Profile setup instructions
                        const Text(
                          'Your account is ready. '
                              'Please complete your profile '
                              'to continue using DineGo.',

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

                        // Full name input field
                        CustomTextField(
                          controller: _fullNameController,

                          label: 'Full Name',

                          hintText: 'Enter your full name',

                          prefixIcon:
                          Icons.person_outline_rounded,

                          keyboardType: TextInputType.name,

                          textInputAction:
                          TextInputAction.done,

                          validator:
                          Validators.validateFullName,

                          maxLength:
                          AppConstants.maxFullNameLength,

                          enabled: !_viewModel.isBusy,

                          onFieldSubmitted: (_) {
                            _completeProfile();
                          },
                        ),

                        const SizedBox(height: 24),

                        // Complete profile button
                        CustomButton(
                          text: 'Complete Profile',

                          icon: Icons.check_circle_outline,

                          onPressed: _viewModel.isBusy
                              ? null
                              : _completeProfile,

                          isLoading: _viewModel.isBusy,
                        ),

                        const SizedBox(height: 24),

                        // Sign out button
                        TextButton.icon(
                          onPressed: _viewModel.isBusy
                              ? null
                              : _logout,

                          icon: const Icon(
                            Icons.logout_rounded,
                            color: AppColors.primaryDark,
                          ),

                          label: const Text(
                            'Sign Out',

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
            );
          },
        ),
      ),
    );
  }
}