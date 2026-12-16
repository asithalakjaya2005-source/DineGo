import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/restaurant_repository.dart';
import '../../services/location_service.dart';
import '../../utils/distance_calculator.dart';
import '../../viewmodels/favorite_viewmodel.dart';
import '../../viewmodels/restaurant_viewmodel.dart';
import '../../widgets/favorite_restaurant_card.dart';
import '../../widgets/restaurant_card.dart';
import 'restaurant_details_screen.dart';

// Store a restaurant with its calculated distance.
class _NearbyRestaurant {
  final RestaurantModel restaurant;
  final double distanceKm;

  const _NearbyRestaurant({
    required this.restaurant,
    required this.distanceKm,
  });
}

class NearbyRestaurantsScreen extends StatefulWidget {
  final LocationService? locationService;
  final RestaurantRepository? restaurantRepository;
  final FavoriteViewModel? favoriteViewModel;

  const NearbyRestaurantsScreen({
    super.key,
    this.locationService,
    this.restaurantRepository,
    this.favoriteViewModel,
  });

  @override
  State<NearbyRestaurantsScreen> createState() =>
      _NearbyRestaurantsScreenState();
}

class _NearbyRestaurantsScreenState
    extends State<NearbyRestaurantsScreen> {
  late final LocationService _locationService;

  late final RestaurantViewModel _restaurantViewModel;

  Position? _currentPosition;

  bool _isLocating = false;

  String? _locationError;

  double _selectedRadius =
      AppConstants.defaultSearchRadiusKm;

  final List<double> _availableRadii = [
    5.0,
    10.0,
    25.0,
    50.0,
  ];

  @override
  void initState() {
    super.initState();

    _locationService =
        widget.locationService ?? LocationService();

    _restaurantViewModel = RestaurantViewModel(
      repository: widget.restaurantRepository,
    );
  }

  @override
  void dispose() {
    _restaurantViewModel.dispose();

    super.dispose();
  }

  // Retrieve the user's current location.
  Future<void> _getCurrentLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
      _locationError = null;
      _currentPosition = null;
    });

    try {
      final position =
      await _locationService.getCurrentLocation();

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLocating = false;
      });
    } on LocationServiceException catch (error) {
      if (!mounted) return;

      setState(() {
        _locationError = error.message;
        _isLocating = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _locationError =
        'Unable to retrieve your location. '
            'Please try again.';

        _isLocating = false;
      });
    }
  }

  // Calculate and filter nearby restaurants.
  List<_NearbyRestaurant> _getNearbyRestaurants() {
    final position = _currentPosition;

    if (position == null) {
      return [];
    }

    final nearbyRestaurants = <_NearbyRestaurant>[];

    for (final restaurant
    in _restaurantViewModel.restaurants) {
      if (!restaurant.isActive) {
        continue;
      }

      final validCoordinates =
      DistanceCalculator.isValidCoordinates(
        restaurant.latitude,
        restaurant.longitude,
      );

      if (!validCoordinates) {
        continue;
      }

      final distance =
      DistanceCalculator.calculateDistance(
        startLatitude: position.latitude,
        startLongitude: position.longitude,
        endLatitude: restaurant.latitude,
        endLongitude: restaurant.longitude,
      );

      final withinRadius =
      DistanceCalculator.isWithinRadius(
        distanceKm: distance,
        radiusKm: _selectedRadius,
      );

      if (withinRadius) {
        nearbyRestaurants.add(
          _NearbyRestaurant(
            restaurant: restaurant,
            distanceKm: distance,
          ),
        );
      }
    }

    // Sort from nearest to farthest restaurant.
    nearbyRestaurants.sort((a, b) {
      final comparison =
      a.distanceKm.compareTo(b.distanceKm);

      if (comparison != 0) {
        return comparison;
      }

      return a.restaurant.id.compareTo(
        b.restaurant.id,
      );
    });

    return nearbyRestaurants;
  }

  // Open the selected restaurant details.
  void _openRestaurantDetails(
      RestaurantModel restaurant,
      ) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            RestaurantDetailsScreen(
              restaurant: restaurant,
            ),
      ),
    );
  }

  // Display the nearby restaurant welcome banner.
  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.location_on_outlined,
            size: 42,
            color: AppColors.textPrimary,
          ),

          SizedBox(height: 16),

          Text(
            'Find restaurants near you',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Discover restaurants based on '
                'your current location.',
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // Display location status and request button.
  Widget _buildLocationSection() {
    final hasLocation = _currentPosition != null;

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  hasLocation
                      ? Icons.check_circle_outline
                      : Icons.my_location_rounded,
                  color: hasLocation
                      ? AppColors.success
                      : AppColors.primary,
                  size: 28,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    hasLocation
                        ? 'Location detected'
                        : 'Your Current Location',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: hasLocation
                          ? AppColors.success
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              hasLocation
                  ? 'Your location is used to calculate '
                  'nearby restaurant distances.'
                  : 'Allow location access to discover '
                  'restaurants near you.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            if (_locationError != null) ...[
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(
                    alpha: 0.08,
                  ),
                  borderRadius:
                  BorderRadius.circular(12),
                ),
                child: Text(
                  _locationError!,
                  style: const TextStyle(
                    color: AppColors.error,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed: _isLocating
                  ? null
                  : _getCurrentLocation,
              icon: _isLocating
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : const Icon(
                Icons.my_location_rounded,
              ),
              label: Text(
                _isLocating
                    ? 'Getting Location...'
                    : hasLocation
                    ? 'Update My Location'
                    : 'Use My Location',
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Your current location is not stored '
                  'in the application database.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Display available search radius options.
  Widget _buildRadiusSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Search Radius',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableRadii.map((radius) {
            final selected =
                _selectedRadius == radius;

            return ChoiceChip(
              label: Text(
                '${radius.toStringAsFixed(0)} km',
              ),
              selected: selected,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
              onSelected: (_) {
                setState(() {
                  _selectedRadius = radius;
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // Display an empty or error state.
  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String message,
    bool showRetry = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 35,
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 65,
            color: AppColors.primary,
          ),

          const SizedBox(height: 16),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),

          if (showRetry) ...[
            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed: () {
                _restaurantViewModel
                    .refreshRestaurants();
              },
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }

  // Display a restaurant card with shared favorites state.
  Widget _buildNearbyRestaurantCard(
      _NearbyRestaurant item,
      ) {
    final favoriteViewModel =
        widget.favoriteViewModel;

    // Preserve compatibility when favorites are not supplied.
    if (favoriteViewModel == null) {
      return RestaurantCard(
        key: ValueKey(item.restaurant.id),
        restaurant: item.restaurant,
        distanceKm: item.distanceKm,
        onTap: () {
          _openRestaurantDetails(item.restaurant);
        },
      );
    }

    return FavoriteRestaurantCard(
      key: ValueKey(item.restaurant.id),
      restaurant: item.restaurant,
      favoriteViewModel: favoriteViewModel,
      distanceKm: item.distanceKm,
      onTap: () {
        _openRestaurantDetails(item.restaurant);
      },
    );
  }

  // Display nearby restaurant results.
  Widget _buildNearbyResults() {
    if (_isLocating) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (_currentPosition == null) {
      return _buildMessage(
        icon: Icons.location_searching_rounded,
        title: 'Find Nearby Restaurants',
        message: 'Use your current location to '
            'discover restaurants in your area.',
      );
    }

    if (_restaurantViewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (_restaurantViewModel.hasError) {
      return _buildMessage(
        icon: Icons.cloud_off_outlined,
        title: 'Unable to Load Restaurants',
        message:
        _restaurantViewModel.errorMessage ??
            'Please try again.',
        showRetry: true,
      );
    }

    final nearbyRestaurants =
    _getNearbyRestaurants();

    if (nearbyRestaurants.isEmpty) {
      return _buildMessage(
        icon: Icons.search_off_rounded,
        title: 'No Nearby Restaurants',
        message: 'No restaurants were found within '
            '${_selectedRadius.toStringAsFixed(0)} km. '
            'Try increasing the search radius.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Nearby Restaurants',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '${nearbyRestaurants.length} '
              '${nearbyRestaurants.length == 1
              ? 'restaurant'
              : 'restaurants'} within '
              '${_selectedRadius.toStringAsFixed(0)} km',
          style: const TextStyle(
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 6),

        const Text(
          'Sorted by nearest distance',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 6),

        const Text(
          'Distances are approximate straight-line '
              'distances, not road distances.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 18),

        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 20.0;

            final columns =
            constraints.maxWidth >= 700 ? 2 : 1;

            final cardWidth =
                (constraints.maxWidth -
                    spacing * (columns - 1)) /
                    columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: nearbyRestaurants.map((item) {
                return SizedBox(
                  key: ValueKey(item.restaurant.id),
                  width: cardWidth,
                  child: _buildNearbyRestaurantCard(
                    item,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _restaurantViewModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,

          appBar: AppBar(
            title: const Text('Nearby Restaurants'),

            actions: [
              IconButton(
                tooltip: 'Refresh restaurants',

                onPressed:
                _restaurantViewModel.isLoading
                    ? null
                    : () {
                  _restaurantViewModel
                      .refreshRestaurants();
                },

                icon: const Icon(
                  Icons.refresh_rounded,
                ),
              ),
            ],
          ),

          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1000,
                ),

                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                    children: [
                      _buildWelcomeBanner(),

                      const SizedBox(height: 20),

                      _buildLocationSection(),

                      const SizedBox(height: 24),

                      _buildRadiusSelector(),

                      const SizedBox(height: 24),

                      _buildNearbyResults(),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}