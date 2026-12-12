import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthRepository {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepository({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService =
            firestoreService ?? FirestoreService();

  // Get the currently authenticated user
  User? get currentUser => _authService.currentUser;

  // Monitor authentication state changes
  Stream<User?> get authStateChanges =>
      _authService.authStateChanges;

  // Monitor user information changes
  Stream<User?> get userChanges =>
      _authService.userChanges;

  // Check whether the current user's email is verified
  bool get isEmailVerified =>
      _authService.isEmailVerified;

  // Get the currently authenticated user's email
  String? get currentUserEmail =>
      currentUser?.email;

  // Register a new user
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    final credential = await _authService.register(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user;

    if (firebaseUser == null) {
      throw StateError('User registration failed.');
    }

    final user = UserModel(
      uid: firebaseUser.uid,
      fullName: fullName.trim(),
      email: firebaseUser.email ?? email.trim(),
    );

    // Create the user's Firestore profile
    try {
      await _firestoreService.createUserProfile(user);
    } catch (error) {
      throw ProfileSetupException(error);
    }

    // Set the display name for personalised emails
    try {
      await _authService.updateDisplayName(
        fullName: fullName.trim(),
      );
    } on FirebaseAuthException {
      // A display name update failure should not
      // prevent email verification.
    }

    // Automatically send the verification email
    try {
      await _authService.sendEmailVerification();
    } catch (error) {
      throw EmailVerificationDeliveryException(
        user: user,
        cause: error,
      );
    }

    return user;
  }

  // Login an existing user and retrieve the profile
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final credential = await _authService.login(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user;

    if (firebaseUser == null) {
      throw StateError('User login failed.');
    }

    return await _firestoreService.getUserProfile(
      firebaseUser.uid,
    );
  }

  // Retrieve the current user's profile
  Future<UserModel?> getCurrentUserProfile() async {
    final user = currentUser;

    if (user == null) {
      return null;
    }

    final profile =
    await _firestoreService.getUserProfile(
      user.uid,
    );

    if (currentUser?.uid != user.uid) {
      throw StateError(
        'Authentication session has changed.',
      );
    }

    if (profile == null) {
      return null;
    }

    final firebaseUser = currentUser;

    if (firebaseUser != null &&
        firebaseUser.emailVerified &&
        firebaseUser.email != null &&
        profile.email != firebaseUser.email) {
      return await synchroniseVerifiedEmail();
    }

    return profile;
  }

  // Send or resend a verification email
  Future<void> sendEmailVerification() async {
    if (currentUser == null) {
      throw StateError(
        'User is not authenticated.',
      );
    }

    await _authService.sendEmailVerification();
  }

  // Refresh and check the email verification status
  Future<bool> checkEmailVerification() async {
    if (currentUser == null) {
      return false;
    }

    return await _authService.checkEmailVerification();
  }

  // Reload the authenticated user's information
  Future<User?> reloadCurrentUser() async {
    return await _authService.reloadCurrentUser();
  }

  // Request verification for a corrected email address
  Future<void> changeEmail({
    required String newEmail,
    String? password,
  }) async {
    final user = currentUser;

    if (user == null) {
      throw StateError(
        'User is not authenticated.',
      );
    }

    final email = newEmail.trim();

    if (email.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
            .hasMatch(email)) {
      throw ArgumentError(
        'Please enter a valid email address.',
      );
    }

    if (email.toLowerCase() ==
        user.email?.toLowerCase()) {
      throw ArgumentError(
        'Please enter a different email address.',
      );
    }

    try {
      await _authService.changeEmail(
        newEmail: email,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'requires-recent-login' ||
          password == null ||
          password.isEmpty) {
        rethrow;
      }

      if (currentUser?.uid != user.uid) {
        throw StateError(
          'Authentication session has changed.',
        );
      }

      // Re-authenticate only when required
      await _authService.reauthenticate(
        password: password,
      );

      if (currentUser?.uid != user.uid) {
        throw StateError(
          'Authentication session has changed.',
        );
      }

      await _authService.changeEmail(
        newEmail: email,
      );
    }
  }

  // Synchronise the verified Firebase email with Firestore
  Future<UserModel?> synchroniseVerifiedEmail() async {
    final originalUser = currentUser;

    if (originalUser == null) {
      throw StateError(
        'User is not authenticated.',
      );
    }

    final verified =
    await _authService.checkEmailVerification();

    final user = currentUser;

    if (user == null ||
        user.uid != originalUser.uid) {
      throw StateError(
        'Authentication session has changed.',
      );
    }

    if (!verified ||
        !user.emailVerified ||
        user.email == null) {
      throw StateError(
        'Email verification is required.',
      );
    }

    final uid = user.uid;
    final verifiedEmail = user.email!;

    final profile =
    await _firestoreService.getUserProfile(uid);

    if (currentUser?.uid != uid) {
      throw StateError(
        'Authentication session has changed.',
      );
    }

    if (profile == null) {
      return null;
    }

    // Update only when the verified email has changed
    if (profile.email != verifiedEmail) {
      await _firestoreService.updateUserEmail(
        uid: uid,
        email: verifiedEmail,
      );
    }

    if (currentUser?.uid != uid) {
      throw StateError(
        'Authentication session has changed.',
      );
    }

    return await _firestoreService.getUserProfile(uid);
  }

  // Complete an incomplete user registration
  Future<UserModel> completeUserProfile({
    required String fullName,
  }) async {
    final user = currentUser;

    if (user == null || user.email == null) {
      throw StateError(
        'User is not authenticated.',
      );
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError(
        'Full name is required.',
      );
    }

    final existingProfile =
    await getCurrentUserProfile();

    if (existingProfile != null) {
      return existingProfile;
    }

    final profile = UserModel(
      uid: user.uid,
      fullName: fullName.trim(),
      email: user.email!,
    );

    await _firestoreService.createUserProfile(
      profile,
    );

    try {
      await _authService.updateDisplayName(
        fullName: fullName.trim(),
      );
    } on FirebaseAuthException {
      // The Firestore profile has already been created.
    }

    return profile;
  }

  // Monitor profile changes
  Stream<UserModel?> watchUserProfile(String uid) {
    return _firestoreService.watchUserProfile(uid);
  }

  // Update the current user's full name
  Future<void> updateFullName(String fullName) async {
    final user = currentUser;

    if (user == null) {
      throw StateError(
        'User is not authenticated.',
      );
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError(
        'Full name is required.',
      );
    }

    await _firestoreService.updateUserProfile(
      uid: user.uid,
      fullName: fullName.trim(),
    );

    // Keep the Firebase Authentication display name
    // consistent with the Firestore profile
    try {
      await _authService.updateDisplayName(
        fullName: fullName.trim(),
      );
    } on FirebaseAuthException {
      // The Firestore profile update remains successful.
    }
  }

  // Send a password reset email
  Future<void> resetPassword({
    required String email,
  }) async {
    try {
      await _authService.resetPassword(
        email: email.trim(),
      );
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') {
        return;
      }

      rethrow;
    }
  }

  // Logout the current user
  Future<void> logout() async {
    await _authService.logout();
  }
}

// Handle incomplete profile creation
class ProfileSetupException implements Exception {
  final Object cause;

  const ProfileSetupException(this.cause);

  @override
  String toString() {
    return 'Account created, but profile setup failed. '
        'Please complete your profile again.';
  }
}

// Handle verification email delivery failures
class EmailVerificationDeliveryException
    implements Exception {
  final UserModel user;
  final Object cause;

  const EmailVerificationDeliveryException({
    required this.user,
    required this.cause,
  });

  @override
  String toString() {
    return 'Account created successfully, but the '
        'verification email could not be sent. '
        'Please request a new verification email.';
  }
}