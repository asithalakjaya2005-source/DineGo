import '../core/constants/app_constants.dart';

class Validators {
  Validators._();

  // Validate full name
  static String? validateFullName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Please enter your full name.';
    }

    if (name.length < 2) {
      return 'Full name must contain at least 2 characters.';
    }

    if (name.length > AppConstants.maxFullNameLength) {
      return 'Full name must not exceed '
          '${AppConstants.maxFullNameLength} characters.';
    }

    return null;
  }

  // Validate email address
  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Please enter your email address.';
    }

    final emailPattern = RegExp(
      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
    );

    if (!emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  // Validate registration password
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password.';
    }

    if (value.trim().isEmpty) {
      return 'Password cannot contain only spaces.';
    }

    if (value.length < AppConstants.minPasswordLength) {
      return 'Password must contain at least '
          '${AppConstants.minPasswordLength} characters.';
    }

    return null;
  }

  // Validate login password
  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password.';
    }

    return null;
  }

  // Validate password confirmation
  static String? validateConfirmPassword(
      String? value,
      String password,
      ) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }

    if (value != password) {
      return 'Passwords do not match.';
    }

    return null;
  }
}