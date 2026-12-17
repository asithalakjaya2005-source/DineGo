import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/views/restaurants/restaurant_delivery_methods_screen.dart';
import 'package:dine_go/widgets/delivery_method_card.dart';

import '../viewmodels/delivery_method_viewmodel_test.dart'
    show
        FakeCustomerDeliveryMethodRepository,
        createCustomerViewModelDeliveryMethod;

// Create restaurant data for widget testing.
RestaurantModel createCustomerDeliveryTestRestaurant({bool isActive = true}) {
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
    isActive: isActive,
    openingTime: '08:00',
    closingTime: '22:00',
  );
}

void main() {
  late FakeCustomerDeliveryMethodRepository repository;

  late DeliveryMethodModel standardDelivery;

  late DeliveryMethodModel takeaway;

  late DeliveryMethodModel expressDelivery;

  setUp(() {
    repository = FakeCustomerDeliveryMethodRepository();

    standardDelivery = createCustomerViewModelDeliveryMethod();

    takeaway = createCustomerViewModelDeliveryMethod(
      id: 'delivery_002',
      name: 'Takeaway',
      description: 'Collect food directly from the restaurant.',
      deliveryFee: 0,
      estimatedTime: '15-20 minutes',
      contactNumber: '',
      orderUrl: '',
    );

    expressDelivery = createCustomerViewModelDeliveryMethod(
      id: 'delivery_003',
      name: 'Express Delivery',
      deliveryFee: 500,
      estimatedTime: '10-20 minutes',
      isAvailable: false,
    );
  });

  tearDown(() async {
    await repository.dispose();
  });

  // Configure a large viewport for widget testing.
  void configureViewport(WidgetTester tester) {
    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = const Size(1200, 1800);

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);
  }

  // Build an individual delivery method card.
  Future<void> pumpDeliveryCard(
    WidgetTester tester,
    DeliveryMethodModel method, {
    ValueChanged<String>? onCall,
    ValueChanged<String>? onOrder,
  }) async {
    configureViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 500,
                child: DeliveryMethodCard(
                  deliveryMethod: method,
                  onCall: onCall,
                  onOrder: onOrder,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // Build the customer delivery methods screen.
  Future<void> pumpScreen(
    WidgetTester tester, {
    bool isActive = true,
    Future<bool> Function(Uri)? linkLauncher,
  }) async {
    configureViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: RestaurantDeliveryMethodsScreen(
          restaurant: createCustomerDeliveryTestRestaurant(isActive: isActive),
          repository: repository,
          linkLauncher: linkLauncher,
        ),
      ),
    );

    await tester.pump();
  }

  // Load delivery methods using the fake repository.
  Future<void> loadMethods(
    WidgetTester tester,
    List<DeliveryMethodModel> methods, {
    bool isActive = true,
    Future<bool> Function(Uri)? linkLauncher,
  }) async {
    await pumpScreen(tester, isActive: isActive, linkLauncher: linkLauncher);

    repository.emitMethods(methods);

    await tester.pumpAndSettle();
  }

  // Tap an action using its visible label.
  Future<void> tapAction(WidgetTester tester, String label) async {
    final finder = find.text(label);

    expect(finder, findsWidgets);

    await tester.ensureVisible(finder.first);

    await tester.tap(finder.first);

    await tester.pumpAndSettle();
  }

  group('DeliveryMethodCard - Widget Rendering', () {
    testWidgets('displays valid paid delivery method information', (
      tester,
    ) async {
      await pumpDeliveryCard(
        tester,
        standardDelivery,
        onCall: (_) {},
        onOrder: (_) {},
      );

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('Available'), findsWidgets);

      expect(find.text('Fast and reliable food delivery.'), findsOneWidget);

      expect(find.text('LKR 350.50'), findsOneWidget);

      expect(find.text('25-35 minutes'), findsWidgets);

      expect(find.text('Call Restaurant'), findsOneWidget);

      expect(find.text('Order Online'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('displays a free delivery method correctly', (tester) async {
      await pumpDeliveryCard(tester, takeaway);

      expect(find.text('Takeaway'), findsOneWidget);

      expect(find.text('Free'), findsOneWidget);

      expect(find.text('No additional delivery fee'), findsOneWidget);

      expect(find.text('15-20 minutes'), findsWidgets);
    });

    testWidgets('hides missing optional contact and ordering fields', (
      tester,
    ) async {
      final method = takeaway.copyWith(estimatedTime: '');

      await pumpDeliveryCard(tester, method, onCall: (_) {}, onOrder: (_) {});

      expect(find.text('Takeaway'), findsOneWidget);

      expect(find.text('Call Restaurant'), findsNothing);

      expect(find.text('Order Online'), findsNothing);

      expect(find.text('Contact Number'), findsNothing);

      expect(find.text('Estimated Time'), findsNothing);
    });

    testWidgets('does not render unavailable delivery methods', (tester) async {
      await pumpDeliveryCard(
        tester,
        expressDelivery,
        onCall: (_) {},
        onOrder: (_) {},
      );

      expect(find.text('Express Delivery'), findsNothing);

      expect(find.text('Call Restaurant'), findsNothing);

      expect(find.text('Order Online'), findsNothing);
    });

    testWidgets('does not render delivery methods with invalid details', (
      tester,
    ) async {
      await pumpDeliveryCard(
        tester,
        standardDelivery.copyWith(deliveryFee: -100),
        onCall: (_) {},
        onOrder: (_) {},
      );

      expect(find.text('Standard Home Delivery'), findsNothing);

      expect(find.text('Call Restaurant'), findsNothing);

      expect(find.text('Order Online'), findsNothing);
    });

    testWidgets('passes the correct contact number to the callback', (
      tester,
    ) async {
      String? selectedNumber;

      await pumpDeliveryCard(
        tester,
        standardDelivery,
        onCall: (number) {
          selectedNumber = number;
        },
      );

      await tapAction(tester, 'Call Restaurant');

      expect(selectedNumber, '0712345678');
    });

    testWidgets('passes the correct ordering URL to the callback', (
      tester,
    ) async {
      String? selectedUrl;

      await pumpDeliveryCard(
        tester,
        standardDelivery,
        onOrder: (url) {
          selectedUrl = url;
        },
      );

      await tapAction(tester, 'Order Online');

      expect(selectedUrl, 'https://example.com/delivery');
    });

    testWidgets('hides action buttons when callbacks are not provided', (
      tester,
    ) async {
      await pumpDeliveryCard(tester, standardDelivery);

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('Call Restaurant'), findsNothing);

      expect(find.text('Order Online'), findsNothing);
    });
  });

  group('RestaurantDeliveryMethodsScreen - Screen States', () {
    testWidgets('displays loading indicator while loading delivery methods', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.byType(CircularProgressIndicator), findsWidgets);

      expect(find.text('Loading delivery methods...'), findsOneWidget);

      expect(repository.watchCalls, 1);

      expect(repository.lastRestaurantId, 'restaurant_001');

      repository.emitMethods([]);

      await tester.pumpAndSettle();
    });

    testWidgets('displays empty state when no available methods exist', (
      tester,
    ) async {
      await loadMethods(tester, []);

      expect(find.text('Delivery Methods'), findsOneWidget);

      expect(find.text('DineGo Test Restaurant'), findsOneWidget);

      expect(find.text('No Delivery Methods Available'), findsOneWidget);

      expect(find.byType(DeliveryMethodCard), findsNothing);

      expect(find.text('Free Options Available'), findsNothing);
    });

    testWidgets('displays an error state when loading fails', (tester) async {
      await pumpScreen(tester);

      repository.emitError(StateError('Database connection failed.'));

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Delivery Methods'), findsOneWidget);

      expect(find.text('Try Again'), findsOneWidget);

      expect(find.byType(DeliveryMethodCard), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('recovers from a loading error using Try Again', (
      tester,
    ) async {
      await pumpScreen(tester);

      repository.emitError(StateError('Database connection failed.'));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Try Again'));

      await tester.pump();

      expect(repository.watchCalls, 2);

      repository.emitMethods([standardDelivery]);

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Delivery Methods'), findsNothing);

      expect(find.text('Standard Home Delivery'), findsOneWidget);
    });

    testWidgets('refreshes the delivery methods subscription', (tester) async {
      await loadMethods(tester, [standardDelivery]);

      final refreshButton = find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Refresh'),
      );

      expect(refreshButton, findsOneWidget);

      await tester.tap(refreshButton);

      await tester.pump();

      expect(repository.watchCalls, 2);

      repository.emitMethods([standardDelivery, takeaway]);

      await tester.pumpAndSettle();

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('Takeaway'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  group('RestaurantDeliveryMethodsScreen - Data Display', () {
    testWidgets('displays available methods and free delivery statistics', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      expect(find.text('Available Methods'), findsOneWidget);

      expect(find.text('Free Methods'), findsOneWidget);

      expect(find.text('2'), findsOneWidget);

      expect(find.text('1'), findsOneWidget);

      expect(find.text('2 options available'), findsOneWidget);

      expect(find.text('Free Options Available'), findsOneWidget);

      expect(find.text('LKR 350.50'), findsOneWidget);

      expect(find.text('Free'), findsOneWidget);

      expect(find.byType(DeliveryMethodCard), findsNWidgets(2));
    });

    testWidgets('hides the free delivery notice when no free methods exist', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery]);

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('1 option available'), findsOneWidget);

      expect(find.text('Free Options Available'), findsNothing);

      expect(find.byType(DeliveryMethodCard), findsOneWidget);
    });

    testWidgets('excludes unavailable invalid and other restaurant methods', (
      tester,
    ) async {
      await loadMethods(tester, [
        standardDelivery,
        takeaway,
        expressDelivery,
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_004',
          restaurantId: 'restaurant_002',
          name: 'Other Restaurant Delivery',
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_005',
          name: 'Invalid Delivery',
          deliveryFee: -100,
        ),
      ]);

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('Takeaway'), findsOneWidget);

      expect(find.text('Express Delivery'), findsNothing);

      expect(find.text('Other Restaurant Delivery'), findsNothing);

      expect(find.text('Invalid Delivery'), findsNothing);

      expect(find.byType(DeliveryMethodCard), findsNWidgets(2));
    });

    testWidgets('updates delivery fee and estimated time in real time', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      repository.emitMethods([
        standardDelivery.copyWith(
          deliveryFee: 400,
          estimatedTime: '20-30 minutes',
        ),
        takeaway,
      ]);

      await tester.pumpAndSettle();

      expect(find.text('LKR 400.00'), findsOneWidget);

      expect(find.text('20-30 minutes'), findsWidgets);

      expect(find.text('LKR 350.50'), findsNothing);

      expect(repository.watchCalls, 1);
    });

    testWidgets('updates displayed methods after disable and enable events', (
      tester,
    ) async {
      await loadMethods(tester, [standardDelivery, takeaway]);

      repository.emitMethods([
        standardDelivery.copyWith(isAvailable: false),
        takeaway,
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Standard Home Delivery'), findsNothing);

      expect(find.text('Takeaway'), findsOneWidget);

      expect(find.text('1 option available'), findsOneWidget);

      repository.emitMethods([
        standardDelivery.copyWith(isAvailable: true),
        takeaway,
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Standard Home Delivery'), findsOneWidget);

      expect(find.text('2 options available'), findsOneWidget);

      expect(find.byType(DeliveryMethodCard), findsNWidgets(2));

      expect(repository.watchCalls, 1);
    });
  });

  group('RestaurantDeliveryMethodsScreen - External Actions', () {
    testWidgets('passes correct phone and website URIs to the launcher', (
      tester,
    ) async {
      final launchedUris = <Uri>[];

      await loadMethods(
        tester,
        [standardDelivery, takeaway],
        linkLauncher: (uri) async {
          launchedUris.add(uri);

          return true;
        },
      );

      await tapAction(tester, 'Call Restaurant');

      expect(launchedUris.length, 1);

      expect(launchedUris.first, Uri(scheme: 'tel', path: '0712345678'));

      await tapAction(tester, 'Order Online');

      expect(launchedUris.length, 2);

      expect(launchedUris.last, Uri.parse('https://example.com/delivery'));

      expect(tester.takeException(), isNull);
    });

    testWidgets('handles unsuccessful and throwing external link launchers', (
      tester,
    ) async {
      await loadMethods(
        tester,
        [standardDelivery],
        linkLauncher: (uri) async {
          if (uri.scheme == 'tel') {
            return false;
          }

          throw StateError('Unable to launch website.');
        },
      );

      await tapAction(tester, 'Call Restaurant');

      expect(
        find.text(
          'Unable to open the phone dialer. '
          'Please use the displayed contact number.',
        ),
        findsOneWidget,
      );

      // Allow the first SnackBar to disappear.
      await tester.pump(const Duration(seconds: 5));

      await tester.pumpAndSettle();

      await tapAction(tester, 'Order Online');

      expect(
        find.text(
          'Unable to open the ordering website. '
          'Please try again.',
        ),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('RestaurantDeliveryMethodsScreen - Restaurant Availability', () {
    testWidgets(
      'does not display delivery methods for an inactive restaurant',
      (tester) async {
        await loadMethods(tester, [
          standardDelivery,
          takeaway,
        ], isActive: false);

        expect(find.text('Restaurant Currently Unavailable'), findsOneWidget);

        expect(find.text('Standard Home Delivery'), findsNothing);

        expect(find.text('Takeaway'), findsNothing);

        expect(find.text('Call Restaurant'), findsNothing);

        expect(find.text('Order Online'), findsNothing);

        expect(find.byType(DeliveryMethodCard), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
