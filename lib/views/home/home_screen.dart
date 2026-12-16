import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/restaurant_repository.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/favorite_viewmodel.dart';
import '../../viewmodels/restaurant_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_message.dart';
import '../../widgets/favorite_restaurant_card.dart';
import '../favorites/favorites_screen.dart';
import '../restaurants/restaurant_details_screen.dart';
import '../restaurants/nearby_restaurants_screen.dart';

class HomeScreen extends StatefulWidget {
  final AuthViewModel viewModel;

  const HomeScreen({super.key, required this.viewModel});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final RestaurantRepository _restaurantRepository;
  late final RestaurantViewModel _restaurantViewModel;
  late final FavoriteViewModel _favoriteViewModel;

  String? _favoriteSessionUserId;

  final _searchController = TextEditingController();

  AuthViewModel get _authViewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();

    _restaurantRepository = RestaurantRepository();
    _restaurantViewModel = RestaurantViewModel();
    _favoriteViewModel = FavoriteViewModel();

    _authViewModel.addListener(_syncFavoriteSession);

    _syncFavoriteSession();
  }

  // Keep favorites scoped to the authenticated customer.
  void _syncFavoriteSession() {
    final profileUid = _authViewModel.userProfile?.uid;
    final authUid = _favoriteViewModel.currentUserId;

    final String? nextUserId =
        _favoriteViewModel.canAccessFavorites &&
            profileUid != null &&
            profileUid == authUid
        ? profileUid
        : null;

    if (nextUserId == _favoriteSessionUserId) return;

    _favoriteSessionUserId = nextUserId;

    if (nextUserId == null) {
      unawaited(_favoriteViewModel.clearFavorites());
    } else {
      unawaited(_favoriteViewModel.loadFavorites());
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_syncFavoriteSession);

      _authViewModel.addListener(_syncFavoriteSession);

      _syncFavoriteSession();
    }
  }

  @override
  void dispose() {
    _authViewModel.removeListener(_syncFavoriteSession);

    _favoriteViewModel.dispose();
    _searchController.dispose();
    _restaurantViewModel.dispose();

    super.dispose();
  }

  // Clear restaurant search and category filters.
  void _clearFilters() {
    _searchController.clear();

    _restaurantViewModel.clearFilters();

    FocusScope.of(context).unfocus();
  }

  // Display logout confirmation.
  Future<void> _confirmLogout() async {
    if (_authViewModel.isBusy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Sign Out',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _authViewModel.logout();

      if (mounted) {
        _syncFavoriteSession();
      }
    }
  }

  // Display current user account information.
  Future<void> _showProfile() async {
    if (_authViewModel.isBusy) return;

    final profile = _authViewModel.userProfile;

    if (profile == null) return;

    final editRequested = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Account Information'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.primary,
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 42,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Full Name',
                style: TextStyle(color: AppColors.textSecondary),
              ),

              Text(
                profile.fullName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Email Address',
                style: TextStyle(color: AppColors.textSecondary),
              ),

              Text(profile.email),

              const SizedBox(height: 16),

              const Text(
                'Account Status: Signed in',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Edit Profile'),
            ),
          ],
        );
      },
    );

    if (editRequested == true && mounted) {
      await _editProfile();
    }
  }

  // Edit the user's full name.
  Future<void> _editProfile() async {
    if (_authViewModel.isBusy) return;

    final profile = _authViewModel.userProfile;

    if (profile == null) return;

    final formKey = GlobalKey<FormState>();

    final originalName = profile.fullName;

    String fullName = originalName;

    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: Form(
            key: formKey,
            child: TextFormField(
              initialValue: originalName,
              maxLength: AppConstants.maxFullNameLength,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: Validators.validateFullName,
              onChanged: (value) {
                fullName = value;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, fullName.trim());
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (!mounted ||
        updatedName == null ||
        _authViewModel.isBusy ||
        _authViewModel.userProfile?.uid != profile.uid) {
      return;
    }

    if (updatedName == originalName) return;

    final success = await _authViewModel.updateFullName(updatedName);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  // Navigate to nearby restaurants screen.
  void _openNearbyRestaurants() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => NearbyRestaurantsScreen(
          favoriteViewModel: _favoriteViewModel,
        ),
      ),
    );
  }

  // Open the saved restaurants screen.
  void _openFavorites() {
    if (_authViewModel.isBusy ||
        !_favoriteViewModel.canAccessFavorites ||
        _favoriteSessionUserId == null) {
      return;
    }

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => FavoritesScreen(
          favoriteViewModel: _favoriteViewModel,
          watchRestaurants: _restaurantRepository.watchRestaurants,
          onRestaurantTap: _showRestaurantDetails,
        ),
      ),
    );
  }

  // Navigate to the restaurant details screen.
  void _showRestaurantDetails(RestaurantModel restaurant) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => RestaurantDetailsScreen(restaurant: restaurant),
      ),
    );
  }

  // Display the welcome banner.
  Widget _buildWelcomeBanner() {
    final name = _authViewModel.userProfile?.fullName ?? 'User';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.restaurant_menu_rounded,
            size: 42,
            color: AppColors.textPrimary,
          ),

          const SizedBox(height: 16),

          Text(
            'Hello, $name!',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Discover your next favourite restaurant.',
            style: TextStyle(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            AppConstants.appTagline,
            style: TextStyle(fontSize: 15, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  // Display restaurant search input.
  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onChanged: _restaurantViewModel.setSearchQuery,
      onSubmitted: (_) {
        FocusScope.of(context).unfocus();
      },
      decoration: InputDecoration(
        hintText: 'Search restaurants...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _restaurantViewModel.searchQuery.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();

                  _restaurantViewModel.setSearchQuery('');
                },
                icon: const Icon(Icons.close_rounded),
              )
            : null,
      ),
    );
  }

  // Display nearby restaurants navigation button.
  Widget _buildNearbyRestaurantsButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _openNearbyRestaurants,
        icon: const Icon(Icons.near_me_rounded),
        label: const Text(
          'Find Nearby Restaurants',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // Display favorites navigation and saved count.
  Widget _buildFavoritesButton() {
    return ListenableBuilder(
      listenable: _favoriteViewModel,
      builder: (context, child) {
        final status = _favoriteViewModel.status;

        final count = _favoriteViewModel.favoriteCount;

        final canOpen =
            !_authViewModel.isBusy &&
            _favoriteSessionUserId != null &&
            _favoriteViewModel.canAccessFavorites;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: canOpen ? _openFavorites : null,
              icon: Icon(count > 0 ? Icons.favorite : Icons.favorite_border),
              label: Text(
                status == FavoriteStatus.loaded
                    ? 'My Favorites ($count)'
                    : 'My Favorites',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size(0, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            if (_favoriteViewModel.isLoading) ...[
              const SizedBox(height: 8),

              const LinearProgressIndicator(color: AppColors.primary),
            ],

            if (_favoriteViewModel.hasError) ...[
              const SizedBox(height: 8),

              ErrorMessage(message: _favoriteViewModel.loadingError),

              TextButton.icon(
                onPressed: canOpen ? () => _favoriteViewModel.retry() : null,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry Favorites'),
              ),
            ],
          ],
        );
      },
    );
  }

  // Display available restaurant categories.
  Widget _buildCategories() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _restaurantViewModel.categories.map((category) {
          final selected = _restaurantViewModel.selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(category),
              selected: selected,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.border,
              ),
              onSelected: (_) {
                _restaurantViewModel.setCategory(category);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // Display section heading and refresh button.
  Widget _buildRestaurantHeading() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Discover Restaurants',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),

        IconButton(
          tooltip: 'Refresh restaurants',
          onPressed: _restaurantViewModel.isLoading
              ? null
              : () {
                  _restaurantViewModel.refreshRestaurants();
                },
          icon: const Icon(Icons.refresh_rounded, color: AppColors.primaryDark),
        ),
      ],
    );
  }

  // Display loading state.
  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          CircularProgressIndicator(color: AppColors.primary),

          SizedBox(height: 20),

          Text(
            'Loading restaurants...',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // Display error state and retry button.
  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 65,
            color: AppColors.error,
          ),

          const SizedBox(height: 16),

          const Text(
            'Unable to Load Restaurants',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          ErrorMessage(message: _restaurantViewModel.errorMessage),

          const SizedBox(height: 20),

          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: CustomButton(
              text: 'Try Again',
              icon: Icons.refresh_rounded,
              onPressed: () {
                _restaurantViewModel.refreshRestaurants();
              },
            ),
          ),
        ],
      ),
    );
  }

  // Display empty database or search results.
  Widget _buildEmptyState({required bool noSearchResults}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(
            noSearchResults
                ? Icons.search_off_rounded
                : Icons.restaurant_menu_rounded,
            size: 72,
            color: AppColors.primary,
          ),

          const SizedBox(height: 18),

          Text(
            noSearchResults
                ? 'No Restaurants Found'
                : 'No Restaurants Available',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            noSearchResults
                ? 'Try another search or food category.'
                : 'New restaurants will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),

          const SizedBox(height: 20),

          if (noSearchResults)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: CustomButton(
                text: 'Clear Filters',
                icon: Icons.filter_alt_off_outlined,
                onPressed: _clearFilters,
              ),
            ),
        ],
      ),
    );
  }

  // Display a responsive restaurant card layout.
  Widget _buildRestaurantList() {
    final restaurants = _restaurantViewModel.filteredRestaurants;

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 20.0;

        final int columns;

        if (constraints.maxWidth >= 980) {
          columns = 3;
        } else if (constraints.maxWidth >= 640) {
          columns = 2;
        } else {
          columns = 1;
        }

        final cardWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: restaurants.map((restaurant) {
            return SizedBox(
              width: cardWidth,
              child: FavoriteRestaurantCard(
                key: ValueKey(restaurant.id),
                restaurant: restaurant,
                favoriteViewModel: _favoriteViewModel,
                onTap: () {
                  _showRestaurantDetails(restaurant);
                },
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // Select the correct restaurant display state.
  Widget _buildRestaurantContent() {
    if (_restaurantViewModel.isLoading) {
      return _buildLoadingState();
    }

    if (_restaurantViewModel.hasError) {
      return _buildErrorState();
    }

    if (_restaurantViewModel.isEmpty) {
      return _buildEmptyState(noSearchResults: false);
    }

    if (_restaurantViewModel.hasNoSearchResults) {
      return _buildEmptyState(noSearchResults: true);
    }

    return _buildRestaurantList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authViewModel,
      builder: (context, child) {
        return ListenableBuilder(
          listenable: _restaurantViewModel,
          builder: (context, child) {
            final restaurantCount =
                _restaurantViewModel.filteredRestaurants.length;

            return Scaffold(
              backgroundColor: AppColors.background,

              appBar: AppBar(
                automaticallyImplyLeading: false,

                title: const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Dine',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                      TextSpan(
                        text: 'Go',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),

                actions: [
                  IconButton(
                    tooltip: 'My Profile',
                    onPressed: _authViewModel.isBusy ? null : _showProfile,
                    icon: const Icon(Icons.account_circle_outlined, size: 27),
                  ),

                  IconButton(
                    tooltip: 'Sign Out',
                    onPressed: _authViewModel.isBusy ? null : _confirmLogout,
                    icon: const Icon(Icons.logout_rounded),
                  ),

                  const SizedBox(width: 8),
                ],
              ),

              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),

                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,

                      padding: const EdgeInsets.all(20),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,

                        children: [
                          _buildWelcomeBanner(),

                          const SizedBox(height: 24),

                          if (_authViewModel.isBusy) ...[
                            const LinearProgressIndicator(),

                            const SizedBox(height: 16),
                          ],

                          if (_authViewModel.errorMessage != null) ...[
                            ErrorMessage(
                              message: _authViewModel.errorMessage,
                              onDismiss: _authViewModel.clearError,
                            ),

                            const SizedBox(height: 16),
                          ],

                          // Restaurant search bar.
                          _buildSearchBar(),

                          const SizedBox(height: 16),

                          // Nearby restaurants button.
                          _buildNearbyRestaurantsButton(),

                          const SizedBox(height: 12),

                          // Saved restaurants button.
                          _buildFavoritesButton(),

                          const SizedBox(height: 24),

                          const Text(
                            'Categories',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 12),

                          _buildCategories(),

                          const SizedBox(height: 24),

                          _buildRestaurantHeading(),

                          if (!_restaurantViewModel.isLoading &&
                              !_restaurantViewModel.hasError)
                            Text(
                              '$restaurantCount '
                              '${restaurantCount == 1 ? 'restaurant' : 'restaurants'} found',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),

                          if (_restaurantViewModel.hasActiveFilters)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Clear Filters'),
                              ),
                            ),

                          const SizedBox(height: 16),

                          _buildRestaurantContent(),

                          const SizedBox(height: 32),

                          const Text(
                            'DineGo · Version '
                            '${AppConstants.appVersion}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
