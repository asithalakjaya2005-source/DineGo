import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../viewmodels/admin_restaurant_viewmodel.dart';

class AdminRestaurantFormScreen extends StatefulWidget {
  final AdminRestaurantViewModel viewModel;
  final RestaurantModel? existingRestaurant;

  const AdminRestaurantFormScreen({
    super.key,
    required this.viewModel,
    this.existingRestaurant,
  });

  @override
  State<AdminRestaurantFormScreen> createState() =>
      _AdminRestaurantFormScreenState();
}

class _AdminRestaurantFormScreenState extends State<AdminRestaurantFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late final TextEditingController _addressController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _phoneController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _emailController;
  late final TextEditingController _websiteController;

  bool _isActive = true;
  bool _isSaving = false;

  String? _errorMessage;

  bool get _isEditing => widget.existingRestaurant != null;

  @override
  void initState() {
    super.initState();

    final restaurant = widget.existingRestaurant;

    _nameController = TextEditingController(text: restaurant?.name ?? '');

    _descriptionController = TextEditingController(
      text: restaurant?.description ?? '',
    );

    _categoryController = TextEditingController(
      text: restaurant?.category ?? '',
    );

    _addressController = TextEditingController(text: restaurant?.address ?? '');

    _latitudeController = TextEditingController(
      text: restaurant?.latitude.toString() ?? '',
    );

    _longitudeController = TextEditingController(
      text: restaurant?.longitude.toString() ?? '',
    );

    _imageUrlController = TextEditingController(
      text: restaurant?.imageUrl ?? '',
    );

    _phoneController = TextEditingController(
      text: restaurant?.phoneNumber ?? '',
    );

    _whatsappController = TextEditingController(
      text: restaurant?.whatsappNumber ?? '',
    );

    _emailController = TextEditingController(text: restaurant?.email ?? '');

    _websiteController = TextEditingController(
      text: restaurant?.websiteUrl ?? '',
    );

    _isActive = restaurant?.isActive ?? true;
  }

  // Release all text controllers
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _imageUrlController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _websiteController.dispose();

    super.dispose();
  }

  // Validate required text fields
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

  // Validate geographical coordinates
  String? _validateCoordinate(
    String? value, {
    required String fieldName,
    required double minimum,
    required double maximum,
  }) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return '$fieldName is required.';
    }

    final number = double.tryParse(text);

    if (number == null ||
        !number.isFinite ||
        number < minimum ||
        number > maximum) {
      return 'Enter a valid $fieldName '
          'between $minimum and $maximum.';
    }

    return null;
  }

  // Validate optional HTTP and HTTPS URLs
  String? _validateUrl(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(text);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return 'Enter a valid HTTP or HTTPS URL.';
    }

    return null;
  }

  // Validate optional email address
  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    final pattern = RegExp(
      r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+'
      r'(?:\.[A-Za-z0-9\-]+)+$',
    );

    if (!pattern.hasMatch(text)) {
      return 'Enter a valid email address.';
    }

    return null;
  }

  // Create or update a restaurant
  Future<void> _saveRestaurant() async {
    if (_isSaving || widget.viewModel.isBusy) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final existing = widget.existingRestaurant;

    final restaurant = RestaurantModel(
      id: existing?.id ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _categoryController.text.trim(),
      address: _addressController.text.trim(),

      latitude: double.parse(_latitudeController.text.trim()),

      longitude: double.parse(_longitudeController.text.trim()),

      rating: existing?.rating ?? 0.0,
      reviewCount: existing?.reviewCount ?? 0,
      imageUrl: _imageUrlController.text.trim(),
      isActive: _isActive,

      openingTime: existing?.openingTime ?? '',
      closingTime: existing?.closingTime ?? '',

      phoneNumber: _phoneController.text.trim(),
      whatsappNumber: _whatsappController.text.trim(),
      email: _emailController.text.trim(),
      websiteUrl: _websiteController.text.trim(),
    );

    // Validate optional contact information
    if (restaurant.phoneNumber.isNotEmpty && !restaurant.hasPhoneNumber) {
      setState(() {
        _errorMessage = 'Please enter a valid phone number.';
      });

      return;
    }

    if (restaurant.whatsappNumber.isNotEmpty && !restaurant.hasWhatsappNumber) {
      setState(() {
        _errorMessage = 'Please enter a valid WhatsApp number.';
      });

      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final success = _isEditing
          ? await widget.viewModel.updateRestaurant(restaurant)
          : await widget.viewModel.createRestaurant(restaurant);

      if (!mounted) return;

      if (success) {
        Navigator.pop(context, true);
        return;
      }

      setState(() {
        _errorMessage =
            widget.viewModel.errorMessage ?? 'Unable to save the restaurant.';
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
          title: Text(_isEditing ? 'Edit Restaurant' : 'Add Restaurant'),
        ),

        body: SafeArea(
          child: SingleChildScrollView(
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
                      // Form heading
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
                              Icons.store_rounded,
                              size: 44,
                              color: primaryColor,
                            ),

                            const SizedBox(height: 12),

                            Text(
                              _isEditing
                                  ? 'Update Restaurant Information'
                                  : 'Create a New Restaurant',

                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              'Enter the restaurant information '
                              'below. Fields marked with * '
                              'are required.',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      _buildSectionTitle(
                        'Basic Information',
                        Icons.info_outline_rounded,
                      ),

                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _nameController,
                        label: 'Restaurant Name *',
                        icon: Icons.store_outlined,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Restaurant name',
                          minLength: 2,
                          maxLength: 100,
                        ),
                      ),

                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description *',
                        icon: Icons.description_outlined,
                        maxLines: 4,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Description',
                          minLength: 1,
                          maxLength: 1000,
                        ),
                      ),

                      _buildTextField(
                        controller: _categoryController,
                        label: 'Category *',
                        hint: 'Sri Lankan, Indian, Italian',
                        icon: Icons.category_outlined,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Category',
                          minLength: 1,
                          maxLength: 50,
                        ),
                      ),

                      _buildTextField(
                        controller: _imageUrlController,
                        label: 'Image URL',
                        icon: Icons.image_outlined,
                        keyboardType: TextInputType.url,
                        validator: _validateUrl,
                      ),

                      const SizedBox(height: 12),

                      _buildSectionTitle(
                        'Location Information',
                        Icons.location_on_outlined,
                      ),

                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _addressController,
                        label: 'Address *',
                        icon: Icons.location_city_rounded,
                        maxLines: 2,

                        validator: (value) => _validateText(
                          value,
                          fieldName: 'Address',
                          minLength: 1,
                          maxLength: 250,
                        ),
                      ),

                      _buildTextField(
                        controller: _latitudeController,
                        label: 'Latitude *',
                        hint: '9.66',
                        icon: Icons.my_location_rounded,

                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),

                        validator: (value) => _validateCoordinate(
                          value,
                          fieldName: 'latitude',
                          minimum: -90,
                          maximum: 90,
                        ),
                      ),

                      _buildTextField(
                        controller: _longitudeController,
                        label: 'Longitude *',
                        hint: '80.01',
                        icon: Icons.public_rounded,

                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),

                        validator: (value) => _validateCoordinate(
                          value,
                          fieldName: 'longitude',
                          minimum: -180,
                          maximum: 180,
                        ),
                      ),

                      const SizedBox(height: 12),

                      _buildSectionTitle(
                        'Contact Information',
                        Icons.contact_phone_outlined,
                      ),

                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _phoneController,
                        label: 'Phone Number',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),

                      _buildTextField(
                        controller: _whatsappController,
                        label: 'WhatsApp Number',
                        icon: Icons.chat_outlined,
                        keyboardType: TextInputType.phone,
                      ),

                      _buildTextField(
                        controller: _emailController,
                        label: 'Email Address',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: _validateEmail,
                      ),

                      _buildTextField(
                        controller: _websiteController,
                        label: 'Website URL',
                        icon: Icons.language_rounded,
                        keyboardType: TextInputType.url,
                        validator: _validateUrl,
                      ),

                      // Set the initial restaurant status
                      if (!_isEditing) ...[
                        const SizedBox(height: 12),

                        _buildSectionTitle(
                          'Restaurant Status',
                          Icons.settings_outlined,
                        ),

                        const SizedBox(height: 12),

                        Card(
                          color: Colors.white,

                          child: SwitchListTile(
                            title: const Text('Active Restaurant'),

                            subtitle: Text(
                              _isActive
                                  ? 'Visible in the customer restaurant list.'
                                  : 'Hidden from the active restaurant list.',
                            ),

                            value: _isActive,

                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _isActive = value;
                                    });
                                  },
                          ),
                        ),
                      ],

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),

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
                      ],

                      const SizedBox(height: 24),

                      FilledButton.icon(
                        onPressed: _isSaving ? null : _saveRestaurant,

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
                              ? 'Update Restaurant'
                              : 'Save Restaurant',
                        ),
                      ),

                      const SizedBox(height: 12),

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

  // Display a form section heading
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

  // Build a reusable form input field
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
