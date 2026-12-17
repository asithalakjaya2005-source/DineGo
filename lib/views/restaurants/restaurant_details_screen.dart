import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/restaurant_repository.dart';
import '../../widgets/restaurant_contact_section.dart';
import '../../widgets/restaurant_reviews_section.dart';
import '../../widgets/restaurant_opening_status.dart';

import 'restaurant_menu_screen.dart';
import 'restaurant_delivery_methods_screen.dart';

class RestaurantDetailsScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final RestaurantRepository? repository;
  final Widget Function(RestaurantModel)? reviewsBuilder;

  const RestaurantDetailsScreen({
    super.key,
    required this.restaurant,
    this.repository,
    this.reviewsBuilder,
  });

  @override
  State<RestaurantDetailsScreen> createState() =>
      _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState
    extends State<RestaurantDetailsScreen> {
  late final RestaurantRepository _repository;

  late Stream<RestaurantModel?> _restaurantStream;

  @override
  void initState() {
    super.initState();

    _repository =
        widget.repository ?? RestaurantRepository();

    _restaurantStream = _repository.watchRestaurantById(
      widget.restaurant.id,
    );
  }

  // Refresh restaurant information.
  void _refreshRestaurant() {
    setState(() {
      _restaurantStream =
          _repository.watchRestaurantById(
            widget.restaurant.id,
          );
    });
  }

  // Display a placeholder when an image is unavailable.
  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 260,
      color: const Color(0xFFFFEDD5),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            size: 85,
            color: AppColors.primary,
          ),

          SizedBox(height: 12),

          Text(
            'Restaurant',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Display the restaurant image.
  Widget _buildRestaurantImage(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasImage) {
      return _buildImagePlaceholder();
    }

    return Image.network(
      restaurant.imageUrl.trim(),
      width: double.infinity,
      height: 260,
      fit: BoxFit.cover,
      loadingBuilder: (
          context,
          child,
          loadingProgress,
          ) {
        if (loadingProgress == null) {
          return child;
        }

        return Container(
          width: double.infinity,
          height: 260,
          color: AppColors.background,
          child: const Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,
            ),
          ),
        );
      },
      errorBuilder: (
          context,
          error,
          stackTrace,
          ) {
        return _buildImagePlaceholder();
      },
    );
  }

  // Display the food category.
  Widget _buildCategory(RestaurantModel restaurant) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEDD5),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        restaurant.category,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  // Reusable information section.
  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: AppColors.primaryDark,
                  size: 25,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            child,
          ],
        ),
      ),
    );
  }

  // Display an individual opening hours row.
  Widget _buildOpeningHoursRow({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 19,
          color: AppColors.primaryDark,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),

        const SizedBox(width: 12),

        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // Display opening hours and current status.
  Widget _buildOpeningHoursSection(
      RestaurantModel restaurant,
      ) {
    return _buildSection(
      title: 'Opening Hours',
      icon: Icons.access_time_rounded,
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          RestaurantOpeningStatusWidget(
            key: ValueKey(
              'details_opening_${restaurant.id}',
            ),
            restaurant: restaurant,
            showHours: false,
          ),

          const SizedBox(height: 16),

          if (restaurant.hasOpeningHours) ...[
            const Divider(),

            const SizedBox(height: 10),

            _buildOpeningHoursRow(
              label: 'Opening Time',
              value: restaurant.formattedOpeningTime,
              icon: Icons.wb_sunny_outlined,
            ),

            const SizedBox(height: 16),

            _buildOpeningHoursRow(
              label: 'Closing Time',
              value: restaurant.formattedClosingTime,
              icon: Icons.nights_stay_outlined,
            ),

            const SizedBox(height: 10),

            const Divider(),

            const SizedBox(height: 8),

            const Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: AppColors.textSecondary,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Open daily · Sri Lanka Time',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const Text(
              'Opening hours are currently not available.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Open the restaurant menu.
  void _openRestaurantMenu(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.isActive) {
      return;
    }

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            RestaurantMenuScreen(
              restaurant: restaurant,
            ),
      ),
    );
  }

  // Display the menu navigation button.
  Widget _buildMenuButton(
      RestaurantModel restaurant,
      ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: restaurant.isActive
            ? () => _openRestaurantMenu(restaurant)
            : null,
        icon: const Icon(
          Icons.restaurant_menu_rounded,
          size: 24,
        ),
        label: const Text(
          'View Menu & Prices',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // Open available delivery methods for this restaurant.
  void _openRestaurantDeliveryMethods(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.isActive) {
      return;
    }

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            RestaurantDeliveryMethodsScreen(
              restaurant: restaurant,
            ),
      ),
    );
  }

  // Display the delivery methods navigation button.
  Widget _buildDeliveryMethodsButton(
      RestaurantModel restaurant,
      ) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: restaurant.isActive
            ? () => _openRestaurantDeliveryMethods(
          restaurant,
        )
            : null,
        icon: const Icon(
          Icons.delivery_dining_rounded,
          size: 24,
        ),
        label: const Text(
          'View Delivery Methods',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(0, 52),
          side: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // Display the restaurant description.
  Widget _buildAboutSection(
      RestaurantModel restaurant,
      ) {
    return _buildSection(
      title: 'About Restaurant',
      icon: Icons.info_outline_rounded,
      child: Text(
        restaurant.description.trim().isEmpty
            ? 'No description available.'
            : restaurant.description,
        style: const TextStyle(
          fontSize: 15,
          height: 1.6,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  // Display the restaurant address.
  Widget _buildLocationSection(
      RestaurantModel restaurant,
      ) {
    return _buildSection(
      title: 'Location',
      icon: Icons.location_on_outlined,
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'Restaurant Address',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            restaurant.address,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // Display customer ratings and reviews.
  Widget _buildReviewsSection(
      RestaurantModel restaurant,
      ) {
    final reviewsBuilder = widget.reviewsBuilder;

    if (reviewsBuilder != null) {
      return reviewsBuilder(restaurant);
    }

    return RestaurantReviewsSection(
      key: ValueKey('reviews_${restaurant.id}'),
      restaurantId: restaurant.id,
      restaurantName: restaurant.name,
    );
  }

  // Display all restaurant information.
  Widget _buildRestaurantContent(
      RestaurantModel restaurant,
      ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      keyboardDismissBehavior:
      ScrollViewKeyboardDismissBehavior.onDrag,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 900,
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.stretch,
            children: [
              // Restaurant image.
              ClipRRect(
                borderRadius:
                BorderRadius.circular(22),
                child: _buildRestaurantImage(
                  restaurant,
                ),
              ),

              const SizedBox(height: 24),

              // Restaurant name.
              Text(
                restaurant.name,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),

              const SizedBox(height: 16),

              // Restaurant category.
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment:
                WrapCrossAlignment.center,
                children: [
                  _buildCategory(restaurant),
                ],
              ),

              const SizedBox(height: 24),

              // Opening hours.
              _buildOpeningHoursSection(
                restaurant,
              ),

              const SizedBox(height: 18),

              // Restaurant food menu.
              _buildMenuButton(restaurant),

              const SizedBox(height: 12),

              // Restaurant delivery methods.
              _buildDeliveryMethodsButton(
                restaurant,
              ),

              const SizedBox(height: 18),

              // Restaurant description.
              _buildAboutSection(restaurant),

              const SizedBox(height: 18),

              // Restaurant location.
              _buildLocationSection(restaurant),

              const SizedBox(height: 18),

              // Contact information and directions.
              RestaurantContactSection(
                key: ValueKey(
                  'contact_${restaurant.id}',
                ),
                restaurant: restaurant,
              ),

              const SizedBox(height: 24),

              // Ratings and reviews.
              _buildReviewsSection(restaurant),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // Display errors and unavailable restaurant states.
  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String message,
    required bool showRetry,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 75,
              color: AppColors.primary,
            ),

            const SizedBox(height: 20),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 24),

            if (showRetry)
              ElevatedButton.icon(
                onPressed: _refreshRestaurant,
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
                label: const Text('Try Again'),
              ),

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text(
                'Back to Restaurants',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Restaurant Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh restaurant',
            onPressed: _refreshRestaurant,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<RestaurantModel?>(
          stream: _restaurantStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildMessageState(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to Load Restaurant',
                message:
                'Please check your connection '
                    'and try again.',
                showRetry: true,
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            final restaurant = snapshot.data;

            if (restaurant == null ||
                !restaurant.isActive) {
              return _buildMessageState(
                icon: Icons.restaurant_menu_rounded,
                title: 'Restaurant Unavailable',
                message:
                'This restaurant is currently '
                    'unavailable.',
                showRetry: true,
              );
            }

            return _buildRestaurantContent(
              restaurant,
            );
          },
        ),
      ),
    );
  }
}