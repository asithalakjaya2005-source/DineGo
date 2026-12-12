import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth;

  AuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  // Get the currently authenticated user
  User? get currentUser => _auth.currentUser;

  // Monitor authentication state changes
  Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  // Monitor user information changes
  Stream<User?> get userChanges =>
      _auth.userChanges();

  // Check whether the current user's email is verified
  bool get isEmailVerified =>
      _auth.currentUser?.emailVerified ?? false;

  // Register a new user
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Login an existing user
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Update the authenticated user's display name
  Future<void> updateDisplayName({
    required String fullName,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-signed-in',
        message: 'No authenticated user found.',
      );
    }

    await user.updateDisplayName(
      fullName.trim(),
    );
  }

  // Send an email verification link
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-signed-in',
        message: 'Please sign in to verify your email.',
      );
    }

    // Refresh the current user's information
    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null ||
        refreshedUser.uid != user.uid) {
      throw FirebaseAuthException(
        code: 'user-not-signed-in',
        message: 'Please sign in again.',
      );
    }

    // Do not send another email if already verified
    if (refreshedUser.emailVerified) {
      return;
    }

    await refreshedUser.sendEmailVerification();
  }

  // Refresh user information from Firebase
  Future<User?> reloadCurrentUser() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null ||
        refreshedUser.uid != user.uid) {
      return null;
    }

    return refreshedUser;
  }

  // Check the latest email verification status
  Future<bool> checkEmailVerification() async {
    final user = await reloadCurrentUser();

    if (user == null) {
      return false;
    }

    if (!user.emailVerified) {
      return false;
    }

    // Refresh the authentication token so that
    // Firestore receives the updated verification status
    await user.getIdToken(true);

    final currentUser = _auth.currentUser;

    return currentUser != null &&
        currentUser.uid == user.uid &&
        currentUser.emailVerified;
  }

  // Request verification before changing the email address
  Future<void> changeEmail({
    required String newEmail,
  }) async {
    final user = await reloadCurrentUser();

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-signed-in',
        message: 'Please sign in again.',
      );
    }

    // Only allow email correction for unverified accounts
    if (user.emailVerified) {
      throw FirebaseAuthException(
        code: 'email-already-verified',
        message: 'Your email is already verified.',
      );
    }

    final email = newEmail.trim();

    // Validate the new email address
    if (email.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
            .hasMatch(email)) {
      throw FirebaseAuthException(
        code: 'invalid-email',
        message: 'Please enter a valid email address.',
      );
    }

    // Prevent changing to the same email address
    if (email.toLowerCase() ==
        user.email?.toLowerCase()) {
      throw FirebaseAuthException(
        code: 'same-email',
        message: 'Please enter a different email address.',
      );
    }

    // Send a verification link to the new email address
    // Firebase updates the email after verification
    await user.verifyBeforeUpdateEmail(email);
  }

  // Re-authenticate the user when required by Firebase
  Future<void> reauthenticate({
    required String password,
  }) async {
    final user = _auth.currentUser;

    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'user-not-signed-in',
        message: 'Please sign in again.',
      );
    }

    if (password.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-password',
        message: 'Please enter your password.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );

    await user.reauthenticateWithCredential(
      credential,
    );
  }

  // Send password reset email
  Future<void> resetPassword({
    required String email,
  }) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Logout the current user
  Future<void> logout() async {
    await _auth.signOut();
  }
}