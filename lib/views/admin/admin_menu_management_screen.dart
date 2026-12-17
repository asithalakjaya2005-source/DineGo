import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/menu_item_model.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/admin_menu_repository.dart';
import '../../viewmodels/admin_menu_viewmodel.dart';
import 'admin_menu_item_form_screen.dart';

class AdminMenuManagementScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final AdminMenuRepository? repository;

  const AdminMenuManagementScreen({
    super.key,
    required this.restaurant,
    this.repository,
  });

  @override
  State<AdminMenuManagementScreen> createState() =>
      _AdminMenuManagementScreenState();
}

class _AdminMenuManagementScreenState extends State<AdminMenuManagementScreen> {
  late final AdminMenuViewModel _viewModel;

  final TextEditingController _searchController = TextEditingController();

  bool get _canManage =>
      !_viewModel.isBusy &&
      !_viewModel.isLoading &&
      _viewModel.loadError == null;

  @override
  void initState() {
    super.initState();

    _viewModel = AdminMenuViewModel(
      restaurantId: widget.restaurant.id,
      repository: widget.repository,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();

    super.dispose();
  }

  // Clear food item search.
  void _clearSearch() {
    _searchController.clear();
    _viewModel.clearSearch();
  }

  // Reset search and filter settings.
  void _resetFilters() {
    _searchController.clear();
    _viewModel.resetFilters();
  }

  // Find the latest food item information.
  MenuItemModel? _findCurrentItem(String menuItemId) {
    for (final item in _viewModel.menuItems) {
      if (item.id == menuItemId) {
        return item;
      }
    }

    return null;
  }

  // Display operation feedback.
  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),

          backgroundColor: isError
              ? Colors.red.shade700
              : Colors.green.shade700,

          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Open the food item creation or editing form.
  Future<void> _openMenuItemForm({MenuItemModel? menuItem}) async {
    if (!_canManage) return;

    FocusScope.of(context).unfocus();

    _viewModel.clearMessages();

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => AdminMenuItemFormScreen(
          restaurant: widget.restaurant,
          viewModel: _viewModel,
          existingMenuItem: menuItem,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      // Reset filters after creating a new item.
      if (menuItem == null) {
        _resetFilters();
      }

      final message =
          _viewModel.successMessage ??
          (menuItem == null
              ? 'Food item added successfully.'
              : 'Food item updated successfully.');

      _showMessage(message);

      _viewModel.clearMessages();
    }
  }

  // Open a separate food price update dialog.
  Future<void> _openPriceDialog(MenuItemModel menuItem) async {
    if (!_canManage) return;

    FocusScope.of(context).unfocus();

    final newPrice = await showDialog<double>(
      context: context,
      builder: (context) => _UpdateFoodPriceDialog(menuItem: menuItem),
    );

    if (!mounted || newPrice == null) return;

    if (!_canManage) return;

    final currentItem = _findCurrentItem(menuItem.id);

    if (currentItem == null) {
      _showMessage('The selected food item no longer exists.', isError: true);

      return;
    }

    // Check whether the price changed while the dialog was open.
    if (currentItem.price != menuItem.price) {
      _showMessage(
        'The food item price has changed. '
        'Please open the price dialog again.',
        isError: true,
      );

      return;
    }

    // Prevent unnecessary updates.
    if (newPrice == currentItem.price) {
      return;
    }

    _viewModel.clearMessages();

    final success = await _viewModel.updateMenuItemPrice(
      menuItemId: currentItem.id,
      price: newPrice,
    );

    if (!mounted) return;

    if (success) {
      _showMessage(
        _viewModel.successMessage ?? 'Food item price updated successfully.',
      );
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Unable to update the food item price.',
        isError: true,
      );
    }

