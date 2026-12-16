
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/restaurant_model.dart';
import '../models/review_model.dart';
import 'restaurant_rating_badge.dart';
import 'restaurant_opening_status.dart';

class RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;

  final VoidCallback onTap;

  final VoidCallback? onFavoriteTap;

  final bool isFavorite;

  final double? distanceKm;

  // Optional review stream for widget testing
  final Stream<List<ReviewModel>> Function(String)?
  watchReviews;

  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    this.onFavoriteTap,
    this.isFavorite = false,
    this.distanceKm,
    this.watchReviews,
  });

  // Display a placeholder when an image is unavailable
  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 180,

      color: const Color(0xFFFFEDD5),

      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            size: 58,
            color: AppColors.primary,
          ),

          SizedBox(height: 8),

          Text(
            'Restaurant',

            style: TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Display restaurant image
  Widget _buildRestaurantImage() {
    if (!restaurant.hasImage) {
      return _buildImagePlaceholder();
    }

    return Image.network(
      restaurant.imageUrl.trim(),

      width: double.infinity,
      height: 180,

      fit: BoxFit.cover,

      // Display loading indicator
      loadingBuilder: (
          context,
          child,
          loadingProgress,
          ) {
        if (loadingProgress == null) {
          return child;
        }

        final totalBytes =
            loadingProgress.expectedTotalBytes;

        return Container(
          width: double.infinity,
          height: 180,

          color: AppColors.background,

          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,

              value: totalBytes != null &&
                  totalBytes > 0
                  ? loadingProgress
                  .cumulativeBytesLoaded /
                  totalBytes
                  : null,
            ),
          ),
        );
      },

      // Handle image loading errors
      errorBuilder: (
          context,
          error,
          stackTrace,
          ) {
        return _buildImagePlaceholder();
      },
    );
  }

  // Display the restaurant category
  Widget _buildCategory() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),

      decoration: BoxDecoration(
        color: const Color(0xFFFFEDD5),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        restaurant.category,

        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  // Display real-time rating and review count
  Widget _buildRating() {
    return RestaurantRatingBadge(
      key: ValueKey(
        'rating_${restaurant.id}',
      ),

      restaurantId: restaurant.id,

      watchReviews: watchReviews,
    );
  }

  // Display restaurant opening status and hours
  Widget _buildOpeningStatus() {
    return RestaurantOpeningStatusWidget(
      key: ValueKey(
        'opening_status_${restaurant.id}',
      ),

      restaurant: restaurant,

      showHours: true,
    );
  }

  // Display the restaurant distance
  Widget _buildDistance() {
    return Row(
      children: [
        const Icon(
          Icons.near_me_outlined,
          size: 18,
          color: AppColors.primaryDark,
        ),

        const SizedBox(width: 6),

        Flexible(
          child: Text(
            '${distanceKm!.toStringAsFixed(1)} km away',

            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,

      elevation: 2,

      color: AppColors.surface,

      clipBehavior: Clip.antiAlias,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.stretch,

        mainAxisSize: MainAxisSize.min,

        children: [
          // Restaurant image and favorite button
          Stack(
            children: [
              _buildRestaurantImage(),

              if (onFavoriteTap != null)
                Positioned(
                  top: 12,
                  right: 12,

                  child: Material(
                    color: AppColors.surface,

                    shape: const CircleBorder(),

                    elevation: 2,

                    child: IconButton(
                      onPressed: onFavoriteTap,

                      tooltip: isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',

                      icon: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,

                        color: isFavorite
                            ? AppColors.error
                            : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Restaurant information
          Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                // Restaurant name
                Text(
                  restaurant.name,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                // Category and real-time rating
                Wrap(
                  spacing: 12,
                  runSpacing: 8,

                  crossAxisAlignment:
                  WrapCrossAlignment.center,

                  children: [
                    _buildCategory(),
                    _buildRating(),
                  ],
                ),

                const SizedBox(height: 12),

                // Opening status and opening hours
                _buildOpeningStatus(),

                const SizedBox(height: 14),

                // Restaurant address
                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),

                    const SizedBox(width: 6),

                    Expanded(
                      child: Text(
                        restaurant.address,

                        maxLines: 2,

                        overflow:
                        TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),

                // Distance information
                if (distanceKm != null &&
                    distanceKm!.isFinite &&
                    distanceKm! >= 0) ...[
                  const SizedBox(height: 10),

                  _buildDistance(),
                ],

                const SizedBox(height: 12),

                // Restaurant description
                Text(
                  restaurant.description,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 12),

                const Divider(),

                const SizedBox(height: 8),

                // Open restaurant details
                SizedBox(
                  width: double.infinity,

                  child: ElevatedButton(
                    onPressed: onTap,

                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      AppColors.primary,

                      foregroundColor:
                      AppColors.textPrimary,

                      minimumSize:
                      const Size(0, 46),

                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12),
                      ),
                    ),

                    child: const Row(
                      mainAxisAlignment:
                      MainAxisAlignment.center,

                      children: [
                        Flexible(
                          child: Text(
                            'View Details',

                            style: TextStyle(
                              fontWeight:
                              FontWeight.w600,
                            ),
                          ),
                        ),

                        SizedBox(width: 8),

                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
