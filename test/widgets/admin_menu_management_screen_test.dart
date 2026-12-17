import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/menu_item_model.dart';
import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/views/admin/admin_menu_management_screen.dart';
import 'package:dine_go/views/admin/admin_menu_item_form_screen.dart';

import '../viewmodels/admin_menu_viewmodel_test.dart' as test_data;

void main() {
  late test_data.FakeAdminMenuRepository repository;

  late RestaurantModel restaurant;

  late List<MenuItemModel> sampleMenuItems;

  setUp(() {
    repository = test_data.FakeAdminMenuRepository();

    restaurant = RestaurantModel(
      id: 'restaurant_001',
      name: 'DineGo Test Restaurant',
      description: 'Sample restaurant for widget testing.',
      category: 'Sri Lankan',
      address: 'Jaffna, Sri Lanka',
      latitude: 9.66,
      longitude: 80.02,
      rating: 0.0,
      reviewCount: 0,
      imageUrl: '',
      isActive: true,
    );

    sampleMenuItems = [
      test_data.createTestMenuItem(),

      test_data.createTestMenuItem(
        id: 'menu_002',
        name: 'Chicken Kottu',
        description: 'Fresh chicken kottu.',
        price: 950.00,
      ),

      test_data.createTestMenuItem(
        id: 'menu_003',
        name: 'Mango Juice',
        description: 'Fresh mango drink.',
        category: 'Beverages',
        price: 350.00,
        isAvailable: false,
      ),
    ];
  });

  // Build the menu management screen for testing.
  Future<void> pumpMenuScreen(
    WidgetTester tester, {
    bool loadData = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1200, 2000));

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());

      await repository.dispose();

      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AdminMenuManagementScreen(
          restaurant: restaurant,
          repository: repository,
        ),
      ),
    );

    if (loadData) {
      repository.emitMenuItems(sampleMenuItems);

      await tester.pumpAndSettle();
    }
  }

  // Find a button inside the currently displayed dialog.
  Finder findDialogButton(String label) {
    return find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, label),
    );
  }

  // Open the first food item's price dialog.
  Future<void> openPriceDialog(WidgetTester tester) async {
    final button = find.widgetWithText(OutlinedButton, 'Update Price').first;

    await tester.ensureVisible(button);

    await tester.tap(button);

    await tester.pumpAndSettle();
  }

  // Open the first available food item's confirmation dialog.
  Future<void> openUnavailableDialog(WidgetTester tester) async {
    final button = find
        .widgetWithText(OutlinedButton, 'Mark Unavailable')
        .first;

    await tester.ensureVisible(button);

    await tester.tap(button);

    await tester.pumpAndSettle();
  }

  group('Admin Menu Management - Loading and Display', () {
    // Test 01
    testWidgets('displays loading indicator while loading food items', (
      tester,
    ) async {
      await pumpMenuScreen(tester, loadData: false);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(find.text('Manage Food Menu'), findsOneWidget);

      final addButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Add Food Item'),
      );

      expect(addButton.onPressed, isNull);
    });

    // Test 02
    testWidgets('displays restaurant information and food items', (
      tester,
    ) async {
      await pumpMenuScreen(tester);

      expect(find.text('Manage Food Menu'), findsOneWidget);

      expect(find.text('DineGo Test Restaurant'), findsOneWidget);

      expect(find.text('Chicken Fried Rice'), findsOneWidget);

      expect(find.text('Chicken Kottu'), findsOneWidget);

      expect(find.text('Mango Juice'), findsOneWidget);

      expect(find.text('LKR 850.00'), findsOneWidget);

      expect(find.text('LKR 950.00'), findsOneWidget);

      expect(find.text('LKR 350.00'), findsOneWidget);

      expect(find.text('3 food items'), findsOneWidget);
    });

    // Test 03
    testWidgets('displays an empty menu message when no items exist', (
      tester,
    ) async {
      await pumpMenuScreen(tester, loadData: false);

      repository.emitMenuItems([]);

      await tester.pumpAndSettle();

      expect(find.text('No Food Items Available'), findsOneWidget);

      expect(find.text('0 food items'), findsOneWidget);

      expect(find.text('Add Food Item'), findsOneWidget);
    });

    // Test 04
    testWidgets('displays loading error and allows retry', (tester) async {
      await pumpMenuScreen(tester, loadData: false);

      repository.emitError(StateError('Database loading failed.'));

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Food Items'), findsOneWidget);

      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Try Again'));

      await tester.pump();

      expect(repository.watchCount, 2);

      repository.emitMenuItems(sampleMenuItems);

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Food Items'), findsNothing);

      expect(find.text('Chicken Fried Rice'), findsOneWidget);
    });
  });

  group('Admin Menu Management - Search and Filtering', () {
    // Test 05
    testWidgets('searches food items by name', (tester) async {
      await pumpMenuScreen(tester);

      await tester.enterText(find.byType(TextField), 'CHICKEN');

      await tester.pumpAndSettle();

      expect(find.text('Chicken Fried Rice'), findsOneWidget);

      expect(find.text('Chicken Kottu'), findsOneWidget);

      expect(find.text('Mango Juice'), findsNothing);

      expect(find.text('2 food items'), findsOneWidget);
    });

    // Test 06
    testWidgets('displays no matching results and resets filters', (
      tester,
    ) async {
      await pumpMenuScreen(tester);

      await tester.enterText(find.byType(TextField), 'XYZ123');

      await tester.pumpAndSettle();

      expect(find.text('No Matching Food Items'), findsOneWidget);

      expect(find.text('0 food items'), findsOneWidget);

      await tester.tap(find.text('Clear Filters'));

      await tester.pumpAndSettle();

      expect(find.text('3 food items'), findsOneWidget);

      expect(find.text('Chicken Fried Rice'), findsOneWidget);

      expect(find.text('Mango Juice'), findsOneWidget);
    });

    // Test 07
    testWidgets('filters food items by selected category', (tester) async {
      await pumpMenuScreen(tester);

      await tester.tap(find.byType(DropdownButton<String>));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Beverages').last);

      await tester.pumpAndSettle();

      expect(find.text('Mango Juice'), findsOneWidget);

      expect(find.text('Chicken Fried Rice'), findsNothing);

      expect(find.text('Chicken Kottu'), findsNothing);

      expect(find.text('1 food item'), findsOneWidget);
    });

    // Test 08
    testWidgets('filters available food items', (tester) async {
      await pumpMenuScreen(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Available'));

      await tester.pumpAndSettle();

      expect(find.text('Chicken Fried Rice'), findsOneWidget);

      expect(find.text('Chicken Kottu'), findsOneWidget);

      expect(find.text('Mango Juice'), findsNothing);

      expect(find.text('2 food items'), findsOneWidget);
    });

    // Test 09
    testWidgets('filters unavailable food items', (tester) async {
      await pumpMenuScreen(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Unavailable'));

      await tester.pumpAndSettle();

      expect(find.text('Mango Juice'), findsOneWidget);

      expect(find.text('Chicken Fried Rice'), findsNothing);

      expect(find.text('Chicken Kottu'), findsNothing);

      expect(find.text('1 food item'), findsOneWidget);

      expect(
        find.widgetWithText(OutlinedButton, 'Mark Available'),
        findsOneWidget,
      );
    });

    // Test 10
    testWidgets('updates the screen when new stream data arrives', (
      tester,
    ) async {
      await pumpMenuScreen(tester);

      expect(find.text('3 food items'), findsOneWidget);

      repository.emitMenuItems([
        ...sampleMenuItems,

        test_data.createTestMenuItem(
          id: 'menu_004',
          name: 'Vegetable Fried Rice',
          price: 650.00,
        ),
      ]);

      await tester.pumpAndSettle();

      expect(find.text('4 food items'), findsOneWidget);

      final newItem = find.text('Vegetable Fried Rice');

      await tester.scrollUntilVisible(
        newItem,
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(newItem, findsOneWidget);

      expect(find.text('LKR 650.00'), findsOneWidget);
    });
  });

  group('Admin Menu Management - Form Navigation', () {
    // Test 11
    testWidgets('opens the add food item form', (tester) async {
      await pumpMenuScreen(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Add Food Item'));

      await tester.pumpAndSettle();

      expect(find.byType(AdminMenuItemFormScreen), findsOneWidget);

      final form = tester.widget<AdminMenuItemFormScreen>(
        find.byType(AdminMenuItemFormScreen),
      );

      expect(form.existingMenuItem, isNull);

      expect(form.restaurant.id, 'restaurant_001');
    });

    // Test 12
    testWidgets('opens the edit form with the selected food item', (
      tester,
    ) async {
      await pumpMenuScreen(tester);

      final editButton = find.widgetWithText(OutlinedButton, 'Edit').first;

      await tester.ensureVisible(editButton);

      await tester.tap(editButton);

      await tester.pumpAndSettle();

      expect(find.byType(AdminMenuItemFormScreen), findsOneWidget);

      final form = tester.widget<AdminMenuItemFormScreen>(
        find.byType(AdminMenuItemFormScreen),
      );

      expect(form.existingMenuItem, isNotNull);

      expect(form.existingMenuItem?.id, 'menu_001');

      expect(form.existingMenuItem?.name, 'Chicken Fried Rice');

      expect(form.existingMenuItem?.price, 850.00);
    });
  });

  group('Admin Menu Management - Price Management', () {
    // Test 13
    testWidgets('updates a food item using a valid price', (tester) async {
      await pumpMenuScreen(tester);

      await openPriceDialog(tester);

      expect(find.text('Update Food Price'), findsOneWidget);

      expect(find.text('Current Price: LKR 850.00'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '900.00');

      await tester.tap(findDialogButton('Update Price'));

      await tester.pumpAndSettle();

      expect(repository.calls, ['updateMenuItemPrice']);

      expect(repository.lastRestaurantId, 'restaurant_001');

      expect(repository.lastMenuItemId, 'menu_001');

      expect(repository.lastPrice, 900.00);

      expect(find.byType(AlertDialog), findsNothing);

      // Simulate updated data arriving from Firestore.
      repository.emitMenuItems([
        test_data.createTestMenuItem(price: 900.00),
        sampleMenuItems[1],
        sampleMenuItems[2],
      ]);

      await tester.pumpAndSettle();

      expect(find.text('LKR 900.00'), findsOneWidget);
    });

    // Test 14
    testWidgets('rejects an invalid negative price', (tester) async {
      await pumpMenuScreen(tester);

      await openPriceDialog(tester);

      await tester.enterText(find.byType(TextFormField), '-500');

      await tester.tap(findDialogButton('Update Price'));

      await tester.pumpAndSettle();

      expect(find.text('Price must be at least LKR 0.01.'), findsOneWidget);

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(repository.calls, isEmpty);
    });

    // Test 15
    testWidgets('cancels a price update without changing data', (tester) async {
      await pumpMenuScreen(tester);

      await openPriceDialog(tester);

      await tester.enterText(find.byType(TextFormField), '1500.00');

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      expect(repository.calls, isEmpty);

      expect(find.text('LKR 850.00'), findsOneWidget);

      expect(find.text('LKR 1500.00'), findsNothing);
    });
  });

  group('Admin Menu Management - Availability', () {
    // Test 16
    testWidgets('marks an available food item as unavailable', (tester) async {
      await pumpMenuScreen(tester);

      await openUnavailableDialog(tester);

      expect(find.text('Mark as Unavailable?'), findsOneWidget);

      await tester.tap(findDialogButton('Mark Unavailable'));

      await tester.pumpAndSettle();

      expect(repository.calls, ['setMenuItemAvailability']);

      expect(repository.lastMenuItemId, 'menu_001');

      expect(repository.lastAvailability, isFalse);

      // Simulate the updated repository stream.
      repository.emitMenuItems([
        test_data.createTestMenuItem(isAvailable: false),
        sampleMenuItems[1],
        sampleMenuItems[2],
      ]);

      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(OutlinedButton, 'Mark Available'),
        findsNWidgets(2),
      );
    });

    // Test 17
    testWidgets('marks an unavailable food item as available', (tester) async {
      await pumpMenuScreen(tester);

      final availableButton = find.widgetWithText(
        OutlinedButton,
        'Mark Available',
      );

      await tester.ensureVisible(availableButton);

      await tester.tap(availableButton);

      await tester.pumpAndSettle();

      expect(find.text('Mark as Available?'), findsOneWidget);

      await tester.tap(findDialogButton('Mark Available'));

      await tester.pumpAndSettle();

      expect(repository.calls, ['setMenuItemAvailability']);

      expect(repository.lastMenuItemId, 'menu_003');

      expect(repository.lastAvailability, isTrue);

      // Simulate the updated availability.
      repository.emitMenuItems([
        sampleMenuItems[0],
        sampleMenuItems[1],

        test_data.createTestMenuItem(
          id: 'menu_003',
          name: 'Mango Juice',
          description: 'Fresh mango drink.',
          category: 'Beverages',
          price: 350.00,
          isAvailable: true,
        ),
      ]);

      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(OutlinedButton, 'Mark Available'),
        findsNothing,
      );

      expect(
        find.widgetWithText(OutlinedButton, 'Mark Unavailable'),
        findsNWidgets(3),
      );
    });

    // Test 18
    testWidgets('cancels an availability change', (tester) async {
      await pumpMenuScreen(tester);

      await openUnavailableDialog(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      expect(repository.calls, isEmpty);

      expect(
        find.widgetWithText(OutlinedButton, 'Mark Unavailable'),
        findsNWidgets(2),
      );
    });
  });

  group('Admin Menu Management - Error Handling', () {
    // Test 19
    testWidgets('displays an error when a price update is denied', (
      tester,
    ) async {
      await pumpMenuScreen(tester);

      repository.operationError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await openPriceDialog(tester);

      await tester.enterText(find.byType(TextFormField), '900.00');

      await tester.tap(findDialogButton('Update Price'));

      await tester.pumpAndSettle();

      expect(
        find.text('You do not have permission to perform this operation.'),
        findsOneWidget,
      );

      expect(find.text('LKR 850.00'), findsOneWidget);

      expect(find.text('LKR 900.00'), findsNothing);

      expect(repository.calls, ['updateMenuItemPrice']);
    });
  });
}
