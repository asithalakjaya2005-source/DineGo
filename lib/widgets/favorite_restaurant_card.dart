import 'package:flutter/material.dart';

import '../models/restaurant_model.dart';
import '../viewmodels/favorite_viewmodel.dart';
import 'restaurant_card.dart';

class FavoriteRestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  final FavoriteViewModel favoriteViewModel;
  final VoidCallback onTap;
  final double? distanceKm;

  const FavoriteRestaurantCard({
    super.key,
    required this.restaurant,
    required this.favoriteViewModel,
    required this.onTap,
    this.distanceKm,
  });

  // Add or remove a restaurant from favorites.
  Future<void> _toggleFavorite(
      BuildContext context,
      ) async {
    final restaurantId = restaurant.id;

    // Prevent operations while loading or updating.
    if (!favoriteViewModel.canToggleFavorite(
      restaurantId,
    )) {
      return;
    }

    final userId = favoriteViewModel.currentUserId;

    final wasFavorite = favoriteViewModel.isFavorite(
      restaurantId,
    );

    final success =
    await favoriteViewModel.toggleFavorite(
      restaurantId,
    );

    // Check whether the widget is still active.
    if (!context.mounted) {
      return;
    }

    // Prevent messages from appearing in another session.
    if (favoriteViewModel.currentUserId != userId ||
        !favoriteViewModel.canAccessFavorites) {
      return;
    }

    final String message;

    if (success) {
      message = wasFavorite
          ? 'Restaurant removed from favorites.'
          : 'Restaurant added to favorites.';
    } else {
      message = wasFavorite
          ? 'Unable to remove favorite. Please try again.'
          : 'Unable to add favorite. Please try again.';
    }

    final messenger = ScaffoldMessenger.maybeOf(
      context,
    );

    messenger?.hideCurrentSnackBar();

    messenger?.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success
                  ? Icons.check_circle_outline
                  : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message),
            ),
          ],
        ),
        backgroundColor: success
            ? const Color(0xFF16A34A)
            : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: favoriteViewModel,
      builder: (context, child) {
        final isFavorite =
        favoriteViewModel.isFavorite(
          restaurant.id,
        );

        return RestaurantCard(
          restaurant: restaurant,
          onTap: onTap,
          distanceKm: distanceKm,
          isFavorite: isFavorite,
          onFavoriteTap: () {
            _toggleFavorite(context);
          },
        );
      },
    );
  }
}