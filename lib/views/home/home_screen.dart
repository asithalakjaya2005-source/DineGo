import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_message.dart';

class HomeScreen extends StatelessWidget {
  final AuthViewModel viewModel;

  const HomeScreen({
    super.key,
    required this.viewModel,
  });

  // Display logout confirmation
  Future<void> _confirmLogout(
      BuildContext context,
      ) async {
    if (viewModel.isBusy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text(
            'Are you sure you want to sign out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await viewModel.logout();
    }
  }

  // Edit the current user's profile
  Future<void> _editProfile(
      BuildContext context,
      ) async {
    if (viewModel.isBusy) return;

    final formKey = GlobalKey<FormState>();

    final originalName =
        viewModel.userProfile?.fullName ?? '';

    String fullName = originalName;

    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Profile'),

          content: Form(
            key: formKey,
            child: TextFormField(
              initialValue: originalName,

              maxLength:
              AppConstants.maxFullNameLength,

              keyboardType: TextInputType.name,

              textCapitalization:
              TextCapitalization.words,

              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(
                  Icons.person_outline,
                ),
              ),

              validator: Validators.validateFullName,

              onChanged: (value) {
                fullName = value;
              },
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () {
                if (formKey.currentState?.validate() ??
                    false) {
                  Navigator.pop(
                    dialogContext,
                    fullName.trim(),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (updatedName == null ||
        !context.mounted ||
        viewModel.isBusy) {
      return;
    }

    if (updatedName == originalName) {
      return;
    }

    final success = await viewModel.updateFullName(
      updatedName,
    );

    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile updated successfully.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,

      builder: (context, child) {
        final profile = viewModel.userProfile;

        return Scaffold(
          backgroundColor: AppColors.background,

          appBar: AppBar(
            title: const Text(AppConstants.appName),

            automaticallyImplyLeading: false,

            actions: [
              IconButton(
                onPressed: viewModel.isBusy
                    ? null
                    : () {
                  _confirmLogout(context);
                },

                tooltip: 'Sign out',

                icon: const Icon(
                  Icons.logout_rounded,
                ),
              ),

              const SizedBox(width: 8),
            ],
          ),

          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 500,
                  ),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                    children: [
                      const AppLogo(size: 90),

                      const SizedBox(height: 32),

                      // Welcome heading
                      const Text(
                        'Welcome to DineGo!',

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Display the user's full name
                      Text(
                        profile?.fullName ?? 'User',

                        textAlign: TextAlign.center,

                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // User account information
                      Card(
                        child: Padding(
                          padding:
                          const EdgeInsets.all(20),

                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,

                            children: [
                              const Text(
                                'Account Information',

                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight:
                                  FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Full name
                              ListTile(
                                contentPadding:
                                EdgeInsets.zero,

                                leading: const Icon(
                                  Icons.person_outline,
                                  color: AppColors.primary,
                                ),

                                title:
                                const Text('Full Name'),

                                subtitle: Text(
                                  profile?.fullName ?? '',
                                ),
                              ),

                              const Divider(),

                              // Email address
                              ListTile(
                                contentPadding:
                                EdgeInsets.zero,

                                leading: const Icon(
                                  Icons.email_outlined,
                                  color: AppColors.primary,
                                ),

                                title: const Text(
                                  'Email Address',
                                ),

                                subtitle: Text(
                                  profile?.email ?? '',
                                ),
                              ),

                              const Divider(),

                              // Account status
                              const ListTile(
                                contentPadding:
                                EdgeInsets.zero,

                                leading: Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                ),

                                title: Text('Account Status'),

                                subtitle: Text('Signed in'),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Login success message
                      const Text(
                        'You have successfully signed '
                            'in to your DineGo account.',

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.success,
                        ),
                      ),

                      // Display authentication errors
                      if (viewModel.errorMessage !=
                          null) ...[
                        const SizedBox(height: 16),

                        ErrorMessage(
                          message: viewModel.errorMessage,

                          onDismiss: viewModel.clearError,
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Edit profile button
                      CustomButton(
                        text: 'Edit Profile',

                        icon: Icons.edit_outlined,

                        onPressed: viewModel.isBusy
                            ? null
                            : () {
                          _editProfile(context);
                        },
                      ),

                      const SizedBox(height: 16),

                      // Sign out button
                      CustomButton(
                        text: 'Sign Out',

                        icon: Icons.logout_rounded,

                        isLoading: viewModel.isBusy,

                        onPressed: viewModel.isBusy
                            ? null
                            : () {
                          _confirmLogout(context);
                        },
                      ),
                    ],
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