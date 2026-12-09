class AppConstants {
  AppConstants._();

  // Application information
  static const String appName = 'DineGo';
  static const String appTagline =
      'Discover. Dine. Review.';
  static const String appVersion = '1.0.0';

  // Firestore collections
  static const String usersCollection = 'users';
  static const String restaurantsCollection = 'restaurants';
  static const String reviewsCollection = 'reviews';
  static const String favoritesCollection = 'favorites';

  // Validation settings
  static const int minPasswordLength = 6;
  static const int maxFullNameLength = 50;
  static const int maxReviewLength = 500;

  // Restaurant discovery settings
  static const double defaultSearchRadiusKm = 10.0;
  static const double minRating = 1.0;
  static const double maxRating = 5.0;
}