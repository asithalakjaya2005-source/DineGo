import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.createdAt,
  });

  // Convert Firestore document into a UserModel
  factory UserModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw StateError('User profile does not exist.');
    }

    return UserModel(
      uid: document.id,
      fullName: data['fullName'] as String,
      email: data['email'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // Convert user information for Firestore registration
  Map<String, dynamic> toCreateMap() {
    return {
      'fullName': fullName,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}