import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/favorite_model.dart';
import '../repositories/favorite_repository.dart';

enum FavoriteStatus {
  initial,
  loading,
  loaded,
  error,
}

class FavoriteViewModel extends ChangeNotifier {
  final FavoriteRepository _repository;

  FavoriteViewModel({
    FavoriteRepository? repository,
  }) : _repository = repository ?? FavoriteRepository();

  FavoriteStatus _status = FavoriteStatus.initial;

  List<FavoriteModel> _favorites = [];

  final Set<String> _pendingRestaurantIds = {};

  StreamSubscription<List<FavoriteModel>>? _subscription;

  String? _activeUserId;
  String? _loadingError;
  String? _operationError;
  String? _successMessage;

  int _sessionVersion = 0;

  bool _isDisposed = false;

  // State getters.

  FavoriteStatus get status => _status;

  bool get isLoading =>
      _status == FavoriteStatus.loading;

  bool get hasError =>
      _status == FavoriteStatus.error;

  bool get isBusy =>
      isLoading || _pendingRestaurantIds.isNotEmpty;

  bool get canAccessFavorites =>
      _repository.canAccessFavorites;

  String? get currentUserId =>
      _repository.currentUserId;

  String? get loadingError => _loadingError;

  String? get operationError => _operationError;

  String? get errorMessage =>
      _operationError ?? _loadingError;

  String? get successMessage => _successMessage;

  // Check whether the active customer session is valid.

  bool get _hasActiveSession {
    return !_isDisposed &&
        _activeUserId != null &&
        _activeUserId == _repository.currentUserId &&
        _repository.canAccessFavorites;
  }

  // Return an unmodifiable favorites list.

  List<FavoriteModel> get favorites {
    if (!_hasActiveSession) {
      return const [];
    }

    return List<FavoriteModel>.unmodifiable(
      _favorites,
    );
  }

  // Return all saved restaurant IDs.

  Set<String> get favoriteRestaurantIds {
    return Set<String>.unmodifiable(
      favorites.map(
            (favorite) => favorite.restaurantId,
      ),
    );
  }

  int get favoriteCount => favorites.length;

  bool get hasFavorites => favorites.isNotEmpty;

  bool get isEmpty =>
      _status == FavoriteStatus.loaded &&
          _hasActiveSession &&
          favorites.isEmpty;

  // Check whether a restaurant is already saved.

  bool isFavorite(String restaurantId) {
    return favorites.any(
          (favorite) =>
          favorite.matchesRestaurant(restaurantId),
    );
  }

  // Check whether a restaurant operation is running.

  bool isUpdating(String restaurantId) {
    return _hasActiveSession &&
        _pendingRestaurantIds.contains(restaurantId);
  }

  // Check whether the heart button can be used.

  bool canToggleFavorite(String restaurantId) {
    return _hasActiveSession &&
        _status == FavoriteStatus.loaded &&
        FavoriteModel.isValidRestaurantId(
          restaurantId,
        ) &&
        !isUpdating(restaurantId);
  }

  // Notify listeners only when the ViewModel is active.

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Prevent old session updates from changing current data.

  bool _isCurrentSession(
      int version,
      String userId,
      ) {
    return !_isDisposed &&
        version == _sessionVersion &&
        _activeUserId == userId &&
        _repository.currentUserId == userId &&
        _repository.canAccessFavorites;
  }

  // Load favorites and listen to real-time updates.

  Future<void> loadFavorites() async {
    if (_isDisposed) {
      return;
    }

    final version = ++_sessionVersion;

    final oldSubscription = _subscription;
    _subscription = null;

    _favorites = [];
    _pendingRestaurantIds.clear();

    _loadingError = null;
    _operationError = null;
    _successMessage = null;

    _activeUserId = _repository.currentUserId;

    final userId = _activeUserId;

    if (userId == null ||
        !_repository.canAccessFavorites) {
      _activeUserId = null;
      _status = FavoriteStatus.initial;

      _notifySafely();

      await oldSubscription?.cancel();

      return;
    }

    _status = FavoriteStatus.loading;

    _notifySafely();

    try {
      await oldSubscription?.cancel();

      if (!_isCurrentSession(version, userId)) {
        return;
      }

      _subscription = _repository
          .watchFavorites()
          .listen(
            (favorites) {
          if (!_isCurrentSession(version, userId)) {
            return;
          }

          _favorites =
          List<FavoriteModel>.of(favorites);

          _status = FavoriteStatus.loaded;
          _loadingError = null;

          _notifySafely();
        },
        onError: (Object error) {
          if (!_isCurrentSession(version, userId)) {
            return;
          }

          _favorites = [];
          _status = FavoriteStatus.error;

          _loadingError =
          'Unable to load favorites. '
              'Please try again.';

          _notifySafely();
        },
      );
    } catch (_) {
      if (!_isCurrentSession(version, userId)) {
        return;
      }

      _favorites = [];
      _status = FavoriteStatus.error;

      _loadingError =
      'Unable to load favorites. Please try again.';

      _notifySafely();
    }
  }

