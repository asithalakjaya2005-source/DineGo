import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/admin_restaurant_repository.dart';
import '../../viewmodels/admin_opening_hours_viewmodel.dart';

class AdminOpeningHoursScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  final AdminRestaurantRepository? repository;

  const AdminOpeningHoursScreen({
    super.key,
    required this.restaurant,
    this.repository,
  });

  @override
  State<AdminOpeningHoursScreen> createState() =>
      _AdminOpeningHoursScreenState();
}

class _AdminOpeningHoursScreenState extends State<AdminOpeningHoursScreen> {
  late final AdminOpeningHoursViewModel _viewModel;

  Timer? _statusTimer;

  TimeOfDay? _openingTime;

  TimeOfDay? _closingTime;

  String _originalOpeningTime = '';

  String _originalClosingTime = '';

  bool _hasChanges = false;

  static const Color _successColor = Color(0xFF15803D);

  static const Color _errorColor = Color(0xFFB91C1C);

  static const Color _primaryColor = Color(0xFF985629);

  @override
  void initState() {
    super.initState();

    _viewModel = AdminOpeningHoursViewModel(
      restaurantId: widget.restaurant.id,
      repository: widget.repository,
    );

    _viewModel.addListener(_onViewModelChanged);

    _syncOpeningHours();

    // Refresh the opening status periodically.
    _statusTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  // Convert a stored HH:mm value into TimeOfDay.
  TimeOfDay? _parseTime(String value) {
    final pattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

    final match = pattern.firstMatch(value.trim());

    if (match == null) {
      return null;
    }

    return TimeOfDay(
      hour: int.parse(match.group(1)!),
      minute: int.parse(match.group(2)!),
    );
  }

  // Convert TimeOfDay into the Firestore HH:mm format.
  String _formatForStorage(TimeOfDay? time) {
    if (time == null) {
      return '';
    }

    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  // Convert a selected time into total minutes.
  int _toMinutes(TimeOfDay time) {
    return (time.hour * 60) + time.minute;
  }

  // Synchronize form values with the latest restaurant data.
  void _syncOpeningHours() {
    if (!_viewModel.hasRestaurant) {
      return;
    }

    _originalOpeningTime = _viewModel.openingTime;

    _originalClosingTime = _viewModel.closingTime;

    _openingTime = _parseTime(_originalOpeningTime);

    _closingTime = _parseTime(_originalClosingTime);

    _hasChanges = false;
  }

  // Update the screen when new restaurant data arrives.
  void _onViewModelChanged() {
    if (!mounted) {
      return;
    }

    setState(() {
      // Preserve unsaved changes.
      if (!_hasChanges) {
        _syncOpeningHours();
      }
    });
  }

  // Detect changes made from another administration session.
  bool get _hasExternalChanges {
    return _hasChanges &&
        _viewModel.hasRestaurant &&
        (_originalOpeningTime != _viewModel.openingTime ||
            _originalClosingTime != _viewModel.closingTime);
  }

  // Check whether both selected times are identical.
  bool get _hasIdenticalTimes {
    if (_openingTime == null || _closingTime == null) {
      return false;
    }

    return _toMinutes(_openingTime!) == _toMinutes(_closingTime!);
  }

  // Check whether closing time is after midnight.
  bool get _isOvernight {
    if (_openingTime == null || _closingTime == null) {
      return false;
    }

    return _toMinutes(_closingTime!) < _toMinutes(_openingTime!);
  }

  // Check whether form fields can be edited.
  bool get _canEdit {
    return _viewModel.canManageOpeningHours && !_hasExternalChanges;
  }

  // Check whether opening hours can be saved.
  bool get _canSave {
    return _canEdit &&
        _hasChanges &&
        _openingTime != null &&
        _closingTime != null &&
        !_hasIdenticalTimes;
  }

  // Check whether the selected values have changed.
  void _checkChanges() {
    _hasChanges =
        _formatForStorage(_openingTime) != _originalOpeningTime ||
        _formatForStorage(_closingTime) != _originalClosingTime;
  }

  // Display operation feedback.
  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? _errorColor : _successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Display a time picker for opening or closing time.
  Future<void> _selectTime({required bool isOpeningTime}) async {
    if (!_canEdit) {
      return;
    }

    final previousOpening = _viewModel.openingTime;

    final previousClosing = _viewModel.closingTime;

    final initialTime = isOpeningTime
        ? (_openingTime ?? const TimeOfDay(hour: 8, minute: 0))
        : (_closingTime ?? const TimeOfDay(hour: 22, minute: 0));

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: isOpeningTime ? 'Select Opening Time' : 'Select Closing Time',
    );

    if (!mounted || selectedTime == null || !_canEdit) {
      return;
    }

    // Prevent editing outdated restaurant data.
    if (previousOpening != _viewModel.openingTime ||
        previousClosing != _viewModel.closingTime) {
      _showMessage(
        'Opening hours have changed. Please select '
        'the time again.',
        isError: true,
      );

      return;
    }

    setState(() {
      if (isOpeningTime) {
        _openingTime = selectedTime;
      } else {
        _closingTime = selectedTime;
      }

      _checkChanges();
    });
  }

  // Display a confirmation dialog.
  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
    required Color color,
    required IconData icon,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          icon: Icon(icon, color: color, size: 40),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  // Save new opening and closing times.
  Future<void> _saveOpeningHours() async {
    if (!_canSave) {
      return;
    }

    final opening = _formatForStorage(_openingTime);

    final closing = _formatForStorage(_closingTime);

    final openingDisplay = _openingTime!.format(context);

    final closingDisplay = _closingTime!.format(context);

    final confirmed = await _confirmAction(
      title: 'Save Opening Hours?',
      message:
          'Opening Time: $openingDisplay\n'
          'Closing Time: $closingDisplay\n\n'
          'The updated opening hours will be '
          'displayed to customers.',
      confirmLabel: 'Save',
      color: _primaryColor,
      icon: Icons.schedule,
    );

    if (!mounted || !confirmed) {
      return;
    }

    if (!_canSave) {
      _showMessage(
        'Restaurant data has changed. '
        'Please review the latest opening hours.',
        isError: true,
      );

      return;
    }

    _viewModel.clearMessages();

    final success = await _viewModel.updateOpeningHours(
      openingTime: opening,
      closingTime: closing,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _hasChanges = false;

        _syncOpeningHours();
      });

      _showMessage(
        _viewModel.successMessage ?? 'Opening hours updated successfully.',
      );
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Unable to update opening hours.',
        isError: true,
      );
    }

    _viewModel.clearMessages();
  }

  // Remove the existing restaurant opening hours.
  Future<void> _clearOpeningHours() async {
    if (!_canEdit || !_viewModel.hasStoredOpeningHours) {
      return;
    }

    final previousOpening = _viewModel.openingTime;

    final previousClosing = _viewModel.closingTime;

    final confirmed = await _confirmAction(
      title: 'Clear Opening Hours?',
      message:
          'The current opening and closing times '
          'will be removed.\n\n'
          'Any unsaved changes will also be discarded. '
          'This will not delete or deactivate '
          'the restaurant.',
      confirmLabel: 'Clear Hours',
      color: _errorColor,
      icon: Icons.warning_amber_rounded,
    );

    if (!mounted || !confirmed) {
      return;
    }

    if (!_canEdit ||
        previousOpening != _viewModel.openingTime ||
        previousClosing != _viewModel.closingTime) {
      _showMessage(
        'Opening hours have changed. '
        'Please review the latest information.',
        isError: true,
      );

      return;
    }

    _viewModel.clearMessages();

    final success = await _viewModel.clearOpeningHours();

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _hasChanges = false;

        _syncOpeningHours();
      });

      _showMessage(
        _viewModel.successMessage ?? 'Opening hours cleared successfully.',
      );
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Unable to clear opening hours.',
        isError: true,
      );
    }

    _viewModel.clearMessages();
  }

  // Discard unsaved changes and reload current values.
  void _resetForm() {
    if (!_viewModel.canManageOpeningHours) {
      return;
    }

    setState(() {
      _syncOpeningHours();
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();

    _viewModel.removeListener(_onViewModelChanged);

    _viewModel.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_viewModel.isBusy,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Manage Opening Hours'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _viewModel.isLoading || _viewModel.isBusy
                  ? null
                  : _viewModel.refreshRestaurant,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_viewModel.isBusy) const LinearProgressIndicator(),

              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  // Display the appropriate loading, error or content state.
  Widget _buildBody() {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viewModel.loadError != null || !_viewModel.hasRestaurant) {
      return _buildErrorState();
    }

    final restaurant = _viewModel.restaurant!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildRestaurantHeader(restaurant),

              const SizedBox(height: 16),

              _buildCurrentOpeningHours(),

              const SizedBox(height: 16),

              if (!restaurant.isActive) ...[
                _buildInformationBox(
                  message:
                      'This restaurant is currently inactive. '
                      'Changing its opening hours will not '
                      'reactivate the restaurant.',
                  icon: Icons.info_outline,
                  color: _primaryColor,
                ),

                const SizedBox(height: 16),
              ],

              if (_hasExternalChanges) ...[
                _buildInformationBox(
                  message:
                      'Opening hours were changed from '
                      'another session. Select Reset Changes '
                      'to load the latest saved values.',
                  icon: Icons.warning_amber_rounded,
                  color: _errorColor,
                ),

                const SizedBox(height: 16),
              ],

              _buildOpeningHoursForm(),

              const SizedBox(height: 16),

              _buildTimeZoneInformation(),
            ],
          ),
        ),
      ),
    );
  }

  // Restaurant information header.
  Widget _buildRestaurantHeader(RestaurantModel restaurant) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.access_time_filled, size: 42, color: Colors.white),

          const SizedBox(height: 12),

          Text(
            restaurant.name,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            restaurant.category,
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),

          const SizedBox(height: 12),

          const Text(
            'Manage restaurant operating hours '
            'and keep customers informed.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              restaurant.isActive ? 'Active Restaurant' : 'Inactive Restaurant',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: restaurant.isActive ? _successColor : _errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Display current saved opening hours and status.
  Widget _buildCurrentOpeningHours() {
    final status = _viewModel.openingStatus;

    final String statusText;

    final Color statusColor;

    final IconData statusIcon;

    switch (status) {
      case RestaurantOpeningStatus.open:
        statusText = 'Open Now';

        statusColor = _successColor;

        statusIcon = Icons.check_circle_outline;

        break;

      case RestaurantOpeningStatus.closed:
        statusText = 'Closed';

        statusColor = _errorColor;

        statusIcon = Icons.cancel_outlined;

        break;

      case RestaurantOpeningStatus.unknown:
        statusText = 'Hours Unavailable';

        statusColor = Colors.orange.shade800;

        statusIcon = Icons.help_outline;

        break;
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Current Opening Hours',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 12),

            Text(
              _viewModel.formattedOpeningHours,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, color: statusColor, size: 18),

                  const SizedBox(width: 6),

                  Flexible(
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Status calculated using Sri Lanka time.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // Build the opening hours editing form.
  Widget _buildOpeningHoursForm() {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Edit Opening Hours',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text('Select the daily opening and closing times.'),

            const SizedBox(height: 20),

            LayoutBuilder(
              builder: (context, constraints) {
                final openingField = _buildTimeField(
                  label: 'Opening Time',
                  time: _openingTime,
                  onTap: _canEdit
                      ? () => _selectTime(isOpeningTime: true)
                      : null,
                );

                final closingField = _buildTimeField(
                  label: 'Closing Time',
                  time: _closingTime,
                  onTap: _canEdit
                      ? () => _selectTime(isOpeningTime: false)
                      : null,
                );

                // Display fields side by side on wide screens.
                if (constraints.maxWidth >= 600) {
                  return Row(
                    children: [
                      Expanded(child: openingField),

                      const SizedBox(width: 16),

                      Expanded(child: closingField),
                    ],
                  );
                }

                // Display fields vertically on mobile.
                return Column(
                  children: [
                    openingField,

                    const SizedBox(height: 16),

                    closingField,
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            if (_hasIdenticalTimes)
              _buildInformationBox(
                message:
                    'Opening and closing times '
                    'must be different.',
                icon: Icons.error_outline,
                color: _errorColor,
              )
            else if (_isOvernight)
              _buildInformationBox(
                message:
                    'Overnight opening hours selected. '
                    'The restaurant will close on '
                    'the following day.',
                icon: Icons.nightlight_round,
                color: _primaryColor,
              )
            else
              _buildInformationBox(
                message:
                    'Opening hours apply every day. '
                    'Overnight opening hours are supported.',
                icon: Icons.info_outline,
                color: _primaryColor,
              ),

            const SizedBox(height: 20),

            if (_hasChanges)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'You have unsaved changes.',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            FilledButton.icon(
              onPressed: _canSave ? _saveOpeningHours : null,
              style: FilledButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
              ),
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _viewModel.isBusy ? 'Please wait...' : 'Save Opening Hours',
              ),
            ),

            const SizedBox(height: 12),

            if (_hasChanges) ...[
              OutlinedButton.icon(
                onPressed: _viewModel.canManageOpeningHours ? _resetForm : null,
                icon: const Icon(Icons.undo),
                label: const Text('Reset Changes'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              ),

              const SizedBox(height: 12),
            ],

            OutlinedButton.icon(
              onPressed: _canEdit && _viewModel.hasStoredOpeningHours
                  ? _clearOpeningHours
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: _errorColor,
                minimumSize: const Size(0, 48),
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear Opening Hours'),
            ),
          ],
        ),
      ),
    );
  }

  // Create a reusable time selection field.
  Widget _buildTimeField({
    required String label,
    required TimeOfDay? time,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: onTap != null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          prefixIcon: const Icon(Icons.access_time),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          time?.format(context) ?? 'Select Time',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: time == null ? Colors.grey.shade600 : null,
          ),
        ),
      ),
    );
  }

  // Display informational and validation messages.
  Widget _buildInformationBox({
    required String message,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),

          const SizedBox(width: 10),

          Expanded(
            child: Text(message, style: TextStyle(fontSize: 13, color: color)),
          ),
        ],
      ),
    );
  }

  // Display time zone information.
  Widget _buildTimeZoneInformation() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.public, color: Colors.grey.shade600, size: 20),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              'All opening hours use Sri Lanka '
              'Standard Time (UTC+05:30).',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  // Display restaurant loading errors.
  Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: _errorColor, size: 64),

            const SizedBox(height: 16),

            const Text(
              'Unable to Load Restaurant',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              _viewModel.loadError ?? 'Restaurant information is unavailable.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _viewModel.refreshRestaurant,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
