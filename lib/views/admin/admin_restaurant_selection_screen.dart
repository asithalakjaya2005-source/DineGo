import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/admin_restaurant_repository.dart';
import '../../viewmodels/admin_restaurant_viewmodel.dart';

// Define the supported restaurant management modules.
enum AdminRestaurantSelectionModule {
  foodMenus(
    heading: 'Manage Food Menus',
    description:
        'Select a restaurant to manage its food '
        'items, prices and availability.',
    actionLabel: 'Manage Menu',
    icon: Icons.restaurant_menu_rounded,
  ),

  openingHours(
    heading: 'Manage Opening Hours',
    description:
        'Select a restaurant to manage its opening '
        'and closing schedules.',
    actionLabel: 'Manage Hours',
    icon: Icons.schedule_rounded,
  ),

  deliveryMethods(
    heading: 'Manage Delivery Methods',
    description:
        'Select a restaurant to manage its delivery '
        'options, fees and availability.',
    actionLabel: 'Manage Delivery',
    icon: Icons.delivery_dining_rounded,
  );

  final String heading;
  final String description;
  final String actionLabel;
  final IconData icon;

  const AdminRestaurantSelectionModule({
    required this.heading,
    required this.description,
    required this.actionLabel,
    required this.icon,
  });
}

class AdminRestaurantSelectionScreen extends StatefulWidget {
  final AdminRestaurantRepository? repository;

  final AdminRestaurantSelectionModule module;

  const AdminRestaurantSelectionScreen({
    super.key,
    this.repository,
    this.module = AdminRestaurantSelectionModule.foodMenus,
  });

  @override
  State<AdminRestaurantSelectionScreen> createState() =>
      _AdminRestaurantSelectionScreenState();
}

class _AdminRestaurantSelectionScreenState
    extends State<AdminRestaurantSelectionScreen> {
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

  // Clear restaurant search.
  void _clearSearch() {
    _searchController.clear();
    _viewModel.clearSearch();
  }

  // Reset search and status filters.
  void _resetFilters() {
    _searchController.clear();
    _viewModel.resetFilters();
  }

  // Return the selected restaurant to the previous screen.
  void _selectRestaurant(RestaurantModel restaurant) {
    if (_viewModel.isLoading || _viewModel.loadError != null) {
      return;
    }

    Navigator.pop<RestaurantModel>(context, restaurant);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Select Restaurant'),
            actions: [
              IconButton(
                tooltip: 'Refresh restaurants',
                onPressed: _viewModel.isLoading
                    ? null
                    : _viewModel.refreshRestaurants,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: _buildContent(),
              ),
            ),
          ),
        );
      },
    );
  }

  // Display the restaurant selection content.
  Widget _buildContent() {
    final restaurants = _viewModel.filteredRestaurants;

    final hasData = !_viewModel.isLoading && _viewModel.loadError == null;

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(16),
      itemCount: hasData ? restaurants.length + 1 : 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),

              const SizedBox(height: 24),

              _buildSearchField(),

              const SizedBox(height: 16),

              _buildFilters(),

              const SizedBox(height: 20),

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

        final restaurant = restaurants[index - 1];

        return Padding(
          key: ValueKey(restaurant.id),
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildRestaurantCard(restaurant),
        );
      },
    );
  }

  // Display the selected module introduction.
  Widget _buildHeader() {
    final primaryColor = Theme.of(context).colorScheme.primary;

    final module = widget.module;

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
          Icon(module.icon, color: Colors.white, size: 48),

          const SizedBox(height: 16),

          Text(
            module.heading,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            module.description,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.white,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // Search restaurants using name, category or address.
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

  // Display active and inactive restaurant filters.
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

  // Build an individual status filter.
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

  // Display a selectable restaurant card.
  Widget _buildRestaurantCard(RestaurantModel restaurant) {
    final statusColor = restaurant.isActive
        ? Colors.green.shade700
        : Colors.red.shade700;

    final primaryColor = Theme.of(context).colorScheme.primary;

    final module = widget.module;

    return Card(
      elevation: 1,
      color: Colors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _selectRestaurant(restaurant),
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
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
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

              const SizedBox(height: 4),

              Row(
                children: [
                  Icon(module.icon, size: 20, color: primaryColor),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      module.actionLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),

                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: primaryColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Display a restaurant image or placeholder.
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

  // Display a fallback restaurant icon.
  Widget _buildImagePlaceholder() {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      color: primaryColor.withValues(alpha: 0.12),
      child: Icon(Icons.store_rounded, size: 36, color: primaryColor),
    );
  }

  // Display a database loading error.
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

  // Display empty data or search results.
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
                : 'Add a restaurant using the '
                      'Restaurant Management module first.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),

          if (hasRestaurants) ...[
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
