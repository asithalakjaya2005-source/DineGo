import 'package:flutter/material.dart';

import '../../models/restaurant_model.dart';
import '../../viewmodels/favorite_viewmodel.dart';
import '../../widgets/favorite_restaurant_card.dart';

class FavoritesScreen extends StatefulWidget {
  final FavoriteViewModel favoriteViewModel;
  final Stream<List<RestaurantModel>> Function()
  watchRestaurants;
  final ValueChanged<RestaurantModel> onRestaurantTap;

  const FavoritesScreen({
    super.key,
    required this.favoriteViewModel,
    required this.watchRestaurants,
    required this.onRestaurantTap,
  });

  @override
  State<FavoritesScreen> createState() =>
      _FavoritesScreenState();
}

class _FavoritesScreenState
    extends State<FavoritesScreen> {
  static const Color _primaryColor =
  Color(0xFFF97316);

  static const Color _backgroundColor =
  Color(0xFFFFF7ED);

  static const Color _textSecondary =
  Color(0xFF6B7280);

  late Stream<List<RestaurantModel>> _restaurantStream;

  FavoriteViewModel get _favoriteViewModel =>
      widget.favoriteViewModel;

  @override
  void initState() {
    super.initState();

    _restaurantStream = _createRestaurantStream();
  }

  // Create the restaurant stream.
  Stream<List<RestaurantModel>>
  _createRestaurantStream() {
    try {
      return widget.watchRestaurants();
    } catch (error) {
      return Stream<List<RestaurantModel>>.error(
        error,
      );
    }
  }

  // Retry loading restaurant information.
  void _retryRestaurants() {
    setState(() {
      _restaurantStream = _createRestaurantStream();
    });
  }

  // Remove an unavailable restaurant from favorites.
  Future<void> _removeUnavailableFavorite(
      String restaurantId,
      ) async {
    if (!_favoriteViewModel.canToggleFavorite(
      restaurantId,
    )) {
      return;
    }

    final userId = _favoriteViewModel.currentUserId;

    final success =
    await _favoriteViewModel.removeFavorite(
      restaurantId,
    );

    if (!mounted) {
      return;
    }

    if (_favoriteViewModel.currentUserId != userId ||
        !_favoriteViewModel.canAccessFavorites) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Restaurant removed from favorites.'
              : 'Unable to remove favorite. '
              'Please try again.',
        ),
        backgroundColor: success
            ? const Color(0xFF16A34A)
            : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Build the loading state.
  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(
        color: _primaryColor,
      ),
    );
  }

  // Build a reusable error state.
  Widget _buildError({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 65,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 16),
            const Text(
              'Something Went Wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build the empty favorites state.
  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: Color(0xFFFFEDD5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 55,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Favorites Yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Save your favorite restaurants by '
                  'tapping the heart icon.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _textSecondary,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Your saved restaurants will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build a card for an unavailable restaurant.
  Widget _buildUnavailableRestaurant(
      String restaurantId,
      ) {
    final isUpdating =
    _favoriteViewModel.isUpdating(restaurantId);

    return Card(
      color: Colors.white,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDD5),
                borderRadius:
                BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.restaurant,
                color: _primaryColor,
                size: 30,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Restaurant Unavailable',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'This restaurant is no longer '
                        'available.',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isUpdating)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _primaryColor,
                ),
              )
            else
              IconButton(
                tooltip: 'Remove from favorites',
                onPressed:
                _favoriteViewModel.canToggleFavorite(
                  restaurantId,
                )
                    ? () {
                  _removeUnavailableFavorite(
                    restaurantId,
                  );
                }
                    : null,
                icon: const Icon(
                  Icons.favorite,
                  color: Color(0xFFDC2626),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Build the saved restaurants list.
  Widget _buildFavoritesList(
      List<RestaurantModel> restaurants,
      ) {
    final favorites = _favoriteViewModel.favorites;

    final restaurantMap = <String, RestaurantModel>{
      for (final restaurant in restaurants)
        if (restaurant.isActive)
          restaurant.id: restaurant,
    };

    final count = favorites.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            12,
          ),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEDD5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite,
                  color: _primaryColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Saved Restaurants',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      count == 1
                          ? '1 saved restaurant'
                          : '$count saved restaurants',
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              16,
              4,
              16,
              20,
            ),
            itemCount: favorites.length,
            separatorBuilder: (context, index) =>
            const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final favorite = favorites[index];

              final restaurant =
              restaurantMap[favorite.restaurantId];

              if (restaurant == null) {
                return KeyedSubtree(
                  key: ValueKey(favorite.id),
                  child: _buildUnavailableRestaurant(
                    favorite.restaurantId,
                  ),
                );
              }

              return FavoriteRestaurantCard(
                key: ValueKey(restaurant.id),
                restaurant: restaurant,
                favoriteViewModel: _favoriteViewModel,
                onTap: () {
                  widget.onRestaurantTap(restaurant);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // Build the main screen content.
  Widget _buildContent(
      AsyncSnapshot<List<RestaurantModel>> snapshot,
      ) {
    if (!_favoriteViewModel.canAccessFavorites) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Please log in and verify your email '
                'to access favorites.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_favoriteViewModel.isLoading ||
        _favoriteViewModel.status ==
            FavoriteStatus.initial) {
      return _buildLoading();
    }

    if (_favoriteViewModel.hasError) {
      return _buildError(
        message: _favoriteViewModel.loadingError ??
            'Unable to load favorites.',
        onRetry: () {
          _favoriteViewModel.retry();
        },
      );
    }

    if (_favoriteViewModel.isEmpty) {
      return _buildEmptyState();
    }

    if (snapshot.hasError) {
      return _buildError(
        message: 'Unable to load restaurant details.',
        onRetry: _retryRestaurants,
      );
    }

    if (!snapshot.hasData ||
        snapshot.connectionState ==
            ConnectionState.waiting) {
      return _buildLoading();
    }

    return _buildFavoritesList(snapshot.data!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Favorites',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: _backgroundColor,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(
              Icons.favorite,
              color: _primaryColor,
              size: 27,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 760,
            ),
            child: StreamBuilder<List<RestaurantModel>>(
              stream: _restaurantStream,
              builder: (context, snapshot) {
                return ListenableBuilder(
                  listenable: _favoriteViewModel,
                  builder: (context, child) {
                    return _buildContent(snapshot);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}