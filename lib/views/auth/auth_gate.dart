import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_message.dart';

import '../splash/splash_screen.dart';
import '../home/home_screen.dart';
import '../admin/admin_dashboard_screen.dart';

import 'login_screen.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'complete_profile_screen.dart';
import 'email_verification_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthViewModel _viewModel;

  @override
  void initState() {
    super.initState();

    _viewModel = AuthViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,

      builder: (context, child) {
        switch (_viewModel.status) {
          // Check the current authentication session
          case AuthStatus.checking:
            return const SplashScreen();

          // Display login and registration screens
          case AuthStatus.signedOut:
            return _SignedOutFlow(viewModel: _viewModel);

          // Require email verification before access
          case AuthStatus.emailVerificationRequired:

            // Return to registration with existing details
            if (_viewModel.isEditingRegistration) {
              return RegisterScreen(
                key: const ValueKey('registration_correction'),

                viewModel: _viewModel,

                isCorrection: true,

                onLogin: () {
                  _viewModel.closeRegistrationCorrection();
                },
              );
            }

            // Display email verification screen
            return EmailVerificationScreen(viewModel: _viewModel);

          // Navigate verified users according to their role
          case AuthStatus.signedIn:
            final profile = _viewModel.userProfile;

            // Prevent access without a valid user profile
            if (profile == null) {
              return _SessionErrorScreen(viewModel: _viewModel);
            }

            // Prevent access without email verification
            if (!_viewModel.isEmailVerified) {
              return EmailVerificationScreen(viewModel: _viewModel);
            }

            // Display the administrator dashboard
            if (profile.isAdmin) {
              return AdminDashboardScreen(
                key: ValueKey('admin_${profile.uid}'),

                fullName: profile.fullName,

                isBusy: _viewModel.isBusy,

                onLogout: () async {
                  await _viewModel.logout();
                },
              );
            }

            // Display the customer home screen
            return HomeScreen(
              key: ValueKey('customer_${profile.uid}'),

              viewModel: _viewModel,
            );

          // Complete a missing user profile
          case AuthStatus.profileIncomplete:
            return CompleteProfileScreen(viewModel: _viewModel);

          // Display authentication session errors
          case AuthStatus.sessionError:
            return _SessionErrorScreen(viewModel: _viewModel);
        }
      },
    );
  }
}

// Available signed-out screens
enum _AuthPage { login, register, forgotPassword }

// Manage navigation between authentication screens
class _SignedOutFlow extends StatefulWidget {
  final AuthViewModel viewModel;

  const _SignedOutFlow({required this.viewModel});

  @override
  State<_SignedOutFlow> createState() => _SignedOutFlowState();
}

class _SignedOutFlowState extends State<_SignedOutFlow> {
  _AuthPage _currentPage = _AuthPage.login;

  // Navigate between signed-out screens
  void _navigateTo(_AuthPage page) {
    if (widget.viewModel.isBusy) return;

    widget.viewModel.clearError();

    setState(() {
      _currentPage = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget screen;

    switch (_currentPage) {
      // Login screen
      case _AuthPage.login:
        screen = LoginScreen(
          viewModel: widget.viewModel,

          onRegister: () {
            _navigateTo(_AuthPage.register);
          },

          onForgotPassword: () {
            _navigateTo(_AuthPage.forgotPassword);
          },
        );

      // Normal registration screen
      case _AuthPage.register:
        screen = RegisterScreen(
          key: const ValueKey('new_registration'),

          viewModel: widget.viewModel,

          isCorrection: false,

          onLogin: () {
            _navigateTo(_AuthPage.login);
          },
        );

      // Password reset screen
      case _AuthPage.forgotPassword:
        screen = ForgotPasswordScreen(
          viewModel: widget.viewModel,

          onLogin: () {
            _navigateTo(_AuthPage.login);
          },
        );
    }

    // Handle Android back navigation
    return PopScope<Object?>(
      canPop: _currentPage == _AuthPage.login && !widget.viewModel.isBusy,

      onPopInvokedWithResult: (didPop, result) {
        if (didPop || widget.viewModel.isBusy) {
          return;
        }

        if (_currentPage != _AuthPage.login) {
          _navigateTo(_AuthPage.login);
        }
      },

      child: screen,
    );
  }
}

// Display session errors and recovery options
class _SessionErrorScreen extends StatelessWidget {
  final AuthViewModel viewModel;

  const _SessionErrorScreen({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 80,
                    color: AppColors.error,
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'Unable to Load Your Session',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Please check your internet '
                    'connection and try again.',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 24),

                  ErrorMessage(message: viewModel.errorMessage),

                  const SizedBox(height: 24),

                  CustomButton(
                    text: 'Try Again',

                    icon: Icons.refresh_rounded,

                    isLoading: viewModel.isBusy,

                    onPressed: viewModel.isBusy
                        ? null
                        : () async {
                            await viewModel.refreshSession();
                          },
                  ),

                  const SizedBox(height: 16),

                  TextButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () async {
                            await viewModel.logout();
                          },

                    icon: const Icon(Icons.logout_rounded),

                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