    _viewModel.clearMessages();
  }

  // Confirm and update food item availability.
  Future<void> _confirmAvailabilityChange(MenuItemModel menuItem) async {
    if (!_canManage) return;

    FocusScope.of(context).unfocus();

    final newAvailability = !menuItem.isAvailable;

    final action = newAvailability ? 'Mark Available' : 'Mark Unavailable';

    final statusText = newAvailability ? 'available' : 'unavailable';

    final actionColor = newAvailability
        ? Colors.green.shade700
        : Colors.red.shade700;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,

          icon: Icon(
            newAvailability
                ? Icons.check_circle_outline_rounded
                : Icons.block_rounded,

            color: actionColor,
            size: 48,
          ),

          title: Text(
            newAvailability ? 'Mark as Available?' : 'Mark as Unavailable?',
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                'Are you sure you want to mark '
                '${menuItem.name} as $statusText?',

                style: const TextStyle(fontSize: 15, height: 1.5),
              ),

              const SizedBox(height: 12),

              Text(
                newAvailability
                    ? 'The food item will be marked as '
                          'available on the restaurant menu.'
                    : 'The food item will not be deleted. '
                          'You can mark it as available '
                          'again at any time.',

                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: actionColor,
                foregroundColor: Colors.white,
              ),

              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: Text(action),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    if (!_canManage) return;

    // Check whether the food item still exists.
    final currentItem = _findCurrentItem(menuItem.id);

    if (currentItem == null) {
      _showMessage('The selected food item no longer exists.', isError: true);

      return;
    }

    // Check whether availability changed during confirmation.
    if (currentItem.isAvailable != menuItem.isAvailable) {
      _showMessage(
        'The food item availability has changed. '
        'Please try again.',
        isError: true,
      );

      return;
    }

    _viewModel.clearMessages();

    // Update only the availability field.
    final success = await _viewModel.setMenuItemAvailability(
      menuItemId: currentItem.id,
      isAvailable: newAvailability,
    );

    if (!mounted) return;

    if (success) {
      _showMessage(
        _viewModel.successMessage ?? 'Food item marked as $statusText.',
      );
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Unable to update food item availability.',
        isError: true,
      );
    }

    _viewModel.clearMessages();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,

      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,

          appBar: AppBar(
            title: const Text('Manage Food Menu'),

            actions: [
              IconButton(
                tooltip: 'Refresh food items',

                onPressed: _viewModel.isLoading || _viewModel.isBusy
                    ? null
                    : _viewModel.refreshMenuItems,

                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),

          body: SafeArea(
            child: Column(
              children: [
                if (_viewModel.isBusy) const LinearProgressIndicator(),

                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),

                      child: _buildContent(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Display food menu management content.
  Widget _buildContent() {
    final menuItems = _viewModel.filteredMenuItems;

    final hasData = !_viewModel.isLoading && _viewModel.loadError == null;

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

      padding: const EdgeInsets.all(16),

      itemCount: hasData ? menuItems.length + 1 : 1,

      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              _buildRestaurantHeader(),

              const SizedBox(height: 20),

              _buildStatistics(),

              const SizedBox(height: 24),

              _buildSearchField(),

              const SizedBox(height: 16),

              _buildAvailabilityFilters(),

              const SizedBox(height: 16),

              _buildCategoryFilter(),

              const SizedBox(height: 20),

              Wrap(
                spacing: 12,
                runSpacing: 12,

                crossAxisAlignment: WrapCrossAlignment.center,

                children: [
                  Text(
                    hasData
                        ? '${menuItems.length} '
                              '${menuItems.length == 1 ? 'food item' : 'food items'}'
                        : 'Food Items',

                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  // Add a new food item.
                  FilledButton.icon(
                    onPressed: _canManage ? () => _openMenuItemForm() : null,

                    icon: const Icon(Icons.add_rounded),

                    label: const Text('Add Food Item'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (_viewModel.isLoading)
                const Padding(
                  padding: EdgeInsets.all(40),

                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_viewModel.loadError != null)
                _buildErrorState()
              else if (menuItems.isEmpty)
                _buildEmptyState(),
            ],
          );
        }

        final menuItem = menuItems[index - 1];

        return Padding(
          key: ValueKey(menuItem.id),

          padding: const EdgeInsets.only(bottom: 12),

          child: _buildMenuItemCard(menuItem),
        );
      },
    );
  }

  // Display the selected restaurant.
  Widget _buildRestaurantHeader() {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: primaryColor,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.restaurant_menu_rounded,
            size: 44,
            color: Colors.white,
          ),

          const SizedBox(height: 12),

          Text(
            widget.restaurant.name,

            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            widget.restaurant.category,

            style: const TextStyle(fontSize: 15, color: Colors.white),
          ),

          const SizedBox(height: 12),

          const Text(
            'Manage food items, prices and availability.',

            style: TextStyle(fontSize: 15, color: Colors.white, height: 1.5),
          ),
        ],
      ),
    );
  }

  // Display food menu statistics.
  Widget _buildStatistics() {
    final hasData = !_viewModel.isLoading && _viewModel.loadError == null;

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;

        final columns = constraints.maxWidth >= 330 ? 3 : 1;

        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,

          children: [
            SizedBox(
              width: width,

              child: _buildStatCard(
                title: 'Total Items',

                value: hasData ? '${_viewModel.totalMenuItems}' : '—',

                icon: Icons.restaurant_menu_rounded,

                color: Theme.of(context).colorScheme.primary,
              ),
            ),

            SizedBox(
              width: width,

              child: _buildStatCard(
                title: 'Available',

                value: hasData ? '${_viewModel.availableMenuItems}' : '—',

                icon: Icons.check_circle_outline_rounded,

                color: Colors.green.shade700,
              ),
            ),

            SizedBox(
              width: width,

              child: _buildStatCard(
                title: 'Unavailable',

                value: hasData ? '${_viewModel.unavailableMenuItems}' : '—',

                icon: Icons.block_rounded,

                color: Colors.red.shade700,
              ),
            ),
          ],
        );
      },
    );
  }

  // Build an individual statistics card.
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      color: Colors.white,
      margin: EdgeInsets.zero,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Padding(
        padding: const EdgeInsets.all(12),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Icon(icon, color: color, size: 26),

            const SizedBox(height: 10),

            Text(
              value,

              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,

              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Search by food name, description or category.
  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,

      onChanged: _viewModel.setSearchQuery,

      decoration: InputDecoration(
        hintText: 'Search food items...',

        prefixIcon: const Icon(Icons.search_rounded),

        suffixIcon: _viewModel.searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',

                onPressed: _clearSearch,

                icon: const Icon(Icons.close_rounded),
              )
            : null,

        filled: true,
        fillColor: Colors.white,

        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  // Display food availability filters.
  Widget _buildAvailabilityFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: [
        _buildFilterChip(label: 'All', filter: AdminMenuFilter.all),

        _buildFilterChip(label: 'Available', filter: AdminMenuFilter.available),

        _buildFilterChip(
          label: 'Unavailable',
          filter: AdminMenuFilter.unavailable,
        ),
      ],
    );
  }

  // Build an individual filter chip.
  Widget _buildFilterChip({
    required String label,
    required AdminMenuFilter filter,
  }) {
    return ChoiceChip(
      label: Text(label),

      selected: _viewModel.selectedFilter == filter,

      onSelected: (selected) {
        if (selected) {
          _viewModel.setFilter(filter);
        }
      },
    );
  }

  // Display dynamically loaded food categories.
  Widget _buildCategoryFilter() {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: 'Food Category',

        prefixIcon: const Icon(Icons.category_outlined),

        filled: true,
        fillColor: Colors.white,

        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),

      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _viewModel.selectedCategory ?? '',

          isExpanded: true,
          isDense: true,

          items: [
            const DropdownMenuItem<String>(
              value: '',
              child: Text('All Categories'),
            ),

            ..._viewModel.categories.map(
              (category) => DropdownMenuItem<String>(
                value: category,

                child: Text(category, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],

          onChanged: _viewModel.isLoading || _viewModel.loadError != null
              ? null
              : (value) {
                  _viewModel.setCategory(value);
                },
        ),
      ),
    );
  }

  // Display food item information and actions.
  Widget _buildMenuItemCard(MenuItemModel menuItem) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    final statusColor = menuItem.isAvailable
        ? Colors.green.shade700
        : Colors.red.shade700;

    final actionColor = menuItem.isAvailable
        ? Colors.red.shade700
        : Colors.green.shade700;

    return Card(
      elevation: 1,
      color: Colors.white,
      margin: EdgeInsets.zero,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                _buildMenuItemImage(menuItem),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        menuItem.name,

                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        menuItem.category,

                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      if (menuItem.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),

                        Text(
                          menuItem.description,

                          maxLines: 3,

                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),

                      Text(
                        'LKR ${menuItem.price.toStringAsFixed(2)}',

                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),

                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.10),

                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: Text(
                          menuItem.isAvailable ? 'Available' : 'Unavailable',

                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Divider(),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              children: [
                // Edit existing food item information.
                OutlinedButton.icon(
                  onPressed: _canManage
                      ? () => _openMenuItemForm(menuItem: menuItem)
                      : null,

                  icon: const Icon(Icons.edit_outlined, size: 18),

                  label: const Text('Edit'),
                ),

                // Update only the food item price.
                OutlinedButton.icon(
                  onPressed: _canManage
                      ? () => _openPriceDialog(menuItem)
                      : null,

                  icon: const Icon(Icons.payments_outlined, size: 18),

                  label: const Text('Update Price'),
                ),

                // Update food availability.
                OutlinedButton.icon(
                  onPressed: _canManage
                      ? () => _confirmAvailabilityChange(menuItem)
                      : null,

                  style: OutlinedButton.styleFrom(
                    foregroundColor: actionColor,

                    side: BorderSide(
                      color: _canManage ? actionColor : Colors.grey.shade400,
                    ),
                  ),

                  icon: Icon(
                    menuItem.isAvailable
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,

                    size: 18,
                  ),

                  label: Text(
                    menuItem.isAvailable
                        ? 'Mark Unavailable'
                        : 'Mark Available',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Display food item image or a fallback icon.
  Widget _buildMenuItemImage(MenuItemModel menuItem) {
    final imageUrl = menuItem.imageUrl.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),

      child: SizedBox(
        width: 84,
        height: 84,

        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,

                fit: BoxFit.cover,

                errorBuilder: (context, error, stackTrace) {
                  return _buildImagePlaceholder();
                },

                loadingBuilder: (context, child, progress) {
                  if (progress == null) {
                    return child;
                  }

                  return _buildImagePlaceholder();
                },
              )
            : _buildImagePlaceholder(),
      ),
    );
  }

  // Display a fallback food item icon.
  Widget _buildImagePlaceholder() {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      color: primaryColor.withValues(alpha: 0.12),

      child: Icon(Icons.restaurant_menu_rounded, size: 38, color: primaryColor),
    );
  }

  // Display database loading errors.
  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.all(24),

      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: AppColors.error,
          ),

          const SizedBox(height: 16),

          const Text(
            'Unable to Load Food Items',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _viewModel.loadError ?? 'Please try again.',

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _viewModel.refreshMenuItems,

            icon: const Icon(Icons.refresh_rounded),

            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // Display empty menu or search results.
  Widget _buildEmptyState() {
    final hasMenuItems = _viewModel.hasMenuItems;

    return Padding(
      padding: const EdgeInsets.all(32),

      child: Column(
        children: [
          Icon(
            hasMenuItems
                ? Icons.search_off_rounded
                : Icons.restaurant_menu_rounded,

            size: 64,
            color: AppColors.textSecondary,
          ),

          const SizedBox(height: 16),

          Text(
            hasMenuItems ? 'No Matching Food Items' : 'No Food Items Available',

            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            hasMenuItems
                ? 'Try another search or filter.'
                : 'This restaurant does not have '
                      'any food items yet.',

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.textSecondary),
          ),

          if (hasMenuItems) ...[
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _resetFilters,

              icon: const Icon(Icons.filter_alt_off_outlined),

              label: const Text('Clear Filters'),
            ),
          ],
        ],
      ),
    );
  }
}

