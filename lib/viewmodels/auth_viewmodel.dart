import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../utils/validators.dart';
import '../utils/auth_error_handler.dart';

// Authentication states
enum AuthStatus {
  checking,
  signedOut,
  emailVerificationRequired,
  signedIn,
  profileIncomplete,
  sessionError,
}

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  late final StreamSubscription<User?> _authSubscription;

  AuthStatus _status = AuthStatus.checking;

  UserModel? _userProfile;
  String? _errorMessage;

  bool _isBusy = false;
  bool _isDisposed = false;

  int _sessionVersion = 0;

  // Email verification resend cooldown
  static const int resendCooldownDuration = 60;

  Timer? _resendTimer;
  DateTime? _resendAvailableAt;
  String? _cooldownUserId;

  AuthViewModel({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _authSubscription =
        _repository.authStateChanges.listen(
              (_) {
            if (!_isBusy && !_isDisposed) {
              unawaited(_syncSession());
            }
          },
          onError: (Object error) {
            if (_isBusy || _isDisposed) return;

            _sessionVersion++;
            _userProfile = null;
            _status = AuthStatus.sessionError;

            _errorMessage =
                AuthErrorHandler.getErrorMessage(error);

            _notify();
          },
        );
  }

  // Public getters
  AuthStatus get status => _status;

  UserModel? get userProfile => _userProfile;

  String? get errorMessage => _errorMessage;

  bool get isBusy => _isBusy;

  bool get isLoading =>
      _isBusy || _status == AuthStatus.checking;

  bool get isAuthenticated =>
      _status == AuthStatus.signedIn &&
          _repository.isEmailVerified;

  bool get requiresProfileSetup =>
      _status == AuthStatus.profileIncomplete;

  bool get requiresEmailVerification =>
      _status == AuthStatus.emailVerificationRequired;

  bool get isEmailVerified =>
      _repository.isEmailVerified;

  String? get currentUserEmail =>
      _repository.currentUserEmail;

  // Get the remaining resend cooldown time
  int get resendCooldownSeconds {
    final availableAt = _resendAvailableAt;

    if (availableAt == null ||
        _cooldownUserId !=
            _repository.currentUser?.uid) {
      return 0;
    }

    final remainingMilliseconds = availableAt
        .difference(DateTime.now())
        .inMilliseconds;

    if (remainingMilliseconds <= 0) {
      return 0;
    }

    return (remainingMilliseconds + 999) ~/ 1000;
  }

  // Check whether another verification email can be sent
  bool get canResendVerificationEmail =>
      !_isBusy &&
          !_isDisposed &&
          requiresEmailVerification &&
          resendCooldownSeconds == 0;

  // Notify active listeners safely
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Start the verification email resend cooldown
  void _startResendCooldown() {
    if (_isDisposed) return;

    final user = _repository.currentUser;

    if (user == null) return;

    _resendTimer?.cancel();

    _cooldownUserId = user.uid;

    _resendAvailableAt = DateTime.now().add(
      const Duration(
        seconds: resendCooldownDuration,
      ),
    );

    _resendTimer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (_isDisposed ||
            _repository.currentUser?.uid !=
                _cooldownUserId) {
          _clearResendCooldown();
          return;
        }

        if (resendCooldownSeconds == 0) {
          _clearResendCooldown();
        }

        _notify();
      },
    );

    _notify();
  }

  // Clear the resend timer and cooldown information
  void _clearResendCooldown() {
    _resendTimer?.cancel();
    _resendTimer = null;
    _resendAvailableAt = null;
    _cooldownUserId = null;
  }

  // Check the current authentication session
  Future<void> _syncSession({
    bool showLoading = true,
  }) async {
    if (_isDisposed) return;

    final version = ++_sessionVersion;

    if (showLoading) {
      _status = AuthStatus.checking;
      _notify();
    }

    while (!_isDisposed &&
        version == _sessionVersion) {
      final firebaseUser = _repository.currentUser;

      // No authenticated user
      if (firebaseUser == null) {
        _clearResendCooldown();

        _userProfile = null;
        _status = AuthStatus.signedOut;

        _notify();
        return;
      }

      // Clear cooldown information from another account
      if (_cooldownUserId != null &&
          _cooldownUserId != firebaseUser.uid) {
        _clearResendCooldown();
      }

      try {
        // Check the latest email verification status
        final emailVerified =
        await _repository.checkEmailVerification();

        if (_isDisposed ||
            version != _sessionVersion) {
          return;
        }

        if (_repository.currentUser?.uid !=
            firebaseUser.uid) {
          continue;
        }

        // Prevent unverified users from accessing
        // protected application features
        if (!emailVerified) {
          _userProfile = null;

          _status =
              AuthStatus.emailVerificationRequired;

          _notify();
          return;
        }

        // Email verification is complete
        _clearResendCooldown();

        // Retrieve the verified user's profile
        final profile =
        await _repository.getCurrentUserProfile();

        if (_isDisposed ||
            version != _sessionVersion) {
          return;
        }

        if (_repository.currentUser?.uid !=
            firebaseUser.uid) {
          continue;
        }

        _userProfile = profile;

        _status = profile == null
            ? AuthStatus.profileIncomplete
            : AuthStatus.signedIn;

        _notify();
        return;
      } catch (error) {
        if (_isDisposed ||
            version != _sessionVersion) {
          return;
        }

        if (_repository.currentUser?.uid !=
            firebaseUser.uid) {
          continue;
        }

        _userProfile = null;
        _status = AuthStatus.sessionError;

        _errorMessage ??=
            AuthErrorHandler.getErrorMessage(error);

        _notify();
        return;
      }
    }
  }

  // Execute an authentication operation safely
  Future<bool> _runOperation(
      Future<void> Function() operation, {
        String? validationError,
      }) async {
    if (_isBusy || _isDisposed) {
      return false;
    }

    if (validationError != null) {
      _errorMessage = validationError;

      _notify();
      return false;
    }

    _sessionVersion++;

    _isBusy = true;
    _errorMessage = null;

    _notify();

    bool success = false;

    try {
      await operation();

      success = true;
    } on EmailVerificationDeliveryException {
      if (!_isDisposed) {
        _errorMessage =
        'Your account was created successfully, '
            'but the verification email could not '
            'be sent. Please request a new '
            'verification email.';
      }
    } on ProfileSetupException {
      if (!_isDisposed) {
        _errorMessage =
        'Your account was created, but profile '
            'setup could not be completed. '
            'Please continue the account setup.';
      }
    } catch (error) {
      if (!_isDisposed) {
        _errorMessage =
            AuthErrorHandler.getErrorMessage(error);
      }
    } finally {
      if (!_isDisposed) {
        await _syncSession(
          showLoading: false,
        );

        _isBusy = false;

        _notify();
      }
    }

    return success &&
        !_isDisposed &&
        _status != AuthStatus.sessionError;
  }

  // Register a new user
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    final validationError =
        Validators.validateFullName(fullName) ??
            Validators.validateEmail(email) ??
            Validators.validatePassword(password) ??
            Validators.validateConfirmPassword(
              confirmPassword,
              password,
            );

    return _runOperation(
          () async {
        await _repository.register(
          fullName: fullName,
          email: email,
          password: password,
        );

        // A verification email has been sent
        if (!_isDisposed) {
          _startResendCooldown();
        }
      },
      validationError: validationError,
    );
  }

  // Login an existing user
  Future<bool> login({
    required String email,
    required String password,
  }) {
    final validationError =
        Validators.validateEmail(email) ??
            Validators.validateLoginPassword(password);

    return _runOperation(
          () async {
        await _repository.login(
          email: email,
          password: password,
        );
      },
      validationError: validationError,
    );
  }

  // Check whether the user has verified their email
  Future<bool> checkEmailVerification() async {
    if (_isBusy || _isDisposed) {
      return false;
    }

    if (_repository.currentUser == null) {
      return false;
    }

    final success = await _runOperation(
          () async {},
    );

    if (_isDisposed || !success) {
      return false;
    }

    if (_status == AuthStatus.signedIn ||
        _status == AuthStatus.profileIncomplete) {
      return true;
    }

    if (_status ==
        AuthStatus.emailVerificationRequired) {
      _errorMessage =
      'Your email is not verified yet. '
          'Please open your email and click '
          'the verification link.';

      _notify();
    }

    return false;
  }

  // Resend the email verification link
  Future<bool> resendVerificationEmail() {
    if (_isBusy || _isDisposed) {
      return Future.value(false);
    }

    if (!requiresEmailVerification) {
      return Future.value(false);
    }

    if (resendCooldownSeconds > 0) {
      _errorMessage =
      'Please wait $resendCooldownSeconds '
          'seconds before requesting another email.';

      _notify();

      return Future.value(false);
    }

    return _runOperation(
          () async {
        await _repository.sendEmailVerification();

        if (!_isDisposed) {
          _startResendCooldown();
        }
      },
    );
  }

  // Send a password reset email
  Future<bool> resetPassword(String email) {
    return _runOperation(
          () async {
        await _repository.resetPassword(
          email: email,
        );
      },
      validationError:
      Validators.validateEmail(email),
    );
  }

  // Complete an incomplete user profile
  Future<bool> completeProfile(String fullName) {
    if (_status != AuthStatus.profileIncomplete ||
        !_repository.isEmailVerified) {
      return Future.value(false);
    }

    return _runOperation(
          () async {
        await _repository.completeUserProfile(
          fullName: fullName,
        );
      },
      validationError:
      Validators.validateFullName(fullName),
    );
  }

  // Update the user's full name
  Future<bool> updateFullName(String fullName) {
    if (!isAuthenticated) {
      return Future.value(false);
    }

    return _runOperation(
          () async {
        await _repository.updateFullName(
          fullName,
        );
      },
      validationError:
      Validators.validateFullName(fullName),
    );
  }

  // Refresh the current session and profile
  Future<bool> refreshSession() {
    return _runOperation(
          () async {},
    );
  }

  // Logout the current user
  Future<bool> logout() {
    return _runOperation(
          () async {
        await _repository.logout();

        _clearResendCooldown();
      },
    );
  }

  // Clear the previous error message
  void clearError() {
    if (_isDisposed) return;

    _errorMessage = null;

    _notify();
  }

  // Release resources
  @override
  void dispose() {
    _isDisposed = true;

    _sessionVersion++;

    _clearResendCooldown();

    unawaited(
      _authSubscription.cancel(),
    );

    super.dispose();
  }
}