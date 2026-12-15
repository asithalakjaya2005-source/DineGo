import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final ValueChanged<int>? onRatingChanged;
  final bool enabled;
  final bool showRatingValue;

  const StarRating({
    super.key,
    required this.rating,
    this.size = 24,
    this.onRatingChanged,
    this.enabled = true,
    this.showRatingValue = false,
  });

  static const int _maximumRating = 5;

  // Keep the displayed rating within the valid range
  double get _safeRating {
    if (!rating.isFinite) {
      return 0.0;
    }

    return rating.clamp(0.0, 5.0).toDouble();
  }

  // Build a full, partial or empty star
  Widget _buildStar(int index) {
    final fill = (_safeRating - index)
        .clamp(0.0, 1.0)
        .toDouble();

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Icon(
            Icons.star_border_rounded,
            size: size,
            color: AppColors.rating,
          ),

          if (fill > 0)
            ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: fill,
                child: Icon(
                  Icons.star_rounded,
                  size: size,
                  color: AppColors.rating,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Build a selectable star for review forms
  Widget _buildInteractiveStar(int index) {
    final selectedRating = index + 1;

    return IconButton(
      onPressed: enabled
          ? () {
        onRatingChanged?.call(selectedRating);
      }
          : null,

      tooltip: selectedRating == 1
          ? '1 star'
          : '$selectedRating stars',

      iconSize: size,

      padding: const EdgeInsets.all(4),

      icon: _buildStar(index),
    );
  }

  // Build a read-only rating display
  Widget _buildDisplayRating() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        _maximumRating,
            (index) => _buildStar(index),
      ),
    );
  }

  // Build an interactive rating selector
  Widget _buildRatingSelector() {
    return Wrap(
      alignment: WrapAlignment.center,
      children: List.generate(
        _maximumRating,
            (index) => _buildInteractiveStar(index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInteractive = onRatingChanged != null;

    return Semantics(
      label: isInteractive
          ? 'Select restaurant rating'
          : 'Restaurant rating',

      value:
      '${_safeRating.toStringAsFixed(1)} out of 5',

      child: Wrap(
        spacing: 8,

        crossAxisAlignment:
        WrapCrossAlignment.center,

        children: [
          // Star rating display or selector
          if (isInteractive)
            _buildRatingSelector()
          else
            ExcludeSemantics(
              child: _buildDisplayRating(),
            ),

          // Optional numeric rating
          if (showRatingValue)
            Text(
              _safeRating.toStringAsFixed(1),

              style: TextStyle(
                fontSize: size * 0.6,

                fontWeight: FontWeight.w600,

                color: AppColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}