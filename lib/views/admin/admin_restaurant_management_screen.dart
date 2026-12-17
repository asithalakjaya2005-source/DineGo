import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/admin_restaurant_repository.dart';
import '../../viewmodels/admin_restaurant_viewmodel.dart';

import 'admin_restaurant_form_screen.dart';

class AdminRestaurantManagementScreen extends StatefulWidget {
  final AdminRestaurantRepository? repository;

  const AdminRestaurantManagementScreen({super.key, this.repository});

  @override
  State<AdminRestaurantManagementScreen> createState() =>
      _AdminRestaurantManagementScreenState();
}

class _AdminRestaurantManagementScreenState
    extends State<AdminRestaurantManagementScreen> {
  late final AdminRestaurantViewModel _viewModel;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _viewModel = AdminRestaurantViewModel(repository: widget.repository);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();

    super.dispose();
  }

  // Clear restaurant search
  void _clearSearch() {
    _searchController.clear();
    _viewModel.clearSearch();
  }

  // Display operation feedback
  void _showMessage(String message, {required bool isSuccess}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isSuccess ? Colors.green.shade700 : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Open the add restaurant form
  Future<void> _openAddRestaurant() async {
    await _openRestaurantForm();
  }

  // Open the edit restaurant form
  Future<void> _openEditRestaurant(RestaurantModel restaurant) async {
    await _openRestaurantForm(restaurant: restaurant);
  }

  // Open the shared add and edit form
  Future<void> _openRestaurantForm({RestaurantModel? restaurant}) async {
    if (_viewModel.isBusy) return;

    _viewModel.clearMessages();

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => AdminRestaurantFormScreen(
          viewModel: _viewModel,
          existingRestaurant: restaurant,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      if (restaurant == null) {
        _searchController.clear();
        _viewModel.resetFilters();
      }

      final message =
          _viewModel.successMessage ??
          (restaurant == null
              ? 'Restaurant added successfully.'
              : 'Restaurant updated successfully.');

      _showMessage(message, isSuccess: true);

      _viewModel.clearMessages();
    }
  }

  // Confirm restaurant activation or deactivation
  Future<void> _confirmStatusChange(RestaurantModel restaurant) async {
    if (_viewModel.isBusy) return;

    final activate = !restaurant.isActive;

    final action = activate ? 'Reactivate' : 'Deactivate';

    final actionColor = activate ? Colors.green.shade700 : Colors.red.shade700;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            activate ? Icons.check_circle_outline_rounded : Icons.block_rounded,
            color: actionColor,
            size: 40,
          ),

          title: Text('$action Restaurant'),

          content: Text(
            activate
                ? 'Are you sure you want to reactivate '
                      '${restaurant.name}?\n\n'
                      'The restaurant will become visible '
                      'in the active customer restaurant list.'
                : 'Are you sure you want to deactivate '
                      '${restaurant.name}?\n\n'
                      'The restaurant will be hidden from '
                      'the active customer restaurant list. '
                      'Existing menus, reviews and ratings '
                      'will not be deleted.',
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

    if (!mounted || confirmed != true || _viewModel.isBusy) {
      return;
    }

    // Check whether the restaurant still exists
    // and its status has not changed.
    RestaurantModel? currentRestaurant;

    for (final item in _viewModel.restaurants) {
      if (item.id == restaurant.id) {
        currentRestaurant = item;
        break;
      }
    }

    if (currentRestaurant == null) {
      _showMessage(
        'The selected restaurant is no longer available.',
        isSuccess: false,
      );

      return;
    }

    if (currentRestaurant.isActive != restaurant.isActive) {
      _showMessage(
        'The restaurant status has already changed. '
        'Please check the latest information.',
        isSuccess: false,
      );

      return;
    }

    _viewModel.clearMessages();

    final success = await _viewModel.setRestaurantActive(
      restaurantId: restaurant.id,
      isActive: activate,
    );

    if (!mounted) return;

    if (success) {
      _showMessage(
        _viewModel.successMessage ?? 'Restaurant status updated successfully.',
        isSuccess: true,
      );
    } else {
      _showMessage(
        _viewModel.errorMessage ?? 'Unable to update restaurant status.',
        isSuccess: false,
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
            title: const Text('Manage Restaurants'),

            actions: [
              IconButton(
                tooltip: 'Refresh restaurants',

                onPressed: _viewModel.isLoading || _viewModel.isBusy
                    ? null
                    : _viewModel.refreshRestaurants,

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

                      child: _buildContent(context),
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

  // Display restaurant management content
  Widget _buildContent(BuildContext context) {
    final restaurants = _viewModel.filteredRestaurants;

    final hasData = !_viewModel.isLoading && _viewModel.loadError == null;

    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: hasData ? restaurants.length + 1 : 1,

      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              _buildStatistics(),

              const SizedBox(height: 24),

              _buildSearchField(),

              const SizedBox(height: 16),

              _buildFilters(),

              const SizedBox(height: 20),

              Wrap(
                spacing: 12,
                runSpacing: 12,

                crossAxisAlignment: WrapCrossAlignment.center,

                children: [
                  Text(
                    hasData
                        ? '${restaurants.length} '
                              '${restaurants.length == 1 ? 'restaurant' : 'restaurants'}'
                        : 'Restaurants',

                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  FilledButton.icon(
                    onPressed: !hasData || _viewModel.isBusy
                        ? null
                        : _openAddRestaurant,

                    icon: const Icon(Icons.add_rounded),

                    label: const Text('Add Restaurant'),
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
              else if (restaurants.isEmpty)
                _buildEmptyState(),
            ],
          );
        }

        return Padding(
          key: ValueKey(restaurants[index - 1].id),

          padding: const EdgeInsets.only(bottom: 12),

          child: _buildRestaurantCard(restaurants[index - 1]),
        );
      },
    );
  }

  // Display restaurant statistics
  Widget _buildStatistics() {
    final hasData = !_viewModel.isLoading && _viewModel.loadError == null;

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;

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
                title: 'Total',

                value: hasData ? '${_viewModel.totalRestaurants}' : '—',

                icon: Icons.store_rounded,

                color: Theme.of(context).colorScheme.primary,
              ),
            ),

            SizedBox(
              width: width,

              child: _buildStatCard(
                title: 'Active',

                value: hasData ? '${_viewModel.activeRestaurants}' : '—',

                icon: Icons.check_circle_outline_rounded,

                color: Colors.green.shade700,
              ),
            ),

            SizedBox(
              width: width,

              child: _buildStatCard(
                title: 'Inactive',

                value: hasData ? '${_viewModel.inactiveRestaurants}' : '—',

                icon: Icons.block_rounded,

                color: Colors.red.shade700,
              ),
            ),
          ],
        );
      },
    );
  }

  // Display an individual statistics card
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
        padding: const EdgeInsets.all(14),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Icon(icon, color: color, size: 28),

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
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Search restaurants by name, category or address
  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,

      onChanged: _viewModel.setSearchQuery,

      decoration: InputDecoration(
        hintText: 'Search restaurants...',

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

  // Display restaurant status filters
  Widget _buildFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: [
        _buildFilterChip(label: 'All', filter: AdminRestaurantFilter.all),

        _buildFilterChip(label: 'Active', filter: AdminRestaurantFilter.active),

        _buildFilterChip(
          label: 'Inactive',
          filter: AdminRestaurantFilter.inactive,
        ),
      ],
    );
  }

  // Display an individual filter chip
  Widget _buildFilterChip({
    required String label,
    required AdminRestaurantFilter filter,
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

  // Display restaurant information
  Widget _buildRestaurantCard(RestaurantModel restaurant) {
    final statusColor = restaurant.isActive
        ? Colors.green.shade700
        : Colors.red.shade700;

    final actionColor = restaurant.isActive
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
                _buildRestaurantImage(restaurant),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        restaurant.name,

                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        restaurant.category,

                        style: const TextStyle(color: AppColors.textSecondary),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),

                          const SizedBox(width: 4),

                          Expanded(
                            child: Text(
                              restaurant.address,

                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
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
                          restaurant.isActive ? 'Active' : 'Inactive',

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
                // Edit restaurant information
                OutlinedButton.icon(
                  onPressed: _viewModel.isBusy
                      ? null
                      : () => _openEditRestaurant(restaurant),

                  icon: const Icon(Icons.edit_outlined, size: 18),

                  label: const Text('Edit'),
                ),

                // Activate or deactivate the restaurant
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: actionColor,

                    side: BorderSide(
                      color: actionColor.withValues(alpha: 0.45),
                    ),
                  ),

                  onPressed: _viewModel.isBusy
                      ? null
                      : () => _confirmStatusChange(restaurant),

                  icon: Icon(
                    restaurant.isActive
                        ? Icons.block_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                  ),

                  label: Text(
                    restaurant.isActive ? 'Deactivate' : 'Reactivate',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Display restaurant image or fallback icon
  Widget _buildRestaurantImage(RestaurantModel restaurant) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),

      child: SizedBox(
        width: 76,
        height: 76,

        child: restaurant.hasImage
            ? Image.network(
                restaurant.imageUrl,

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

  // Display the default restaurant image
  Widget _buildImagePlaceholder() {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      color: primaryColor.withValues(alpha: 0.12),

      child: Icon(Icons.store_rounded, size: 36, color: primaryColor),
    );
  }

  // Display restaurant loading errors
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
            'Unable to Load Restaurants',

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
            onPressed: _viewModel.refreshRestaurants,

            icon: const Icon(Icons.refresh_rounded),

            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // Display empty database or search results
  Widget _buildEmptyState() {
    final hasRestaurants = _viewModel.hasRestaurants;

    return Padding(
      padding: const EdgeInsets.all(32),

      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 64,
            color: AppColors.textSecondary,
          ),

          const SizedBox(height: 16),

          Text(
            hasRestaurants
                ? 'No Matching Restaurants'
                : 'No Restaurants Available',

            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            hasRestaurants
                ? 'Try another search or filter.'
                : 'No restaurant information is available.',

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.textSecondary),
          ),

          if (hasRestaurants) ...[
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                _viewModel.resetFilters();
              },

              icon: const Icon(Icons.filter_alt_off_outlined),

              label: const Text('Clear Filters'),
            ),
          ],
        ],
      ),
    );
  }
}