  // Retry loading favorites.

  Future<void> retry() async {
    await loadFavorites();
  }

  // Add a restaurant to favorites.

  Future<bool> addFavorite(
      String restaurantId,
      ) async {
    return _runOperation(
      restaurantId: restaurantId,
      shouldAdd: true,
    );
  }

  // Remove a restaurant from favorites.

  Future<bool> removeFavorite(
      String restaurantId,
      ) async {
    return _runOperation(
      restaurantId: restaurantId,
      shouldAdd: false,
    );
  }

  // Toggle the favorite status using the heart button.

  Future<bool> toggleFavorite(
      String restaurantId,
      ) async {
    if (isFavorite(restaurantId)) {
      return removeFavorite(restaurantId);
    }

    return addFavorite(restaurantId);
  }

  // Handle favorite operations and prevent repeated taps.

  Future<bool> _runOperation({
    required String restaurantId,
    required bool shouldAdd,
  }) async {
    if (_isDisposed) {
      return false;
    }

    if (!_hasActiveSession) {
      _operationError =
      'Please log in and verify your email.';

      _successMessage = null;

      _notifySafely();

      return false;
    }

    if (!FavoriteModel.isValidRestaurantId(
      restaurantId,
    )) {
      _operationError = 'Invalid restaurant ID.';
      _successMessage = null;

      _notifySafely();

      return false;
    }

    if (!canToggleFavorite(restaurantId)) {
      return false;
    }

    final userId = _activeUserId!;
    final version = _sessionVersion;

    _pendingRestaurantIds.add(restaurantId);

    _operationError = null;
    _successMessage = null;

    _notifySafely();

    try {
      if (shouldAdd) {
        await _repository.addFavorite(
          restaurantId,
        );
      } else {
        await _repository.removeFavorite(
          restaurantId,
        );
      }

      if (!_isCurrentSession(version, userId)) {
        return false;
      }

      _successMessage = shouldAdd
          ? 'Restaurant added to favorites.'
          : 'Restaurant removed from favorites.';

      return true;
    } catch (_) {
      if (!_isCurrentSession(version, userId)) {
        return false;
      }

      _operationError = shouldAdd
          ? 'Unable to add favorite. Please try again.'
          : 'Unable to remove favorite. Please try again.';

      return false;
    } finally {
      if (_isCurrentSession(version, userId)) {
        _pendingRestaurantIds.remove(restaurantId);

        _notifySafely();
      }
    }
  }

  // Clear the current operation error.

  void clearError() {
    if (_isDisposed) {
      return;
    }

    _operationError = null;

    _notifySafely();
  }

  // Clear the current success message.

  void clearSuccessMessage() {
    if (_isDisposed) {
      return;
    }

    _successMessage = null;

    _notifySafely();
  }

  // Clear operation messages.

  void clearMessages() {
    if (_isDisposed) {
      return;
    }

    _operationError = null;
    _successMessage = null;

    _notifySafely();
  }

  // Clear all favorite data when the customer logs out.

  Future<void> clearFavorites() async {
    if (_isDisposed) {
      return;
    }

    _sessionVersion++;

    final oldSubscription = _subscription;
    _subscription = null;

    _favorites = [];
    _pendingRestaurantIds.clear();

    _activeUserId = null;

    _status = FavoriteStatus.initial;

    _loadingError = null;
    _operationError = null;
    _successMessage = null;

    _notifySafely();

    await oldSubscription?.cancel();
  }

  // Release resources when the ViewModel is destroyed.

  @override
  void dispose() {
    _isDisposed = true;

    _sessionVersion++;

    unawaited(_subscription?.cancel());

    _subscription = null;

    _favorites = [];
    _pendingRestaurantIds.clear();

    _activeUserId = null;

    super.dispose();
  }
}