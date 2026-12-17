import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/user_model.dart';

void main() {
  group('User Model Unit Tests', () {
    const customer = UserModel(
      uid: 'customer_001',
      fullName: 'Sample Customer',
      email: 'customer@example.com',
    );

    const admin = UserModel(
      uid: 'admin_001',
      fullName: 'Sample Admin',
      email: 'admin@example.com',
      role: UserModel.adminRole,
    );

    // TC-UM01: Verify default user role
    test('Default user role is customer', () {
      expect(customer.role, UserModel.customerRole);
    });

    // TC-UM02: Verify customer role
    test('Customer role is identified correctly', () {
      expect(customer.isCustomer, isTrue);
    });

    // TC-UM03: Verify admin role
    test('Admin role is identified correctly', () {
      expect(admin.isAdmin, isTrue);
      expect(admin.role, UserModel.adminRole);
    });

    // TC-UM04: Prevent customer admin identification
    test('Customer is not identified as admin', () {
      expect(customer.isAdmin, isFalse);
    });

    // TC-UM05: Verify admin customer status
    test('Admin is not identified as customer', () {
      expect(admin.isCustomer, isFalse);
    });

    // TC-UM06: Support existing users without a role
    test('Existing user defaults to customer', () {
      final user = UserModel.fromMap('user_001', {
        'fullName': 'Existing Customer',
        'email': 'existing@example.com',
      });

      expect(user.uid, 'user_001');
      expect(user.fullName, 'Existing Customer');
      expect(user.email, 'existing@example.com');
      expect(user.role, UserModel.customerRole);
      expect(user.isCustomer, isTrue);
      expect(user.isAdmin, isFalse);
    });

    // TC-UM07: Read admin role from user data
    test('Admin role is loaded correctly from user data', () {
      final user = UserModel.fromMap('admin_001', {
        'fullName': 'Sample Admin',
        'email': 'admin@example.com',
        'role': 'admin',
      });

      expect(user.uid, 'admin_001');
      expect(user.role, UserModel.adminRole);
      expect(user.isAdmin, isTrue);
      expect(user.isCustomer, isFalse);
    });

    // TC-UM08: Handle unsupported user roles
    test('Invalid role defaults to customer', () {
      final user = UserModel.fromMap('user_002', {
        'fullName': 'Sample User',
        'email': 'user@example.com',
        'role': 'unknown',
      });

      expect(user.role, UserModel.customerRole);
      expect(user.isCustomer, isTrue);
      expect(user.isAdmin, isFalse);
    });

    // TC-UM09: Verify registration data
    test('Registration map does not include a user role', () {
      final data = customer.toCreateMap();

      expect(data['fullName'], customer.fullName);
      expect(data['email'], customer.email);
      expect(data['createdAt'], isA<FieldValue>());
      expect(data.containsKey('role'), isFalse);
      expect(data.containsKey('uid'), isFalse);
      expect(data.length, 3);

      expect(admin.toCreateMap().containsKey('role'), isFalse);
    });
  });
}
