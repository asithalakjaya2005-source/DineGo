import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/menu_item_model.dart';
import '../../models/restaurant_model.dart';
import '../../viewmodels/admin_menu_viewmodel.dart';

class AdminMenuItemFormScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final AdminMenuViewModel viewModel;
  final MenuItemModel? existingMenuItem;

  const AdminMenuItemFormScreen({
    super.key,
    required this.restaurant,
    required this.viewModel,
    this.existingMenuItem,
  });

  @override
  State<AdminMenuItemFormScreen> createState() =>
      _AdminMenuItemFormScreenState();
}

class _AdminMenuItemFormScreenState extends State<AdminMenuItemFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late final TextEditingController _priceController;
  late final TextEditingController _imageUrlController;

  bool _isAvailable = true;
  bool _isSaving = false;

  String? _errorMessage;

  bool get _isEditing => widget.existingMenuItem != null;

  @override
  void initState() {
    super.initState();

    final menuItem = widget.existingMenuItem;

    _nameController = TextEditingController(text: menuItem?.name ?? '');

    _descriptionController = TextEditingController(
      text: menuItem?.description ?? '',
    );

    _categoryController = TextEditingController(text: menuItem?.category ?? '');

    _priceController = TextEditingController(
      text: menuItem?.price.toStringAsFixed(2) ?? '',
    );

    _imageUrlController = TextEditingController(text: menuItem?.imageUrl ?? '');

    _isAvailable = menuItem?.isAvailable ?? true;
  }

  // Release text controllers.
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();

    super.dispose();
  }

  // Validate required text fields.
  String? _validateText(
    String? value, {
    required String fieldName,
    required int minLength,
    required int maxLength,
  }) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return '$fieldName is required.';
    }

    if (text.length < minLength || text.length > maxLength) {
      return '$fieldName must contain between '
          '$minLength and $maxLength characters.';
    }

    return null;
  }

  // Validate food item prices.
  String? _validatePrice(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Price is required.';
    }

    final price = double.tryParse(text);

    if (price == null || !price.isFinite) {
      return 'Please enter a valid price.';
    }

    if (price < 0.01) {
      return 'Price must be at least LKR 0.01.';
    }

    if (price > 1000000) {
      return 'Price must not exceed LKR 1,000,000.';
    }

    final pattern = RegExp(r'^\d+(\.\d{1,2})?$');

    if (!pattern.hasMatch(text)) {
      return 'Enter a price with a maximum '
          'of two decimal places.';
    }

    return null;
  }

  // Validate the optional image URL.
  String? _validateImageUrl(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    if (text.length > 2048) {
      return 'Image URL must not exceed '
          '2048 characters.';
    }

    final uri = Uri.tryParse(text);

    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        RegExp(r'\s').hasMatch(text)) {
      return 'Enter a valid HTTP or HTTPS image URL.';
    }

    return null;
  }

  // Create or update a food item.
  Future<void> _saveMenuItem() async {
    if (_isSaving || widget.viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final existing = widget.existingMenuItem;

    // Prevent editing an item from another restaurant.
    if (widget.restaurant.id != widget.viewModel.restaurantId ||
        (existing != null && existing.restaurantId != widget.restaurant.id)) {
      setState(() {
        _errorMessage =
            'The food item does not belong to '
            'the selected restaurant.';
      });

      return;
    }

    final menuItem = MenuItemModel(
      id: existing?.id ?? '',
      restaurantId: widget.restaurant.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _categoryController.text.trim(),

      price: double.parse(_priceController.text.trim()),

      imageUrl: _imageUrlController.text.trim(),

      isAvailable: existing?.isAvailable ?? _isAvailable,
    );

    setState(() {
      _isSaving = true;
    });

    try {
      final success = _isEditing
          ? await widget.viewModel.updateMenuItem(menuItem)
          : await widget.viewModel.createMenuItem(menuItem);

      if (!mounted) return;

      if (success) {
        Navigator.pop(context, true);
        return;
      }

      setState(() {
        _errorMessage =
            widget.viewModel.errorMessage ?? 'Unable to save the food item.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return PopScope(
      canPop: !_isSaving,

      child: Scaffold(
        backgroundColor: AppColors.background,

        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Food Item' : 'Add Food Item'),
        ),

        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

            padding: const EdgeInsets.all(20),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),

                child: Form(
                  key: _formKey,

                  autovalidateMode: AutovalidateMode.onUserInteraction,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      // Form introduction.
                      Container(
                        padding: const EdgeInsets.all(20),

                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),

                          borderRadius: BorderRadius.circular(16),
                        ),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Icon(
                              Icons.restaurant_menu_rounded,
                              size: 44,
                              color: primaryColor,
                            ),

                            const SizedBox(height: 12),

                            Text(
                              _isEditing
                                  ? 'Update Food Item Information'
                                  : 'Create a New Food Item',

                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),

                            const SizedBox(height: 12),

                            Text(
                              widget.restaurant.name,

                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              'Enter the food item information '
                              'below. Fields marked with * '
                              'are required.',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      _buildSectionTitle(
                        'Food Item Information',
                        Icons.info_outline_rounded,
                      ),

                      const SizedBox(height: 16),

                      // Food item name.
                      _buildTextField(
                        controller: _nameController,
                        label: 'Food Item Name *',
                        hint: 'Chicken Fried Rice',
                        icon: Icons.restaurant_outlined,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Food item name',
                          minLength: 2,
                          maxLength: 100,
                        ),
                      ),

                      // Food item description.
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description *',
                        icon: Icons.description_outlined,
                        maxLines: 4,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Description',
                          minLength: 1,
                          maxLength: 500,
                        ),
                      ),

                      // Food item category.
                      _buildTextField(
                        controller: _categoryController,
                        label: 'Category *',
                        hint: 'Main Course, Beverages, Desserts',
                        icon: Icons.category_outlined,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Category',
                          minLength: 1,
                          maxLength: 50,
                        ),
                      ),

                      // Display existing restaurant categories.
                      if (widget.viewModel.categories.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),

                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,

                            children: [
                              ...widget.viewModel.categories.map(
                                (category) => ActionChip(
                                  label: Text(category),

                                  onPressed: _isSaving
                                      ? null
                                      : () {
                                          setState(() {
                                            _categoryController.text = category;
                                          });
                                        },
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Food item price.
                      _buildTextField(
                        controller: _priceController,
                        label: 'Price (LKR) *',
                        hint: '850.00',
                        icon: Icons.payments_outlined,

                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),

                        validator: _validatePrice,
                      ),

                      // Optional food item image.
                      _buildTextField(
                        controller: _imageUrlController,
                        label: 'Image URL',
                        icon: Icons.image_outlined,
                        keyboardType: TextInputType.url,
                        validator: _validateImageUrl,
                      ),

                      const SizedBox(height: 12),

                      // Food availability is selected during creation.
                      // Existing availability is managed separately.
                      if (!_isEditing) ...[
                        _buildSectionTitle(
                          'Food Availability',
                          Icons.settings_outlined,
                        ),

                        const SizedBox(height: 12),

                        Card(
                          color: Colors.white,

                          child: SwitchListTile(
                            title: const Text('Available'),

                            subtitle: Text(
                              _isAvailable
                                  ? 'Food item is available '
                                        'to customers.'
                                  : 'Food item is currently '
                                        'unavailable.',
                            ),

                            value: _isAvailable,

                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _isAvailable = value;
                                    });
                                  },
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],

                      // Display operation errors.
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),

                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.10),

                            borderRadius: BorderRadius.circular(12),
                          ),

                          child: Text(
                            _errorMessage!,

                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],

                      const SizedBox(height: 12),

                      // Save or update button.
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _saveMenuItem,

                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),

                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,

                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_rounded),

                        label: Text(
                          _isSaving
                              ? 'Saving...'
                              : _isEditing
                              ? 'Update Food Item'
                              : 'Save Food Item',
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Cancel button.
                      OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () {
                                Navigator.pop(context, false);
                              },

                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),

                        child: const Text('Cancel'),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Display section headings.
  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            title,

            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // Build reusable input fields.
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextFormField(
        controller: controller,
        enabled: !_isSaving,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,

        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
