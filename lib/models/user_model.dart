import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  static const String customerRole = 'customer';
  static const String adminRole = 'admin';

  final String uid;
  final String fullName;
  final String email;
  final String role;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.role = customerRole,
    this.createdAt,
  });

  // Check whether the user is an administrator
  bool get isAdmin => role == adminRole;

  // Check whether the user is a customer
  bool get isCustomer => role == customerRole;

  // Convert Firestore document into a UserModel
  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('User profile does not exist.');
    }

    return UserModel.fromMap(document.id, data);
  }

  // Convert user data into a UserModel
  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    return UserModel(
      uid: uid,
      fullName: data['fullName'] as String,
      email: data['email'] as String,
      role: data['role'] == adminRole ? adminRole : customerRole,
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
