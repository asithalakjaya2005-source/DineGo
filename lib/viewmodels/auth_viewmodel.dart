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

  AuthViewModel({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _authSubscription = _repository.authStateChanges.listen(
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
      _status == AuthStatus.signedIn;

  bool get requiresProfileSetup =>
      _status == AuthStatus.profileIncomplete;

  // Notify active listeners safely
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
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

      if (firebaseUser == null) {
        _userProfile = null;
        _status = AuthStatus.signedOut;
        _notify();
        return;
      }

      try {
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
    } catch (error) {
      if (!_isDisposed) {
        _errorMessage =
            AuthErrorHandler.getErrorMessage(error);
      }
    } finally {
      if (!_isDisposed) {
        await _syncSession(showLoading: false);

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
    return _runOperation(
          () async {
        await _repository.updateFullName(fullName);
      },
      validationError:
      Validators.validateFullName(fullName),
    );
  }

  // Refresh the current session and profile
  Future<bool> refreshSession() {
    return _runOperation(() async {});
  }

  // Logout the current user
  Future<bool> logout() {
    return _runOperation(
          () async {
        await _repository.logout();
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

    unawaited(_authSubscription.cancel());

    super.dispose();
  }
}