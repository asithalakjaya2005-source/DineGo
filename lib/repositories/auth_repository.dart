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

    try {
      await _firestoreService.createUserProfile(user);
      return user;
    } catch (error) {
      throw ProfileSetupException(error);
    }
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

    return await _firestoreService.getUserProfile(
      user.uid,
    );
  }

  // Complete an incomplete user registration
  Future<UserModel> completeUserProfile({
    required String fullName,
  }) async {
    final user = currentUser;

    if (user == null || user.email == null) {
      throw StateError('User is not authenticated.');
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    final existingProfile =
    await _firestoreService.getUserProfile(user.uid);

    if (existingProfile != null) {
      return existingProfile;
    }

    final profile = UserModel(
      uid: user.uid,
      fullName: fullName.trim(),
      email: user.email!,
    );

    await _firestoreService.createUserProfile(profile);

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
      throw StateError('User is not authenticated.');
    }

    if (fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }

    await _firestoreService.updateUserProfile(
      uid: user.uid,
      fullName: fullName.trim(),
    );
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