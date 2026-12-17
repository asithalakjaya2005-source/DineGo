import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/views/admin/admin_delivery_method_management_screen.dart';

import '../viewmodels/admin_delivery_method_viewmodel_test.dart'
    show FakeAdminDeliveryMethodRepository, createAdminViewModelDeliveryMethod;

// Create restaurant test data.
RestaurantModel createDeliveryTestRestaurant() {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'DineGo Test Restaurant',
    description: 'Restaurant used for automated testing.',
    category: 'Sri Lankan',
    address: 'Colombo, Sri Lanka',
    latitude: 6.9271,
    longitude: 79.8612,
    rating: 0,
    reviewCount: 0,
    imageUrl: '',
    isActive: true,
    openingTime: '08:00',
    closingTime: '22:00',
  );
}

void main() {
  late FakeAdminDeliveryMethodRepository repository;

  late DeliveryMethodModel standardDelivery;

  late DeliveryMethodModel takeaway;

  setUp(() {
    repository = FakeAdminDeliveryMethodRepository();

    standardDelivery = createAdminViewModelDeliveryMethod();

    takeaway = createAdminViewModelDeliveryMethod(
      id: 'delivery_002',
      name: 'Takeaway',
      description: 'Collect food from the restaurant.',
      deliveryFee: 0,
      estimatedTime: '15-20 minutes',
      contactNumber: '',
      orderUrl: '',
    );
  });

  tearDown(() async {
    await repository.dispose();
  });

  // Locate buttons using their visible labels.
  Finder findAction(String label, {Finder? within}) {
    final textFinder = within == null
        ? find.text(label)
        : find.descendant(of: within, matching: find.text(label));

    return find.ancestor(
      of: textFinder,
      matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    );
  }

  // Tap a button and wait for UI updates.
  Future<void> tapAction(
    WidgetTester tester,
    String label, {
    Finder? within,
  }) async {
    final finder = findAction(label, within: within);

    expect(finder, findsWidgets);

    await tester.ensureVisible(finder.first);
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  // Build the management screen using the fake repository.
  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = const Size(1200, 1800);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminDeliveryMethodManagementScreen(
          restaurant: createDeliveryTestRestaurant(),
          repository: repository,
        ),
      ),
    );

    await tester.pump();
  }

  // Load delivery method records.
  Future<void> loadMethods(
    WidgetTester tester,
    List<DeliveryMethodModel> methods,
  ) async {
    await pumpScreen(tester);

    repository.emitMethods(methods);

    await tester.pumpAndSettle();
  }

  // Find a form input field by its position.
  Finder formField(int index) {
    return find.byType(TextFormField).at(index);
  }

  // Find a text field inside the current confirmation dialog.
  Finder dialogField() {
    return find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
  }

  group('Admin Delivery Methods - Screen States', () {
    testWidgets('displays loading indicator while loading methods', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.byType(CircularProgressIndicator), findsWidgets);

      expect(repository.watchCalls, 1);

      repository.emitMethods([]);

      await tester.pumpAndSettle();
    });

    testWidgets('displays empty state when no methods exist', (tester) async {
      await loadMethods(tester, []);

      expect(find.text('Manage Delivery Methods'), findsOneWidget);

      expect(find.text('DineGo Test Restaurant'), findsWidgets);

      expect(find.text('No Delivery Methods Yet'), findsOneWidget);

      expect(findAction('Add Delivery Method'), findsWidgets);
    });

    testWidgets('displays an error state when loading fails', (tester) async {
      await pumpScreen(tester);

      repository.emitError(StateError('Database connection failed.'));

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Delivery Methods'), findsOneWidget);

      expect(findAction('Try Again'), findsWidgets);
    });

    testWidgets('recovers from an error using Try Again', (tester) async {
      await pumpScreen(tester);

      repository.emitError(StateError('Database connection failed.'));

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Delivery Methods'), findsOneWidget);

      await tester.tap(findAction('Try Again').first);

      await tester.pump();

      expect(repository.watchCalls, 2);

      repository.emitMethods([standardDelivery]);

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Delivery Methods'), findsNothing);

      expect(find.text('Standard Home Delivery'), findsWidgets);
    });

    testWidgets('displays delivery methods and their correct fees', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      expect(find.text('Standard Home Delivery'), findsWidgets);

      expect(find.text('Takeaway'), findsWidgets);

      expect(find.text('LKR 350.50'), findsWidgets);

      expect(find.text('Free'), findsWidgets);

      expect(find.text('Total Methods'), findsOneWidget);

      expect(find.text('Free Methods'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  group('Admin Delivery Methods - Search and Refresh', () {
    testWidgets('searches delivery methods by name', (tester) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      await tester.enterText(find.byType(TextField).first, 'Takeaway');

      await tester.pumpAndSettle();

      expect(find.text('Takeaway'), findsWidgets);

      expect(find.text('Standard Home Delivery'), findsNothing);
    });

    testWidgets('displays no matching results and resets filters', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      await tester.enterText(find.byType(TextField).first, 'XYZ123');

      await tester.pumpAndSettle();

      expect(find.text('No Matching Delivery Methods'), findsOneWidget);

      await tapAction(tester, 'Reset Filters');

      expect(find.text('No Matching Delivery Methods'), findsNothing);

      expect(find.text('Standard Home Delivery'), findsWidgets);

      expect(find.text('Takeaway'), findsWidgets);
    });

    testWidgets('clears the search and restores delivery methods', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      await tester.enterText(find.byType(TextField).first, 'Standard');

      await tester.pumpAndSettle();

      expect(find.text('Takeaway'), findsNothing);

      await tester.tap(find.byTooltip('Clear Search'));

      await tester.pumpAndSettle();

      expect(find.text('Standard Home Delivery'), findsWidgets);

      expect(find.text('Takeaway'), findsWidgets);
    });

    testWidgets('refreshes the delivery methods subscription', (tester) async {
      await loadMethods(tester, [standardDelivery]);

      final refreshButton = find.descendant(
        of: find.byType(AppBar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is IconButton &&
              ((widget.tooltip ?? '').toLowerCase().contains('refresh') ||
                  (widget.icon is Icon &&
                      ((widget.icon as Icon).icon == Icons.refresh_rounded ||
                          (widget.icon as Icon).icon == Icons.refresh))),
        ),
      );

      expect(refreshButton, findsOneWidget);

      await tester.tap(refreshButton);

      await tester.pump();

      expect(repository.watchCalls, 2);

      repository.emitMethods([standardDelivery, takeaway]);

      await tester.pumpAndSettle();

      expect(find.text('Takeaway'), findsWidgets);

      expect(tester.takeException(), isNull);
    });
  });

  group('Admin Delivery Methods - Add and Edit Form', () {
    testWidgets('opens the add delivery method form and cancels', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Add Delivery Method');

      expect(find.byType(TextFormField), findsWidgets);

      expect(find.text('Basic Information'), findsOneWidget);

      expect(find.text('Delivery Information'), findsOneWidget);

      await tapAction(tester, 'Cancel');

      expect(find.text('Manage Delivery Methods'), findsOneWidget);

      expect(repository.createCalls, 0);
    });

    testWidgets('prevents submission when required fields are empty', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Add Delivery Method');

      await tapAction(tester, 'Add Delivery Method');

      expect(repository.createCalls, 0);

      expect(find.byType(TextFormField), findsWidgets);

      expect(find.text('Basic Information'), findsOneWidget);

      expect(
        tester.state<FormFieldState<String>>(formField(0)).hasError,
        isTrue,
      );

      expect(
        tester.state<FormFieldState<String>>(formField(1)).hasError,
        isTrue,
      );

      expect(
        tester.state<FormFieldState<String>>(formField(2)).hasError,
        isTrue,
      );
    });

    testWidgets('creates a valid delivery method through the form', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Add Delivery Method');

      await tester.enterText(formField(0), 'Express Delivery');

      await tester.enterText(
        formField(1),
        'Fast delivery for customer orders.',
      );

      await tester.enterText(formField(2), '500.00');

      await tester.enterText(formField(3), '10-20 minutes');

      await tapAction(tester, 'Add Delivery Method');

      expect(repository.createCalls, 1);

      final created = repository.lastCreatedMethod!;

      expect(created.name, 'Express Delivery');
      expect(created.deliveryFee, 500);
      expect(created.restaurantId, 'restaurant_001');
      expect(created.estimatedTime, '10-20 minutes');
      expect(created.isAvailable, isTrue);

      expect(find.text('Manage Delivery Methods'), findsOneWidget);

      repository.emitMethods([
        standardDelivery,
        createAdminViewModelDeliveryMethod(
          id: 'generated_delivery_001',
          name: 'Express Delivery',
          description: 'Fast delivery for customer orders.',
          deliveryFee: 500,
          estimatedTime: '10-20 minutes',
          contactNumber: '',
          orderUrl: '',
        ),
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Express Delivery'), findsWidgets);
    });

    testWidgets('loads existing information and saves edited details', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Edit');

      final nameField = tester.widget<TextField>(find.byType(TextField).first);

      expect(nameField.controller!.text, 'Standard Home Delivery');

      await tester.enterText(formField(0), 'Premium Home Delivery');

      await tester.enterText(formField(3), '20-30 minutes');

      await tapAction(tester, 'Save Changes');

      expect(repository.updateCalls, 1);

      final updated = repository.lastUpdatedMethod!;

      expect(updated.id, standardDelivery.id);
      expect(updated.name, 'Premium Home Delivery');
      expect(updated.estimatedTime, '20-30 minutes');
      expect(updated.deliveryFee, 350.50);

      expect(updated.isAvailable, standardDelivery.isAvailable);

      expect(find.text('Manage Delivery Methods'), findsOneWidget);

      repository.emitMethods([updated]);

      await tester.pumpAndSettle();

      expect(find.text('Premium Home Delivery'), findsWidgets);
    });
  });

  group('Admin Delivery Methods - Delivery Fee Dialog', () {
    testWidgets('updates a valid delivery fee successfully', (tester) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Update Fee');

      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.enterText(dialogField(), '400.50');

      await tapAction(tester, 'Update Fee', within: find.byType(AlertDialog));

      expect(repository.feeUpdateCalls, 1);

      expect(repository.lastDeliveryMethodId, standardDelivery.id);

      expect(repository.lastRestaurantId, 'restaurant_001');

      expect(repository.lastDeliveryFee, 400.50);

      expect(repository.updateCalls, 0);

      expect(find.byType(AlertDialog), findsNothing);

      repository.emitMethods([standardDelivery.copyWith(deliveryFee: 400.50)]);

      await tester.pumpAndSettle();

      expect(find.text('LKR 400.50'), findsWidgets);
    });

    testWidgets('rejects invalid negative delivery fees', (tester) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Update Fee');

      await tester.enterText(dialogField(), '-100');

      await tapAction(tester, 'Update Fee', within: find.byType(AlertDialog));

      expect(repository.feeUpdateCalls, 0);

      expect(find.byType(AlertDialog), findsOneWidget);

      await tapAction(tester, 'Cancel', within: find.byType(AlertDialog));

      expect(find.text('LKR 350.50'), findsWidgets);
    });
  });

  group('Admin Delivery Methods - Availability Management', () {
    testWidgets('disables an available delivery method', (tester) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Disable');

      expect(find.text('Disable Delivery Method?'), findsOneWidget);

      await tapAction(tester, 'Disable', within: find.byType(AlertDialog));

      expect(repository.availabilityCalls, 1);

      expect(repository.lastAvailability, isFalse);

      expect(repository.lastDeliveryMethodId, standardDelivery.id);

      repository.emitMethods([standardDelivery.copyWith(isAvailable: false)]);

      await tester.pumpAndSettle();

      expect(findAction('Enable'), findsWidgets);

      expect(findAction('Disable'), findsNothing);
    });

    testWidgets('enables an unavailable delivery method', (tester) async {
      await loadMethods(tester, [
        standardDelivery.copyWith(isAvailable: false),
      ]);

      await tapAction(tester, 'Enable');

      expect(find.text('Enable Delivery Method?'), findsOneWidget);

      await tapAction(tester, 'Enable', within: find.byType(AlertDialog));

      expect(repository.availabilityCalls, 1);

      expect(repository.lastAvailability, isTrue);

      expect(repository.lastDeliveryMethodId, standardDelivery.id);

      repository.emitMethods([standardDelivery.copyWith(isAvailable: true)]);

      await tester.pumpAndSettle();

      expect(findAction('Disable'), findsWidgets);

      expect(findAction('Enable'), findsNothing);
    });

    testWidgets('cancels an availability change without updating data', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      await tapAction(tester, 'Disable');

      expect(find.byType(AlertDialog), findsOneWidget);

      await tapAction(tester, 'Cancel', within: find.byType(AlertDialog));

      expect(repository.availabilityCalls, 0);

      expect(find.byType(AlertDialog), findsNothing);

      expect(findAction('Disable'), findsWidgets);

      expect(find.text('Standard Home Delivery'), findsWidgets);

      expect(tester.takeException(), isNull);
    });
  });
}
