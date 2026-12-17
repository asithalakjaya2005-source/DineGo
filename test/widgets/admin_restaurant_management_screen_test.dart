import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/views/admin/admin_restaurant_management_screen.dart';

import '../viewmodels/admin_restaurant_viewmodel_test.dart'
    show FakeAdminRestaurantRepository, createTestRestaurant;

void main() {
  late FakeAdminRestaurantRepository fakeRepository;

  late RestaurantModel activeRestaurant;
  late RestaurantModel inactiveRestaurant;

  setUp(() {
    fakeRepository = FakeAdminRestaurantRepository();

    activeRestaurant = createTestRestaurant(
      id: 'restaurant_001',
      name: 'Colombo Kitchen',
      category: 'Sri Lankan',
      address: 'Colombo, Sri Lanka',
      isActive: true,
    );

    inactiveRestaurant = createTestRestaurant(
      id: 'restaurant_002',
      name: 'Spice Garden',
      category: 'Indian',
      address: 'Kandy, Sri Lanka',
      isActive: false,
    );

    addTearDown(fakeRepository.dispose);
  });

  // Build the restaurant management screen.
  Future<void> openScreen(
    WidgetTester tester, {
    bool loadData = true,
    Size screenSize = const Size(1100, 1200),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = screenSize;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminRestaurantManagementScreen(repository: fakeRepository),
      ),
    );

    if (loadData) {
      fakeRepository.restaurantController.add([
        activeRestaurant,
        inactiveRestaurant,
      ]);

      await tester.pumpAndSettle();
    }
  }

  // Find a restaurant card using its name.
  Finder restaurantCard(String name) {
    return find.ancestor(of: find.text(name), matching: find.byType(Card));
  }

  // Find an action button inside a restaurant card.
  Finder restaurantAction(String restaurantName, String action) {
    return find.descendant(
      of: restaurantCard(restaurantName),
      matching: find.widgetWithText(OutlinedButton, action),
    );
  }

  // Scroll to a widget before tapping it.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // Enter text into a restaurant form field.
  Future<void> enterFormField(
    WidgetTester tester,
    int index,
    String value,
  ) async {
    final field = find.byType(TextFormField).at(index);

    await tester.ensureVisible(field);
    await tester.pumpAndSettle();

    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  group('Admin Restaurant - Loading and Display', () {
    // TC01
    testWidgets('Displays a loading indicator initially', (tester) async {
      await openScreen(tester, loadData: false);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(find.text('Manage Restaurants'), findsOneWidget);
    });

    // TC02
    testWidgets('Displays restaurant information and statistics', (
      tester,
    ) async {
      await openScreen(tester);

      expect(find.text('Colombo Kitchen'), findsOneWidget);

      expect(find.text('Spice Garden'), findsOneWidget);

      expect(find.text('2 restaurants'), findsOneWidget);

      expect(
        find.descendant(
          of: find.widgetWithText(Card, 'Total'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      expect(
        find.descendant(
          of: restaurantCard('Colombo Kitchen'),
          matching: find.text('Active'),
        ),
        findsOneWidget,
      );

      expect(
        find.descendant(
          of: restaurantCard('Spice Garden'),
          matching: find.text('Inactive'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Admin Restaurant - Search and Filters', () {
    // TC03
    testWidgets('Search displays matching restaurants', (tester) async {
      await openScreen(tester);

      await tester.enterText(find.byType(TextField), 'Colombo');

      await tester.pumpAndSettle();

      expect(find.text('Colombo Kitchen'), findsOneWidget);

      expect(find.text('Spice Garden'), findsNothing);

      expect(find.text('1 restaurant'), findsOneWidget);
    });

    // TC04
    testWidgets('Active filter displays active restaurants only', (
      tester,
    ) async {
      await openScreen(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Active'));

      await tester.pumpAndSettle();

      expect(find.text('Colombo Kitchen'), findsOneWidget);

      expect(find.text('Spice Garden'), findsNothing);
    });

    // TC05
    testWidgets('Inactive filter displays inactive restaurants only', (
      tester,
    ) async {
      await openScreen(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Inactive'));

      await tester.pumpAndSettle();

      expect(find.text('Colombo Kitchen'), findsNothing);

      expect(find.text('Spice Garden'), findsOneWidget);
    });

    // TC06
    testWidgets('Displays no matching results and clears filters', (
      tester,
    ) async {
      await openScreen(tester);

      await tester.enterText(find.byType(TextField), 'Nonexistent Restaurant');

      await tester.pumpAndSettle();

      expect(find.text('No Matching Restaurants'), findsOneWidget);

      await tester.tap(find.text('Clear Filters'));

      await tester.pumpAndSettle();

      expect(find.text('Colombo Kitchen'), findsOneWidget);

      expect(find.text('Spice Garden'), findsOneWidget);

      final allFilter = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'All'),
      );

      expect(allFilter.selected, isTrue);
    });

    // TC07
    testWidgets('Displays empty state when no restaurants exist', (
      tester,
    ) async {
      await openScreen(tester, loadData: false);

      fakeRepository.restaurantController.add([]);

      await tester.pumpAndSettle();

      expect(find.text('No Restaurants Available'), findsOneWidget);

      expect(find.text('0 restaurants'), findsOneWidget);
    });
  });

  group('Admin Restaurant - Error Handling', () {
    // TC08
    testWidgets('Displays loading error and retries successfully', (
      tester,
    ) async {
      await openScreen(tester, loadData: false);

      fakeRepository.restaurantController.addError(
        StateError('Database loading failed'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Restaurants'), findsOneWidget);

      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Try Again'));

      await tester.pump();

      expect(fakeRepository.watchCount, 2);

      fakeRepository.restaurantController.add([
        activeRestaurant,
        inactiveRestaurant,
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Colombo Kitchen'), findsOneWidget);

      expect(find.text('Unable to Load Restaurants'), findsNothing);
    });
  });

  group('Admin Restaurant - Add and Edit Forms', () {
    // TC09
    testWidgets('Opens add restaurant form and cancels', (tester) async {
      await openScreen(tester);

      await tester.tap(find.text('Add Restaurant'));

      await tester.pumpAndSettle();

      expect(find.text('Create a New Restaurant'), findsOneWidget);

      expect(find.byType(TextFormField), findsNWidgets(11));

      await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Cancel'));

      expect(find.text('Manage Restaurants'), findsOneWidget);

      expect(fakeRepository.createdRestaurants, isEmpty);
    });

    // TC10
    testWidgets('Rejects empty required form fields', (tester) async {
      await openScreen(tester);

      await tester.tap(find.text('Add Restaurant'));

      await tester.pumpAndSettle();

      await tapVisible(tester, find.text('Save Restaurant'));

      expect(find.text('Restaurant name is required.'), findsOneWidget);

      expect(find.text('Description is required.'), findsOneWidget);

      expect(find.text('Category is required.'), findsOneWidget);

      expect(find.text('Address is required.'), findsOneWidget);

      expect(find.text('latitude is required.'), findsOneWidget);

      expect(find.text('longitude is required.'), findsOneWidget);

      expect(fakeRepository.createdRestaurants, isEmpty);
    });

    // TC11
    testWidgets('Opens edit form with existing restaurant details', (
      tester,
    ) async {
      await openScreen(tester);

      await tapVisible(tester, restaurantAction('Colombo Kitchen', 'Edit'));

      expect(find.text('Edit Restaurant'), findsOneWidget);

      expect(find.text('Update Restaurant Information'), findsOneWidget);

      final fields = find.byType(TextFormField);

      expect(
        tester.widget<TextFormField>(fields.at(0)).controller?.text,
        'Colombo Kitchen',
      );

      expect(
        tester.widget<TextFormField>(fields.at(2)).controller?.text,
        'Sri Lankan',
      );

      expect(
        tester.widget<TextFormField>(fields.at(4)).controller?.text,
        'Colombo, Sri Lanka',
      );

      expect(find.text('Update Restaurant'), findsOneWidget);
    });

    // TC12
    testWidgets('Submits valid restaurant creation data', (tester) async {
      await openScreen(tester);

      await tester.tap(find.text('Add Restaurant'));

      await tester.pumpAndSettle();

      await enterFormField(tester, 0, 'New DineGo Restaurant');

      await enterFormField(
        tester,
        1,
        'A restaurant created during widget testing.',
      );

      await enterFormField(tester, 2, 'Sri Lankan');

      await enterFormField(tester, 4, 'Colombo, Sri Lanka');

      await enterFormField(tester, 5, '6.9271');

      await enterFormField(tester, 6, '79.8612');

      await tapVisible(tester, find.text('Save Restaurant'));

      expect(fakeRepository.createdRestaurants.length, 1);

      final restaurant = fakeRepository.createdRestaurants.first;

      expect(restaurant.name, 'New DineGo Restaurant');

      expect(restaurant.latitude, 6.9271);
      expect(restaurant.longitude, 79.8612);
      expect(restaurant.isActive, isTrue);

      expect(find.text('Manage Restaurants'), findsOneWidget);

      expect(find.text('Restaurant added successfully.'), findsOneWidget);
    });
  });

  group('Admin Restaurant - Activation Operations', () {
    // TC13
    testWidgets('Cancels restaurant deactivation', (tester) async {
      await openScreen(tester);

      await tapVisible(
        tester,
        restaurantAction('Colombo Kitchen', 'Deactivate'),
      );

      expect(find.text('Deactivate Restaurant'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));

      await tester.pumpAndSettle();

      expect(fakeRepository.statusUpdateCount, 0);

      expect(find.text('Deactivate Restaurant'), findsNothing);
    });

    // TC14
    testWidgets('Confirms restaurant deactivation', (tester) async {
      await openScreen(tester);

      await tapVisible(
        tester,
        restaurantAction('Colombo Kitchen', 'Deactivate'),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));

      await tester.pumpAndSettle();

      expect(fakeRepository.statusRestaurantId, 'restaurant_001');

      expect(fakeRepository.updatedActiveStatus, isFalse);

      expect(fakeRepository.statusUpdateCount, 1);

      expect(find.text('Restaurant deactivated successfully.'), findsOneWidget);
    });

    // TC15
    testWidgets('Confirms restaurant reactivation', (tester) async {
      await openScreen(tester);

      await tapVisible(tester, restaurantAction('Spice Garden', 'Reactivate'));

      expect(find.text('Reactivate Restaurant'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Reactivate'));

      await tester.pumpAndSettle();

      expect(fakeRepository.statusRestaurantId, 'restaurant_002');

      expect(fakeRepository.updatedActiveStatus, isTrue);

      expect(fakeRepository.statusUpdateCount, 1);

      expect(find.text('Restaurant reactivated successfully.'), findsOneWidget);
    });

    // TC16
    testWidgets('Displays an error when status update fails', (tester) async {
      await openScreen(tester);

      fakeRepository.operationError = StateError(
        'Unable to update restaurant.',
      );

      await tapVisible(
        tester,
        restaurantAction('Colombo Kitchen', 'Deactivate'),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));

      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );

      expect(fakeRepository.statusUpdateCount, 0);
    });
  });

  group('Admin Restaurant - Responsive Layout', () {
    // TC17
    testWidgets('Displays management screen without mobile overflow', (
      tester,
    ) async {
      await openScreen(tester, screenSize: const Size(390, 844));

      expect(find.text('Manage Restaurants'), findsOneWidget);

      expect(find.byType(TextField), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
