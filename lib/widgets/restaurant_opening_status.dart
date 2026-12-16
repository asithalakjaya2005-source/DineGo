
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/restaurant_model.dart';

class RestaurantOpeningStatusWidget extends StatefulWidget {
  final RestaurantModel restaurant;
  final bool showHours;

  // Optional clock for automated testing
  final DateTime Function()? clock;

  const RestaurantOpeningStatusWidget({
    super.key,
    required this.restaurant,
    this.showHours = true,
    this.clock,
  });

  @override
  State<RestaurantOpeningStatusWidget> createState() =>
      _RestaurantOpeningStatusWidgetState();
}

class _RestaurantOpeningStatusWidgetState
    extends State<RestaurantOpeningStatusWidget>
    with WidgetsBindingObserver {

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _startRefreshTimer();
  }

  // Refresh the opening status automatically
  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;

    if (!widget.restaurant.isActive ||
        !widget.restaurant.hasOpeningHours) {
      return;
    }

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  void didUpdateWidget(
      covariant RestaurantOpeningStatusWidget oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.restaurant.openingTime !=
        widget.restaurant.openingTime ||
        oldWidget.restaurant.closingTime !=
            widget.restaurant.closingTime ||
        oldWidget.restaurant.isActive !=
            widget.restaurant.isActive) {
      _startRefreshTimer();
    }
  }

  // Refresh when the application returns to the foreground
  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;

    final currentTime =
        widget.clock?.call() ?? DateTime.now();

    final status =
    restaurant.openingStatusAt(currentTime);

    late final String statusText;
    late final Color statusColor;
    late final Color backgroundColor;
    late final IconData statusIcon;

    switch (status) {
      case RestaurantOpeningStatus.open:
        statusText = 'Open Now';
        statusColor = AppColors.success;
        backgroundColor = const Color(0xFFDCFCE7);
        statusIcon = Icons.check_circle_outline_rounded;
        break;

      case RestaurantOpeningStatus.closed:
        statusText = 'Closed';
        statusColor = AppColors.error;
        backgroundColor = const Color(0xFFFEE2E2);
        statusIcon = Icons.access_time_rounded;
        break;

      case RestaurantOpeningStatus.unknown:
        statusText = 'Hours Unavailable';
        statusColor = AppColors.textSecondary;
        backgroundColor = const Color(0xFFF3F4F6);
        statusIcon = Icons.info_outline_rounded;
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,

      children: [
        // Opening status badge
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 6,
          ),

          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(20),
          ),

          child: Row(
            mainAxisSize: MainAxisSize.min,

            children: [
              Icon(
                statusIcon,
                size: 15,
                color: statusColor,
              ),

              const SizedBox(width: 5),

              Flexible(
                child: Text(
                  statusText,

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Display opening and closing times
        if (widget.showHours &&
            restaurant.hasOpeningHours) ...[
          const SizedBox(height: 8),

          Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 17,
                color: AppColors.textSecondary,
              ),

              const SizedBox(width: 6),

              Flexible(
                child: Text(
                  restaurant.formattedOpeningHours,

                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
