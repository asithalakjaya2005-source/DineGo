import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/restaurant_repository.dart';

class RestaurantDetailsScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  final RestaurantRepository? repository;

  const RestaurantDetailsScreen({
    super.key,
    required this.restaurant,
    this.repository,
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

  // Restart real-time restaurant monitoring
  void _refreshRestaurant() {
    setState(() {
      _restaurantStream = _repository.watchRestaurantById(
        widget.restaurant.id,
      );
    });
  }

  // Display a placeholder when an image is unavailable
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

  // Display the restaurant image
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

  // Display category information
  Widget _buildCategory(
      RestaurantModel restaurant,
      ) {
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

  // Display rating and review count
  Widget _buildRating(
      RestaurantModel restaurant,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          size: 26,
          color: AppColors.rating,
        ),

        const SizedBox(width: 6),

        Text(
          restaurant.formattedRating,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(width: 6),

        Text(
          '(${restaurant.reviewCount} reviews)',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // Build a reusable information section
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
          crossAxisAlignment: CrossAxisAlignment.start,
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

  // Display the restaurant description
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

  // Display restaurant location information
  Widget _buildLocationSection(
      RestaurantModel restaurant,
      ) {
    return _buildSection(
      title: 'Location',

      icon: Icons.location_on_outlined,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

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

  // Display average restaurant rating
  Widget _buildReviewsSection(
      RestaurantModel restaurant,
      ) {
    final safeRating = restaurant.rating.isFinite
        ? restaurant.rating.clamp(0.0, 5.0).toDouble()
        : 0.0;

    return _buildSection(
      title: 'Ratings and Reviews',

      icon: Icons.reviews_outlined,

      child: Center(
        child: Column(
          children: [
            if (restaurant.hasReviews) ...[
              Text(
                restaurant.formattedRating,
                style: const TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(5, (index) {
                  final remaining = safeRating - index;

                  final IconData starIcon;

                  if (remaining >= 1) {
                    starIcon = Icons.star_rounded;
                  } else if (remaining >= 0.5) {
                    starIcon = Icons.star_half_rounded;
                  } else {
                    starIcon = Icons.star_border_rounded;
                  }

                  return Icon(
                    starIcon,
                    color: AppColors.rating,
                    size: 30,
                  );
                }),
              ),

              const SizedBox(height: 12),

              Text(
                'Based on ${restaurant.reviewCount} '
                    '${restaurant.reviewCount == 1
                    ? 'review'
                    : 'reviews'}',

                textAlign: TextAlign.center,

                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ] else ...[
              const Icon(
                Icons.star_border_rounded,
                size: 65,
                color: AppColors.rating,
              ),

              const SizedBox(height: 12),

              const Text(
                'No ratings yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                '0 customer reviews',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Display complete restaurant information
  Widget _buildRestaurantContent(
      RestaurantModel restaurant,
      ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),

      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 900,
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _buildRestaurantImage(
                  restaurant,
                ),
              ),

              const SizedBox(height: 24),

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

              Wrap(
                spacing: 16,
                runSpacing: 12,

                crossAxisAlignment:
                WrapCrossAlignment.center,

                children: [
                  _buildCategory(restaurant),
                  _buildRating(restaurant),
                ],
              ),

              const SizedBox(height: 24),

              _buildAboutSection(restaurant),

              const SizedBox(height: 18),

              _buildLocationSection(restaurant),

              const SizedBox(height: 18),

              _buildReviewsSection(restaurant),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // Display error or unavailable restaurant information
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

              child: const Text('Back to Restaurants'),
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
            // Handle Firestore errors
            if (snapshot.hasError) {
              return _buildMessageState(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to Load Restaurant',
                message: 'Please check your connection '
                    'and try again.',
                showRetry: true,
              );
            }

            // Display loading state
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              );
            }

            final restaurant = snapshot.data;

            // Handle deleted or inactive restaurants
            if (restaurant == null ||
                !restaurant.isActive) {
              return _buildMessageState(
                icon: Icons.restaurant_menu_rounded,
                title: 'Restaurant Unavailable',
                message: 'This restaurant is currently '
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