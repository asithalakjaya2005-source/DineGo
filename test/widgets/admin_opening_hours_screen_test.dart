import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/views/admin/admin_opening_hours_screen.dart';

import '../viewmodels/admin_opening_hours_viewmodel_test.dart'
    show FakeAdminOpeningHoursRepository, createOpeningHoursRestaurant;

// Find a FilledButton using its text label.
Finder findFilledButton(String label) {
  return find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((widget) => widget is FilledButton),
  );
}

// Check whether the Save Opening Hours button is enabled.
bool isSaveButtonEnabled(WidgetTester tester) {
  final button = tester.widget<FilledButton>(
    findFilledButton('Save Opening Hours'),
  );

  return button.onPressed != null;
}

// Tap a visible widget using its text.
Future<void> tapText(WidgetTester tester, String label) async {
  final target = find.text(label);

  expect(target, findsOneWidget);

  await tester.ensureVisible(target);

  await tester.tap(target);

  await tester.pumpAndSettle();
}

// Open the required time picker.
Future<void> openTimePicker(WidgetTester tester, String label) async {
  final field = find
      .ancestor(of: find.text(label), matching: find.byType(InkWell))
      .first;

  expect(field, findsOneWidget);

  await tester.ensureVisible(field);

  await tester.tap(field);

  await tester.pumpAndSettle();

  expect(find.byType(TimePickerDialog), findsOneWidget);
}

// Select a specific time using the time picker's input mode.
Future<void> selectTime(
  WidgetTester tester, {
  required String label,
  required int hour,
  required int minute,
  required bool isPm,
}) async {
  await openTimePicker(tester, label);

  final dialog = find.byType(TimePickerDialog);

  final localizations = MaterialLocalizations.of(tester.element(dialog));

  final inputModeButton = find.byTooltip(
    localizations.inputTimeModeButtonLabel,
  );

  if (inputModeButton.evaluate().isNotEmpty) {
    await tester.tap(inputModeButton);

    await tester.pumpAndSettle();
  }

  final inputFields = find.descendant(
    of: dialog,
    matching: find.byType(TextField),
  );

  expect(inputFields, findsNWidgets(2));

  await tester.enterText(inputFields.at(0), hour.toString());

  await tester.enterText(inputFields.at(1), minute.toString().padLeft(2, '0'));

  final period = find.descendant(
    of: dialog,
    matching: find.text(
      isPm
          ? localizations.postMeridiemAbbreviation
          : localizations.anteMeridiemAbbreviation,
    ),
  );

  expect(period, findsOneWidget);

  await tester.tap(period);

  await tester.pumpAndSettle();

  final confirmButton = find.descendant(
    of: dialog,
    matching: find.text(localizations.okButtonLabel),
  );

  await tester.tap(confirmButton);

  await tester.pumpAndSettle();

  expect(find.byType(TimePickerDialog), findsNothing);
}

// Launch the Opening Hours Management Screen.
Future<void> launchScreen(
  WidgetTester tester,
  FakeAdminOpeningHoursRepository repository, {
  RestaurantModel? restaurant,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('en', 'US'),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
      home: AdminOpeningHoursScreen(
        restaurant: restaurant ?? createOpeningHoursRestaurant(),
        repository: repository,
      ),
    ),
  );

  await tester.pump();
}

// Simulate a restaurant update from Firestore.
Future<void> emitRestaurant(
  WidgetTester tester,
  FakeAdminOpeningHoursRepository repository, {
  RestaurantModel? restaurant,
}) async {
  repository.emitRestaurants([restaurant ?? createOpeningHoursRestaurant()]);

  await tester.pump();

  await tester.pumpAndSettle();
}

// Create the screen and clean up its timer and stream.
void screenTest(
  String description,
  Future<void> Function(
    WidgetTester tester,
    FakeAdminOpeningHoursRepository repository,
  )
  callback,
) {
  testWidgets(description, (tester) async {
    final repository = FakeAdminOpeningHoursRepository();

    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = const Size(390, 844);

    try {
      await launchScreen(tester, repository);

      await callback(tester, repository);
    } finally {
      // Removing the screen also disposes its periodic timer.
      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pump();

      await repository.dispose();

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }
  });
}

