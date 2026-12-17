import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/menu_repository.dart';
import '../../viewmodels/menu_viewmodel.dart';
import '../../widgets/menu_item_card.dart';

class RestaurantMenuScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final MenuRepository? repository;

  const RestaurantMenuScreen({
    super.key,
    required this.restaurant,
    this.repository,
  });

  @override
  State<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends State<RestaurantMenuScreen> {
  late final MenuViewModel _viewModel;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _viewModel = MenuViewModel(repository: widget.repository);

    if (widget.restaurant.isActive) {
      _viewModel.loadMenu(widget.restaurant.id);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  // Reload the restaurant menu
  Future<void> _refreshMenu() async {
    _searchController.clear();

    await _viewModel.loadMenu(widget.restaurant.id);
  }

  // Search food items
  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: _viewModel.searchMenu,
      decoration: InputDecoration(
        hintText: 'Search food items...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _viewModel.searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  _viewModel.searchMenu('');
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  // Filter menu items by food category
  Widget _buildCategoryFilters() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _viewModel.categories.map((category) {
        final selected = _viewModel.selectedCategory == category;

        return ChoiceChip(
          label: Text(category),
          selected: selected,
          selectedColor: AppColors.primary,
          backgroundColor: Colors.white,
          showCheckmark: false,
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          onSelected: (_) {
            _viewModel.selectCategory(category);
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }).toList(),
    );
  }

  // Clear search and category filters
  void _clearFilters() {
    _searchController.clear();
    _viewModel.clearFilters();
  }

  // Display empty and error states
  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String message,
    String? buttonText,
    VoidCallback? onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 65, color: AppColors.primary),

          const SizedBox(height: 16),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),

          if (buttonText != null && onPressed != null) ...[
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(buttonText),
            ),
          ],
        ],
      ),
    );
  }

  // Display menu items
  Widget _buildMenu() {
    final filteredItems = _viewModel.filteredItems;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: ListView(
          padding: const EdgeInsets.all(20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(
              widget.restaurant.name,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Explore the food menu and prices.',
              style: TextStyle(color: AppColors.textSecondary),
            ),

            const SizedBox(height: 20),

            _buildSearchBar(),

            const SizedBox(height: 14),

            _buildCategoryFilters(),

            const SizedBox(height: 20),

            Text(
              '${filteredItems.length} food items',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            if (!_viewModel.hasMenuItems)
              _buildMessage(
                icon: Icons.restaurant_menu_outlined,
                title: 'Menu Not Available',
                message:
                    'This restaurant has not added '
                    'any food items yet.',
              )
            else if (!_viewModel.hasMatchingItems)
              _buildMessage(
                icon: Icons.search_off_rounded,
                title: 'No Matching Food Items',
                message: 'Try another food name or category.',
                buttonText: 'Clear Filters',
                onPressed: _clearFilters,
              )
            else
              ...filteredItems.map(
                (item) => MenuItemCard(key: ValueKey(item.id), item: item),
              ),

            const SizedBox(height: 20),

            const Text(
              'Prices and food availability may change. '
              'Please contact the restaurant for confirmation.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (!widget.restaurant.isActive) {
      return SingleChildScrollView(
        child: _buildMessage(
          icon: Icons.restaurant_menu_outlined,
          title: 'Restaurant Unavailable',
          message: 'The menu is not currently available.',
        ),
      );
    }

    if (_viewModel.isLoading || _viewModel.status == MenuStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_viewModel.hasError) {
      return Center(
        child: SingleChildScrollView(
          child: _buildMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Unable to Load Menu',
            message: _viewModel.errorMessage,
            buttonText: 'Try Again',
            onPressed: () {
              _refreshMenu();
            },
          ),
        ),
      );
    }

    return _buildMenu();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Restaurant Menu'),
        actions: [
          IconButton(
            tooltip: 'Refresh menu',
            onPressed: widget.restaurant.isActive
                ? () {
                    _refreshMenu();
                  }
                : null,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, child) {
            return _buildBody();
          },
        ),
      ),
    );
  }
}