// Dialog used to update the selected food item price.
class _UpdateFoodPriceDialog extends StatefulWidget {
  final MenuItemModel menuItem;

  const _UpdateFoodPriceDialog({required this.menuItem});

  @override
  State<_UpdateFoodPriceDialog> createState() => _UpdateFoodPriceDialogState();
}

class _UpdateFoodPriceDialogState extends State<_UpdateFoodPriceDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _priceController;

  @override
  void initState() {
    super.initState();

    _priceController = TextEditingController(
      text: widget.menuItem.price.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _priceController.dispose();

    super.dispose();
  }

  // Validate the updated food item price.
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

  // Return a validated price.
  void _submitPrice() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final price = double.parse(_priceController.text.trim());

    Navigator.pop<double>(context, price);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return AlertDialog(
      scrollable: true,

      title: const Text('Update Food Price'),

      icon: Icon(Icons.payments_outlined, size: 40, color: primaryColor),

      content: Form(
        key: _formKey,

        autovalidateMode: AutovalidateMode.onUserInteraction,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              widget.menuItem.name,

              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              'Current Price: LKR '
              '${widget.menuItem.price.toStringAsFixed(2)}',

              style: const TextStyle(color: AppColors.textSecondary),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _priceController,

              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),

              validator: _validatePrice,

              textInputAction: TextInputAction.done,

              onFieldSubmitted: (_) => _submitPrice(),

              decoration: InputDecoration(
                labelText: 'New Price (LKR)',
                hintText: '950.00',

                prefixIcon: const Icon(Icons.payments_outlined),

                errorMaxLines: 3,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Only the price of this food item '
              'will be updated.',

              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },

          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: _submitPrice,

          child: const Text('Update Price'),
        ),
      ],
    );
  }
}