void main() {
  group('Admin Opening Hours Screen - Loading and Display', () {
    // TC-AOH-W01: Initial loading state.
    screenTest('Displays a loading indicator while loading restaurant data', (
      tester,
      repository,
    ) async {
      expect(find.text('Manage Opening Hours'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(repository.watchCount, 1);

      expect(find.text('Save Opening Hours'), findsNothing);
    });

    // TC-AOH-W02: Display restaurant opening hours.
    screenTest('Displays the selected restaurant and saved opening hours', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      expect(find.text('DineGo Test Restaurant'), findsOneWidget);

      expect(find.text('Current Opening Hours'), findsOneWidget);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);

      expect(find.text('Edit Opening Hours'), findsOneWidget);

      expect(find.text('Opening Time'), findsOneWidget);

      expect(find.text('Closing Time'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isFalse);

      expect(find.text('Reset Changes'), findsNothing);
    });

    // TC-AOH-W03: Missing restaurant.
    screenTest('Displays an error when the selected restaurant is missing', (
      tester,
      repository,
    ) async {
      repository.emitRestaurants([]);

      await tester.pump();

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Restaurant'), findsOneWidget);

      expect(
        find.text('The selected restaurant no longer exists.'),
        findsOneWidget,
      );

      expect(find.text('Try Again'), findsOneWidget);
    });

    // TC-AOH-W04: Recover from a stream error.
    screenTest('Allows the administrator to retry after a loading error', (
      tester,
      repository,
    ) async {
      repository.emitError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      await tester.pump();

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Restaurant'), findsOneWidget);

      expect(
        find.text('The database is currently unavailable. Please try again.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Try Again'));

      // Do not wait for animations to settle while loading.
      await tester.pump();

      expect(repository.watchCount, 2);

      await emitRestaurant(tester, repository);

      expect(find.text('DineGo Test Restaurant'), findsOneWidget);

      expect(find.text('Unable to Load Restaurant'), findsNothing);
    });

    // TC-AOH-W05: Inactive restaurant display.
    screenTest('Displays Closed status for an inactive restaurant', (
      tester,
      repository,
    ) async {
      await emitRestaurant(
        tester,
        repository,
        restaurant: createOpeningHoursRestaurant(
          openingTime: '00:00',
          closingTime: '23:59',
          isActive: false,
        ),
      );

      expect(find.text('Inactive Restaurant'), findsOneWidget);

      expect(find.text('Closed'), findsOneWidget);

      expect(
        find.textContaining('Changing its opening hours will not reactivate'),
        findsOneWidget,
      );

      expect(find.text('Edit Opening Hours'), findsOneWidget);
    });

    // TC-AOH-W06: Cleared opening hours display.
    screenTest('Displays Hours Unavailable when opening hours are cleared', (
      tester,
      repository,
    ) async {
      await emitRestaurant(
        tester,
        repository,
        restaurant: createOpeningHoursRestaurant(
          openingTime: '',
          closingTime: '',
        ),
      );

      expect(find.text('Opening hours not available'), findsOneWidget);

      expect(find.text('Hours Unavailable'), findsOneWidget);

      expect(find.text('Select Time'), findsNWidgets(2));

      expect(isSaveButtonEnabled(tester), isFalse);
    });
  });

  group('Admin Opening Hours Screen - Time Picker and Validation', () {
    // TC-AOH-W07: Cancel time selection.
    screenTest('Cancelling a time picker preserves the saved opening hours', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await openTimePicker(tester, 'Opening Time');

      final dialog = find.byType(TimePickerDialog);

      final localizations = MaterialLocalizations.of(tester.element(dialog));

      final cancelButton = find.descendant(
        of: dialog,
        matching: find.text(localizations.cancelButtonLabel),
      );

      await tester.tap(cancelButton);

      await tester.pumpAndSettle();

      expect(find.byType(TimePickerDialog), findsNothing);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);

      expect(find.text('You have unsaved changes.'), findsNothing);

      expect(repository.updateCount, 0);

      expect(isSaveButtonEnabled(tester), isFalse);
    });

    // TC-AOH-W08: Reset unsaved changes.
    screenTest('Restores saved values when Reset Changes is selected', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await selectTime(
        tester,
        label: 'Opening Time',
        hour: 9,
        minute: 0,
        isPm: false,
      );

      expect(find.text('You have unsaved changes.'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isTrue);

      await tapText(tester, 'Reset Changes');

      expect(find.text('You have unsaved changes.'), findsNothing);

      expect(find.text('Reset Changes'), findsNothing);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isFalse);

      expect(repository.updateCount, 0);
    });

    // TC-AOH-W09: Identical opening and closing times.
    screenTest('Prevents saving identical opening and closing times', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await selectTime(
        tester,
        label: 'Closing Time',
        hour: 8,
        minute: 0,
        isPm: false,
      );

      expect(
        find.text('Opening and closing times must be different.'),
        findsOneWidget,
      );

      expect(find.text('You have unsaved changes.'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isFalse);

      expect(repository.updateCount, 0);
    });

    // TC-AOH-W10: Overnight opening hours.
    screenTest('Accepts valid overnight opening hours', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await selectTime(
        tester,
        label: 'Opening Time',
        hour: 6,
        minute: 0,
        isPm: true,
      );

      await selectTime(
        tester,
        label: 'Closing Time',
        hour: 2,
        minute: 0,
        isPm: false,
      );

      expect(
        find.text(
          'Overnight opening hours selected. '
          'The restaurant will close on the following day.',
        ),
        findsOneWidget,
      );

      expect(isSaveButtonEnabled(tester), isTrue);

      expect(repository.updateCount, 0);
    });
  });

  group('Admin Opening Hours Screen - Save Operations', () {
    // TC-AOH-W11: Cancel save confirmation.
    screenTest('Cancels the save operation without updating the repository', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await selectTime(
        tester,
        label: 'Opening Time',
        hour: 9,
        minute: 0,
        isPm: false,
      );

      await tapText(tester, 'Save Opening Hours');

      expect(find.text('Save Opening Hours?'), findsOneWidget);

      await tapText(tester, 'Cancel');

      expect(find.text('Save Opening Hours?'), findsNothing);

      expect(find.text('You have unsaved changes.'), findsOneWidget);

      expect(repository.updateCount, 0);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);
    });

    // TC-AOH-W12: Successful save operation.
    screenTest('Saves the selected opening hours successfully', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await selectTime(
        tester,
        label: 'Opening Time',
        hour: 9,
        minute: 30,
        isPm: false,
      );

      await tapText(tester, 'Save Opening Hours');

      expect(find.text('Save Opening Hours?'), findsOneWidget);

      await tapText(tester, 'Save');

      expect(repository.updateCount, 1);

      expect(repository.updatedRestaurantId, 'restaurant_001');

      expect(repository.updatedOpeningTime, '09:30');

      expect(repository.updatedClosingTime, '22:00');

      expect(find.text('Opening hours updated successfully.'), findsOneWidget);

      // Simulate the updated database values.
      await emitRestaurant(
        tester,
        repository,
        restaurant: createOpeningHoursRestaurant(
          openingTime: '09:30',
          closingTime: '22:00',
        ),
      );

      expect(find.text('09:30 AM - 10:00 PM'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isFalse);
    });

    // TC-AOH-W13: Failed save operation.
    screenTest('Displays an error when saving opening hours fails', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      repository.updateError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await selectTime(
        tester,
        label: 'Opening Time',
        hour: 9,
        minute: 0,
        isPm: false,
      );

      await tapText(tester, 'Save Opening Hours');

      await tapText(tester, 'Save');

      expect(repository.updateCount, 1);

      expect(
        find.text('You do not have permission to perform this operation.'),
        findsOneWidget,
      );

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);

      expect(find.text('You have unsaved changes.'), findsOneWidget);

      expect(isSaveButtonEnabled(tester), isTrue);
    });
  });

  group('Admin Opening Hours Screen - Clear Operations', () {
    // TC-AOH-W14: Cancel clearing opening hours.
    screenTest('Cancels clearing opening hours without modifying data', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await tapText(tester, 'Clear Opening Hours');

      expect(find.text('Clear Opening Hours?'), findsOneWidget);

      await tapText(tester, 'Cancel');

      expect(find.text('Clear Opening Hours?'), findsNothing);

      expect(repository.clearCount, 0);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);
    });

    // TC-AOH-W15: Successfully clear opening hours.
    screenTest('Clears the selected restaurant opening hours successfully', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      await tapText(tester, 'Clear Opening Hours');

      expect(find.text('Clear Opening Hours?'), findsOneWidget);

      await tapText(tester, 'Clear Hours');

      expect(repository.clearCount, 1);

      expect(repository.clearedRestaurantId, 'restaurant_001');

      expect(find.text('Opening hours cleared successfully.'), findsOneWidget);

      // Simulate cleared values from Firestore.
      await emitRestaurant(
        tester,
        repository,
        restaurant: createOpeningHoursRestaurant(
          openingTime: '',
          closingTime: '',
        ),
      );

      expect(find.text('Opening hours not available'), findsOneWidget);

      expect(find.text('Hours Unavailable'), findsOneWidget);

      expect(find.text('Select Time'), findsNWidgets(2));

      expect(isSaveButtonEnabled(tester), isFalse);
    });
  });

  group('Admin Opening Hours Screen - Synchronization', () {
    // TC-AOH-W16: Receive real-time updates.
    screenTest('Displays updated restaurant opening hours from the stream', (
      tester,
      repository,
    ) async {
      await emitRestaurant(tester, repository);

      expect(find.text('08:00 AM - 10:00 PM'), findsOneWidget);

      await emitRestaurant(
        tester,
        repository,
        restaurant: createOpeningHoursRestaurant(
          openingTime: '18:00',
          closingTime: '02:00',
        ),
      );

      expect(find.text('06:00 PM - 02:00 AM'), findsOneWidget);

      expect(find.text('08:00 AM - 10:00 PM'), findsNothing);

      expect(find.text('You have unsaved changes.'), findsNothing);

      expect(isSaveButtonEnabled(tester), isFalse);
    });

    // TC-AOH-W17: External modification protection.
    screenTest(
      'Prevents saving when opening hours changed in another session',
      (tester, repository) async {
        await emitRestaurant(tester, repository);

        await selectTime(
          tester,
          label: 'Opening Time',
          hour: 9,
          minute: 0,
          isPm: false,
        );

        expect(isSaveButtonEnabled(tester), isTrue);

        // Another administrator changes the opening hours.
        await emitRestaurant(
          tester,
          repository,
          restaurant: createOpeningHoursRestaurant(
            openingTime: '07:00',
            closingTime: '23:00',
          ),
        );

        expect(
          find.textContaining(
            'Opening hours were changed from another session.',
          ),
          findsOneWidget,
        );

        expect(isSaveButtonEnabled(tester), isFalse);

        expect(repository.updateCount, 0);

        await tapText(tester, 'Reset Changes');

        expect(
          find.textContaining(
            'Opening hours were changed from another session.',
          ),
          findsNothing,
        );

        expect(find.text('07:00 AM - 11:00 PM'), findsOneWidget);

        expect(find.text('You have unsaved changes.'), findsNothing);

        expect(repository.updateCount, 0);
      },
    );
  });

  group('Admin Opening Hours Screen - Responsive Layout', () {
    // TC-AOH-W18: Mobile and desktop layouts.
    screenTest(
      'Displays responsive mobile and desktop layouts without overflow',
      (tester, repository) async {
        await emitRestaurant(tester, repository);

        final openingLabel = find.text('Opening Time');

        final closingLabel = find.text('Closing Time');

        // Verify the narrow mobile layout.
        final mobileOpeningPosition = tester.getTopLeft(openingLabel);

        final mobileClosingPosition = tester.getTopLeft(closingLabel);

        expect(mobileClosingPosition.dy, greaterThan(mobileOpeningPosition.dy));

        expect(tester.takeException(), isNull);

        // Switch to a wide desktop layout.
        tester.view.physicalSize = const Size(1440, 900);

        await tester.pumpAndSettle();

        expect(find.text('Manage Opening Hours'), findsOneWidget);

        expect(openingLabel, findsOneWidget);
        expect(closingLabel, findsOneWidget);

        final desktopOpeningPosition = tester.getTopLeft(openingLabel);

        final desktopClosingPosition = tester.getTopLeft(closingLabel);

        expect(
          desktopClosingPosition.dx,
          greaterThan(desktopOpeningPosition.dx),
        );

        expect(
          desktopOpeningPosition.dy,
          closeTo(desktopClosingPosition.dy, 2),
        );

        expect(tester.takeException(), isNull);

        expect(find.text('Save Opening Hours'), findsOneWidget);
      },
    );
  });
}
