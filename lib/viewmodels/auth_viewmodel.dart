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

  // Registration correction information
  bool _isEditingRegistration = false;
  String? _registrationFullName;
  String? _pendingVerificationEmail;
  String? _pendingEmailUserId;

  bool _requiresRecentLogin = false;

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

  // Registration correction getters
  bool get isEditingRegistration =>
      _isEditingRegistration &&
          requiresEmailVerification;

  String get registrationFullName =>
      _registrationFullName ??
          _repository.currentUser?.displayName ??
          '';

  String? get pendingVerificationEmail {
    if (_pendingEmailUserId !=
        _repository.currentUser?.uid) {
      return null;
    }

    return _pendingVerificationEmail;
  }

  String? get verificationEmail =>
      pendingVerificationEmail ?? currentUserEmail;

  String get registrationEmail =>
      verificationEmail ?? '';

  bool get hasPendingEmailChange =>
      pendingVerificationEmail != null;

  bool get requiresRecentLogin =>
      _requiresRecentLogin;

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

  // Compare email addresses
  bool _sameEmail(String? first, String? second) {
    if (first == null || second == null) {
      return false;
    }

    return first.trim().toLowerCase() ==
        second.trim().toLowerCase();
  }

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

  // Clear resend cooldown information
  void _clearResendCooldown() {
    _resendTimer?.cancel();
    _resendTimer = null;
    _resendAvailableAt = null;
    _cooldownUserId = null;
  }

  // Clear temporary registration correction information
  void _clearRegistrationCorrection() {
    _isEditingRegistration = false;
    _registrationFullName = null;
    _pendingVerificationEmail = null;
    _pendingEmailUserId = null;
    _requiresRecentLogin = false;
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
        _clearRegistrationCorrection();

        _userProfile = null;
        _status = AuthStatus.signedOut;

        _notify();
        return;
      }

      // Clear information belonging to another account
      if (_cooldownUserId != null &&
          _cooldownUserId != firebaseUser.uid) {
        _clearResendCooldown();
      }

      if (_pendingEmailUserId != null &&
          _pendingEmailUserId != firebaseUser.uid) {
        _clearRegistrationCorrection();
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

        final latestUser = _repository.currentUser;

        final pendingEmail = pendingVerificationEmail;

        // During email correction, require the new email
        // to be verified before allowing home access
        final pendingEmailVerified =
            pendingEmail == null ||
                _sameEmail(
                  latestUser?.email,
                  pendingEmail,
                );

        if (!emailVerified ||
            !pendingEmailVerified) {
          _userProfile = null;

          _status =
              AuthStatus.emailVerificationRequired;

          _notify();
          return;
        }

        // Email verification is complete
        _clearResendCooldown();
        _clearRegistrationCorrection();

        // Retrieve the verified user's profile
        // and synchronise the verified email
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
    _requiresRecentLogin = false;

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
    } on FirebaseAuthException catch (error) {
      if (!_isDisposed) {
        switch (error.code) {
          case 'requires-recent-login':
            _requiresRecentLogin = true;

            _errorMessage =
            'Please enter your password to '
                'confirm your identity.';
            break;

          case 'email-already-in-use':
            _errorMessage =
            'This email address is already '
                'registered. Please use another email.';
            break;

          case 'same-email':
            _errorMessage =
            'Please enter a different email address.';
            break;

          case 'email-already-verified':
            _errorMessage =
            'The current email has already been '
                'verified. Please check your '
                'verification status or sign in again.';
            break;

          case 'user-not-signed-in':
            _errorMessage =
            'Your session has ended. '
                'Please sign in again.';
            break;

          default:
            _errorMessage =
                AuthErrorHandler.getErrorMessage(error);
        }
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
        _clearRegistrationCorrection();

        _registrationFullName = fullName.trim();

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
        _clearRegistrationCorrection();

        await _repository.login(
          email: email,
          password: password,
        );
      },
      validationError: validationError,
    );
  }

  // Open the registration correction screen
  Future<bool> openRegistrationCorrection() async {
    if (_isBusy ||
        _isDisposed ||
        !requiresEmailVerification) {
      return false;
    }

    final success = await _runOperation(
          () async {
        final user = _repository.currentUser;

        if (user == null) {
          throw StateError(
            'User is not authenticated.',
          );
        }

        final profile =
        await _repository.getCurrentUserProfile();

        if (_isDisposed) return;

        if (_repository.currentUser?.uid != user.uid) {
          throw StateError(
            'Authentication session has changed.',
          );
        }

        _registrationFullName =
            profile?.fullName ??
                _registrationFullName ??
                user.displayName ??
                '';

        _isEditingRegistration = true;
      },
    );

    return success && isEditingRegistration;
  }

  // Return to the email verification screen
  void closeRegistrationCorrection() {
    if (_isBusy || _isDisposed) return;

    _isEditingRegistration = false;
    _requiresRecentLogin = false;
    _errorMessage = null;

    _notify();
  }

  // Change the registration email address
  Future<bool> changeRegistrationEmail({
    required String newEmail,
    String? password,
  }) {
    if (_isBusy ||
        _isDisposed ||
        !isEditingRegistration) {
      return Future.value(false);
    }

    final email = newEmail.trim();

    String? validationError =
    Validators.validateEmail(email);

    if (validationError == null &&
        _sameEmail(email, currentUserEmail)) {
      validationError =
      'Please enter a different email address.';
    }

    if (validationError == null &&
        _sameEmail(
          email,
          pendingVerificationEmail,
        )) {
      validationError =
      'A verification link has already been '
          'requested for this email address. '
          'Please return to the verification screen.';
    }

    if (validationError == null &&
        hasPendingEmailChange &&
        resendCooldownSeconds > 0) {
      validationError =
      'Please wait $resendCooldownSeconds '
          'seconds before requesting another email.';
    }

    return _runOperation(
          () async {
        final user = _repository.currentUser;

        if (user == null) {
          throw StateError(
            'User is not authenticated.',
          );
        }

        await _repository.changeEmail(
          newEmail: email,
          password: password,
        );

        if (_isDisposed) return;

        if (_repository.currentUser?.uid != user.uid) {
          throw StateError(
            'Authentication session has changed.',
          );
        }

        // Remember the requested email temporarily
        // without changing the Firestore profile
        _pendingVerificationEmail = email;
        _pendingEmailUserId = user.uid;

        _isEditingRegistration = false;
        _requiresRecentLogin = false;

        _startResendCooldown();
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
      if (hasPendingEmailChange) {
        _errorMessage =
        'Your new email address is not verified '
            'yet. Please open the verification link '
            'sent to $verificationEmail.';
      } else {
        _errorMessage =
        'Your email is not verified yet. '
            'Please open your email and click '
            'the verification link.';
      }

      _notify();
    }

    return false;
  }

  // Resend the email verification link
  Future<bool> resendVerificationEmail({
    String? password,
  }) {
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
        final pendingEmail =
            pendingVerificationEmail;

        if (pendingEmail != null) {
          // Check whether the corrected email has
          // already been verified
          await _repository.reloadCurrentUser();

          if (_isDisposed) return;

          if (_sameEmail(
            currentUserEmail,
            pendingEmail,
          ) &&
              _repository.isEmailVerified) {
            return;
          }

          // Resend the email change verification link
          await _repository.changeEmail(
            newEmail: pendingEmail,
            password: password,
          );
        } else {
          // Resend the original verification link
          await _repository.sendEmailVerification();
        }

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
        _clearRegistrationCorrection();
      },
    );
  }

  // Clear the previous error message
  void clearError() {
    if (_isDisposed) return;

    _errorMessage = null;
    _requiresRecentLogin = false;

    _notify();
  }

  // Release resources
  @override
  void dispose() {
    _isDisposed = true;

    _sessionVersion++;

    _clearResendCooldown();
    _clearRegistrationCorrection();

    unawaited(
      _authSubscription.cancel(),
    );

    super.dispose();
  }
}