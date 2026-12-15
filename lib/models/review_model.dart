import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String restaurantId;
  final String userId;
  final String authorName;
  final int rating;
  final String comment;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const int minRating = 1;
  static const int maxRating = 5;
  static const int maxCommentLength = 500;

  const ReviewModel({
    required this.id,
    required this.restaurantId,
    required this.userId,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.createdAt,
    this.updatedAt,
  });

  // Convert a Firestore document into a review
  factory ReviewModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Review document does not exist.');
    }

    return ReviewModel.fromMap(
      id: document.id,
      data: data,
    );
  }

  // Convert map data into a review
  factory ReviewModel.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final rating = data['rating'];

    if (rating is! int || !isValidRating(rating)) {
      throw const FormatException(
        'Invalid review rating.',
      );
    }

    final review = ReviewModel(
      id: id,
      restaurantId: data['restaurantId'] as String,
      userId: data['userId'] as String,
      authorName: data['authorName'] as String,
      rating: rating,
      comment: data['comment'] as String,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );

    if (!review.isValid) {
      throw const FormatException(
        'Invalid review information.',
      );
    }

    return review;
  }

  // Convert Firestore timestamps into DateTime
  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    throw const FormatException(
      'Invalid review timestamp.',
    );
  }

  // Prepare data for creating a new review
  Map<String, dynamic> toCreateMap() {
    if (!isValid) {
      throw StateError('Invalid review information.');
    }

    return {
      'restaurantId': restaurantId,
      'userId': userId,
      'authorName': authorName.trim(),
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Prepare data for updating an existing review
  Map<String, dynamic> toUpdateMap() {
    if (!isValid) {
      throw StateError('Invalid review information.');
    }

    return {
      'rating': rating,
      'comment': comment.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Validate the rating value
  static bool isValidRating(int rating) {
    return rating >= minRating &&
        rating <= maxRating;
  }

  // Validate the review comment
  static bool isValidComment(String comment) {
    final trimmedComment = comment.trim();

    return trimmedComment.isNotEmpty &&
        trimmedComment.length <= maxCommentLength;
  }

  // Check whether the review belongs to the user
  bool isOwnedBy(String currentUserId) {
    return currentUserId.isNotEmpty &&
        userId == currentUserId;
  }

  // Validate the complete review
  bool get isValid {
    return id.trim().isNotEmpty &&
        restaurantId.trim().isNotEmpty &&
        userId.trim().isNotEmpty &&
        authorName.trim().isNotEmpty &&
        id == userId &&
        isValidRating(rating) &&
        isValidComment(comment);
  }

  // Format the rating for display
  String get formattedRating {
    return rating.toStringAsFixed(1);
  }

  // Return the rating description
  String get ratingLabel {
    switch (rating) {
      case 1:
        return 'Very Poor';

      case 2:
        return 'Poor';

      case 3:
        return 'Average';

      case 4:
        return 'Good';

      case 5:
        return 'Excellent';

      default:
        return 'Invalid Rating';
    }
  }

  // Create an updated copy of the review
  ReviewModel copyWith({
    int? rating,
    String? comment,
    DateTime? updatedAt,
  }) {
    return ReviewModel(
      id: id,
      restaurantId: restaurantId,
      userId: userId,
      authorName: authorName,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}