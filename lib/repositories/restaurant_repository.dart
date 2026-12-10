import '../models/restaurant_model.dart';
import '../services/restaurant_service.dart';

class RestaurantRepository {
  final RestaurantService _restaurantService;

  RestaurantRepository({
    RestaurantService? restaurantService,
  }) : _restaurantService =
      restaurantService ?? RestaurantService();

  // Retrieve all active restaurants
  Future<List<RestaurantModel>> getRestaurants() async {
    final restaurants =
    await _restaurantService.getRestaurants();

    return _sortRestaurants(restaurants);
  }

  // Monitor restaurant data in real time
  Stream<List<RestaurantModel>> watchRestaurants() {
    return _restaurantService.watchRestaurants().map(
          (restaurants) {
        return _sortRestaurants(restaurants);
      },
    );
  }

  // Retrieve a restaurant by ID
  Future<RestaurantModel?> getRestaurantById(
      String restaurantId,
      ) {
    return _restaurantService.getRestaurantById(
      restaurantId,
    );
  }

  // Monitor an individual restaurant
  Stream<RestaurantModel?> watchRestaurantById(
      String restaurantId,
      ) {
    return _restaurantService.watchRestaurantById(
      restaurantId,
    );
  }

  // Retrieve restaurants by category
  Future<List<RestaurantModel>> getRestaurantsByCategory(
      String category,
      ) async {
    final restaurants = await getRestaurants();

    final selectedCategory =
    category.trim().toLowerCase();

    if (selectedCategory.isEmpty ||
        selectedCategory == 'all') {
      return restaurants;
    }

    return restaurants.where((restaurant) {
      return restaurant.category.trim().toLowerCase() ==
          selectedCategory;
    }).toList();
  }

  // Search restaurants by name, category or address
  Future<List<RestaurantModel>> searchRestaurants(
      String query,
      ) async {
    final restaurants = await getRestaurants();

    final searchQuery = query.trim().toLowerCase();

    if (searchQuery.isEmpty) {
      return restaurants;
    }

    return restaurants.where((restaurant) {
      return restaurant.name
          .toLowerCase()
          .contains(searchQuery) ||
          restaurant.category
              .toLowerCase()
              .contains(searchQuery) ||
          restaurant.address
              .toLowerCase()
              .contains(searchQuery);
    }).toList();
  }

  // Retrieve available restaurant categories
  Future<List<String>> getCategories() async {
    final restaurants = await getRestaurants();

    final categoriesByKey = <String, String>{};

    for (final restaurant in restaurants) {
      final category = restaurant.category.trim();

      if (category.isNotEmpty &&
          category.toLowerCase() != 'all') {
        categoriesByKey.putIfAbsent(
          category.toLowerCase(),
              () => category,
        );
      }
    }

    final categories = categoriesByKey.values.toList();

    categories.sort(
          (a, b) => a.toLowerCase().compareTo(
        b.toLowerCase(),
      ),
    );

    return ['All', ...categories];
  }

  // Retrieve highly rated restaurants
  Future<List<RestaurantModel>>
  getTopRatedRestaurants({
    int limit = 10,
  }) async {
    if (limit <= 0) {
      throw ArgumentError(
        'Limit must be greater than zero.',
      );
    }

    final restaurants = await getRestaurants();

    final ratedRestaurants = restaurants.where(
          (restaurant) => restaurant.hasReviews,
    ).toList();

    return ratedRestaurants.take(limit).toList();
  }

  // Sort restaurants by rating and review count
  List<RestaurantModel> _sortRestaurants(
      List<RestaurantModel> restaurants,
      ) {
    final sortedRestaurants =
    List<RestaurantModel>.from(restaurants);

    sortedRestaurants.sort((a, b) {
      final ratingComparison =
      b.rating.compareTo(a.rating);

      if (ratingComparison != 0) {
        return ratingComparison;
      }

      final reviewComparison =
      b.reviewCount.compareTo(a.reviewCount);

      if (reviewComparison != 0) {
        return reviewComparison;
      }

      final nameComparison = a.name.toLowerCase().compareTo(
        b.name.toLowerCase(),
      );

      if (nameComparison != 0) {
        return nameComparison;
      }

      return a.id.compareTo(b.id);
    });

    return sortedRestaurants;
  }
}