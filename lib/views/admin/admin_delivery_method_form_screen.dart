import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/delivery_method_model.dart';
import '../../models/restaurant_model.dart';
import '../../viewmodels/admin_delivery_method_viewmodel.dart';

class AdminDeliveryMethodFormScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  final AdminDeliveryMethodViewModel viewModel;

  final DeliveryMethodModel? existingDeliveryMethod;

  const AdminDeliveryMethodFormScreen({
    super.key,
    required this.restaurant,
    required this.viewModel,
    this.existingDeliveryMethod,
  });

  @override
  State<AdminDeliveryMethodFormScreen> createState() =>
      _AdminDeliveryMethodFormScreenState();
}

class _AdminDeliveryMethodFormScreenState
    extends State<AdminDeliveryMethodFormScreen> {
  static const Color _primaryColor = Color(0xFF985629);
  static const Color _successColor = Color(0xFF15803D);
  static const Color _dangerColor = Color(0xFFB91C1C);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _deliveryFeeController;
  late final TextEditingController _estimatedTimeController;
  late final TextEditingController _contactNumberController;
  late final TextEditingController _orderUrlController;

  bool _isAvailable = true;

  bool get _isEditing => widget.existingDeliveryMethod != null;

  AdminDeliveryMethodViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();

    final existingMethod = widget.existingDeliveryMethod;

    _nameController = TextEditingController(text: existingMethod?.name ?? '');

    _descriptionController = TextEditingController(
      text: existingMethod?.description ?? '',
    );

    _deliveryFeeController = TextEditingController(
      text: existingMethod == null
          ? ''
          : existingMethod.deliveryFee.toStringAsFixed(2),
    );

    _estimatedTimeController = TextEditingController(
      text: existingMethod?.estimatedTime ?? '',
    );

    _contactNumberController = TextEditingController(
      text: existingMethod?.contactNumber ?? '',
    );

    _orderUrlController = TextEditingController(
      text: existingMethod?.orderUrl ?? '',
    );

    _isAvailable = existingMethod?.isAvailable ?? true;
  }

  // Find the latest version of the selected delivery method.
  DeliveryMethodModel? _findLatestMethod() {
    final existingMethod = widget.existingDeliveryMethod;

    if (existingMethod == null) {
      return null;
    }

    for (final method in _viewModel.deliveryMethods) {
      if (method.id == existingMethod.id &&
          method.restaurantId == widget.restaurant.id) {
        return method;
      }
    }

    return null;
  }

  // Check whether another administrator changed the editable data.
  bool get _hasExternalChanges {
    final original = widget.existingDeliveryMethod;

    if (original == null) {
      return false;
    }

    final latest = _findLatestMethod();

    if (latest == null) {
      return true;
    }

    return latest.name != original.name ||
        latest.description != original.description ||
        latest.deliveryFee != original.deliveryFee ||
        latest.estimatedTime != original.estimatedTime ||
        latest.contactNumber != original.contactNumber ||
        latest.orderUrl != original.orderUrl;
  }

  // Create a delivery method using the current form values.
  DeliveryMethodModel _buildDeliveryMethod() {
    final latestMethod = _findLatestMethod();

    return DeliveryMethodModel(
      id: widget.existingDeliveryMethod?.id ?? '',
      restaurantId: widget.restaurant.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      deliveryFee:
          double.tryParse(_deliveryFeeController.text.trim()) ?? double.nan,
      estimatedTime: _estimatedTimeController.text.trim(),
      contactNumber: _contactNumberController.text.trim(),
      orderUrl: _orderUrlController.text.trim(),
      isAvailable: _isEditing
          ? latestMethod?.isAvailable ?? _isAvailable
          : _isAvailable,
    );
  }

  // Validate delivery method name.
  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Delivery method name is required.';
    }

    if (name.length < 2 || name.length > 100) {
      return 'Enter a name between 2 and 100 characters.';
    }

    return null;
  }

  // Validate description.
  String? _validateDescription(String? value) {
    final description = value?.trim() ?? '';

    if (description.isEmpty) {
      return 'Description is required.';
    }

    if (description.length > 500) {
      return 'Description must not exceed 500 characters.';
    }

    return null;
  }

  // Validate delivery fee.
  String? _validateDeliveryFee(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Delivery fee is required.';
    }

    final amount = double.tryParse(input);

    if (amount == null || !amount.isFinite || amount < 0 || amount > 100000) {
      return 'Enter a fee between LKR 0 and LKR 100,000.';
    }

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    return null;
  }

  // Validate the optional estimated time.
  String? _validateEstimatedTime(String? value) {
    final estimatedTime = value?.trim() ?? '';

    if (estimatedTime.length > 100) {
      return 'Estimated time must not exceed 100 characters.';
    }

    return null;
  }

  // Validate the optional contact number.
  String? _validateContactNumber(String? value) {
    final number = value?.trim() ?? '';

    if (number.isEmpty) {
      return null;
    }

    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(number)) {
      return 'Please enter a valid contact number.';
    }

    return null;
  }

  // Validate the optional ordering URL.
  String? _validateOrderUrl(String? value) {
    final url = value?.trim() ?? '';

    if (url.isEmpty) {
      return null;
    }

    if (!_buildDeliveryMethod().hasValidOrderUrl) {
      return 'Enter a valid HTTP or HTTPS ordering URL.';
    }

    return null;
  }

  // Display an error message.
  void _showError(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _dangerColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Save a new or existing delivery method.
  Future<void> _saveDeliveryMethod() async {
    if (!_viewModel.canManageDeliveryMethods) {
      return;
    }

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    if (_hasExternalChanges) {
      _showError(
        'Delivery method data has changed. '
        'Please reopen the form and try again.',
      );

      return;
    }

    FocusScope.of(context).unfocus();

    final deliveryMethod = _buildDeliveryMethod();

    if (!deliveryMethod.hasValidDetails) {
      _showError('Please check the entered delivery method information.');

      return;
    }

    _viewModel.clearMessages();

    final bool success;

    if (_isEditing) {
      success = await _viewModel.updateDeliveryMethod(deliveryMethod);
    } else {
      success = await _viewModel.createDeliveryMethod(deliveryMethod);
    }

    if (!mounted) {
      return;
    }

    if (success) {
      // Return success to the management screen.
      Navigator.of(context).pop(true);
    } else {
      _showError(
        _viewModel.errorMessage ??
            'Unable to save the delivery method. '
                'Please try again.',
      );

      _viewModel.clearMessages();
    }
  }

  // Create consistent input field decorations.
  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
    String? helperText,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixText: prefixText,
      prefixIcon: Icon(icon, color: _primaryColor),
      filled: true,
      fillColor: const Color(0xFFFCFAF8),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD9D1C9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryColor, width: 2),
      ),
    );
  }

  // Build the restaurant information header.
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _isEditing ? Icons.edit_outlined : Icons.delivery_dining,
            color: Colors.white,
            size: 38,
          ),

          const SizedBox(height: 14),

          Text(
            _isEditing ? 'Edit Delivery Method' : 'Add Delivery Method',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            widget.restaurant.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            _isEditing
                ? 'Update delivery information for this restaurant.'
                : 'Create a new delivery option for this restaurant.',
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Build a reusable form section.
  Widget _buildSection({
    required String title,
    required String description,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE7E0D9)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            Text(
              description,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),

            const SizedBox(height: 20),

            ...children,
          ],
        ),
      ),
    );
  }

  // Build the main delivery method information fields.
  Widget _buildBasicInformation() {
    return _buildSection(
      title: 'Basic Information',
      description: 'Enter the delivery method details.',
      children: [
        TextFormField(
          controller: _nameController,
          enabled: !_viewModel.isBusy,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration(
            label: 'Delivery Method Name *',
            icon: Icons.local_shipping_outlined,
            hint: 'Home Delivery',
          ),
          validator: _validateName,
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _descriptionController,
          enabled: !_viewModel.isBusy,
          maxLength: 500,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          decoration: _inputDecoration(
            label: 'Description *',
            icon: Icons.description_outlined,
            hint: 'Describe this delivery option.',
          ),
          validator: _validateDescription,
        ),
      ],
    );
  }

  // Build the delivery fee input.
  Widget _buildDeliveryFeeField() {
    return TextFormField(
      controller: _deliveryFeeController,
      enabled: !_viewModel.isBusy,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      decoration: _inputDecoration(
        label: 'Delivery Fee *',
        icon: Icons.payments_outlined,
        hint: '250.00',
        prefixText: 'LKR ',
        helperText: 'Enter 0 for free delivery or takeaway.',
      ),
      validator: _validateDeliveryFee,
    );
  }

  // Build the estimated time input.
  Widget _buildEstimatedTimeField() {
    return TextFormField(
      controller: _estimatedTimeController,
      enabled: !_viewModel.isBusy,
      maxLength: 100,
      textInputAction: TextInputAction.next,
      decoration: _inputDecoration(
        label: 'Estimated Time',
        icon: Icons.schedule,
        hint: '30-45 minutes',
        helperText: 'Optional',
      ),
      validator: _validateEstimatedTime,
    );
  }

  // Build responsive delivery fee and estimated time fields.
  Widget _buildDeliveryInformation() {
    return _buildSection(
      title: 'Delivery Information',
      description: 'Set the delivery fee and estimated delivery time.',
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 600) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildDeliveryFeeField()),

                  const SizedBox(width: 16),

                  Expanded(child: _buildEstimatedTimeField()),
                ],
              );
            }

            return Column(
              children: [
                _buildDeliveryFeeField(),

                const SizedBox(height: 20),

                _buildEstimatedTimeField(),
              ],
            );
          },
        ),
      ],
    );
  }

  // Build optional contact and ordering information.
  Widget _buildContactInformation() {
    return _buildSection(
      title: 'Contact and Ordering Information',
      description: 'Provide optional contact and external ordering details.',
      children: [
        TextFormField(
          controller: _contactNumberController,
          enabled: !_viewModel.isBusy,
          maxLength: 16,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration(
            label: 'Contact Number',
            icon: Icons.phone_outlined,
            hint: '0771234567',
            helperText: 'Optional. Use digits and an optional + prefix.',
          ),
          validator: _validateContactNumber,
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _orderUrlController,
          enabled: !_viewModel.isBusy,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          decoration: _inputDecoration(
            label: 'Order URL',
            icon: Icons.link,
            hint: 'https://example.com/order',
            helperText: 'Optional external HTTP or HTTPS ordering link.',
          ),
          validator: _validateOrderUrl,
        ),
      ],
    );
  }

  // Build the availability section.
  Widget _buildAvailabilitySection() {
    final currentAvailability =
        _findLatestMethod()?.isAvailable ?? _isAvailable;

    return _buildSection(
      title: 'Availability',
      description: _isEditing
          ? 'Availability is managed separately.'
          : 'Choose whether this delivery option is available.',
      children: [
        if (!_isEditing)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              _isAvailable ? 'Available' : 'Unavailable',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _isAvailable
                  ? 'Customers can view this option '
                        'when the restaurant is active.'
                  : 'This option will be hidden from customers.',
            ),
            secondary: Icon(
              _isAvailable ? Icons.check_circle_outline : Icons.block,
              color: _isAvailable ? _successColor : _dangerColor,
            ),
            value: _isAvailable,
            onChanged: _viewModel.isBusy
                ? null
                : (value) {
                    setState(() {
                      _isAvailable = value;
                    });
                  },
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                currentAvailability ? Icons.check_circle_outline : Icons.block,
                color: currentAvailability ? _successColor : _dangerColor,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentAvailability ? 'Available' : 'Unavailable',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: currentAvailability
                            ? _successColor
                            : _dangerColor,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Use the Enable or Disable button '
                      'on the management screen to change '
                      'availability.',
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  // Display a warning message.
  Widget _buildWarning(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: _dangerColor),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _dangerColor, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // Build the form action buttons.
  Widget _buildActionButtons() {
    final canSave = _viewModel.canManageDeliveryMethods && !_hasExternalChanges;

    final saveButton = FilledButton.icon(
      onPressed: canSave ? _saveDeliveryMethod : null,
      style: FilledButton.styleFrom(
        backgroundColor: _primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
      ),
      icon: _viewModel.isBusy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(_isEditing ? Icons.save_outlined : Icons.add),
      label: Text(
        _viewModel.isBusy
            ? 'Please wait...'
            : _isEditing
            ? 'Save Changes'
            : 'Add Delivery Method',
      ),
    );

    final cancelButton = OutlinedButton.icon(
      onPressed: _viewModel.isBusy
          ? null
          : () {
              Navigator.of(context).pop(false);
            },
      style: OutlinedButton.styleFrom(
        foregroundColor: _primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
      ),
      icon: const Icon(Icons.close),
      label: const Text('Cancel'),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [cancelButton, const SizedBox(width: 12), saveButton],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [saveButton, const SizedBox(height: 12), cancelButton],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return PopScope(
          canPop: !_viewModel.isBusy,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text(
                _isEditing ? 'Edit Delivery Method' : 'Add Delivery Method',
              ),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 850),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        if (_viewModel.isBusy) ...[
                          const LinearProgressIndicator(color: _primaryColor),

                          const SizedBox(height: 16),
                        ],

                        _buildHeader(),

                        const SizedBox(height: 20),

                        if (_viewModel.loadError != null) ...[
                          _buildWarning(_viewModel.loadError!),

                          const SizedBox(height: 16),
                        ],

                        if (_hasExternalChanges) ...[
                          _buildWarning(
                            'This delivery method has changed '
                            'or no longer exists. Close this form '
                            'and reopen it to obtain the latest data.',
                          ),

                          const SizedBox(height: 16),
                        ],

                        const Text(
                          '* Required fields',
                          style: TextStyle(color: Colors.black54, fontSize: 13),
                        ),

                        const SizedBox(height: 12),

                        _buildBasicInformation(),

                        const SizedBox(height: 16),

                        _buildDeliveryInformation(),

                        const SizedBox(height: 16),

                        _buildContactInformation(),

                        const SizedBox(height: 16),

                        _buildAvailabilitySection(),

                        const SizedBox(height: 24),

                        _buildActionButtons(),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _deliveryFeeController.dispose();
    _estimatedTimeController.dispose();
    _contactNumberController.dispose();
    _orderUrlController.dispose();

    // The management screen owns the shared ViewModel.

    super.dispose();
  }
}
