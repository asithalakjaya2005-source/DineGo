import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/auth_repository.dart';

class AuthErrorHandler {
  AuthErrorHandler._();

  static String getErrorMessage(Object error) {
    // Handle incomplete profile creation
    if (error is ProfileSetupException) {
      return 'Your account has been created, but your '
          'profile could not be saved. '
          'Please complete your profile.';
    }

    // Handle Firebase Authentication errors
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';

        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Incorrect email address or password.';

        case 'email-already-in-use':
          return 'Unable to create an account with this email. '
              'Please try signing in or resetting your password.';

        case 'weak-password':
          return 'Your password is too weak. '
              'Please choose a stronger password.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'network-request-failed':
          return 'Please check your internet connection.';

        case 'operation-not-allowed':
          return 'This authentication method is unavailable.';

        case 'requires-recent-login':
          return 'Please sign in again to continue.';

        default:
          return 'Authentication failed. Please try again.';
      }
    }

    // Handle Firestore errors
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform '
              'this action.';

        case 'unavailable':
          return 'The service is temporarily unavailable. '
              'Please try again.';

        case 'deadline-exceeded':
          return 'The request timed out. Please try again.';

        default:
          return 'A database error occurred. '
              'Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}