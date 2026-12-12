import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Reference to the users collection
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppConstants.usersCollection);

  // Create a new user profile
  Future<void> createUserProfile(UserModel user) async {
    await _users.doc(user.uid).set(
      user.toCreateMap(),
    );
  }

  // Retrieve a user profile using Firebase UID
  Future<UserModel?> getUserProfile(String uid) async {
    final document = await _users.doc(uid).get();

    if (!document.exists) {
      return null;
    }

    return UserModel.fromFirestore(document);
  }

  // Monitor real-time user profile changes
  Stream<UserModel?> watchUserProfile(String uid) {
    return _users.doc(uid).snapshots().map((document) {
      if (!document.exists) {
        return null;
      }

      return UserModel.fromFirestore(document);
    });
  }

  // Update the user's full name
  Future<void> updateUserProfile({
    required String uid,
    required String fullName,
  }) async {
    await _users.doc(uid).update({
      'fullName': fullName.trim(),
    });
  }

  // Synchronise the verified email with the user profile
  Future<void> updateUserEmail({
    required String uid,
    required String email,
  }) async {
    final trimmedUid = uid.trim();
    final trimmedEmail = email.trim();

    if (trimmedUid.isEmpty) {
      throw ArgumentError(
        'User ID is required.',
      );
    }

    if (trimmedEmail.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
            .hasMatch(trimmedEmail)) {
      throw ArgumentError(
        'A valid email address is required.',
      );
    }

    await _users.doc(trimmedUid).update({
      'email': trimmedEmail,
    });
  }
}