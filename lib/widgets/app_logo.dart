import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showTagline;

  const AppLogo({
    super.key,
    this.size = 90,
    this.showTagline = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(
              size * 0.25,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: 0.20,
                ),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.restaurant_menu_rounded,
            color: Colors.white,
            size: size * 0.55,
          ),
        ),

        const SizedBox(height: 16),

        const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Dine',
                style: TextStyle(
                  color: AppColors.textPrimary,
                ),
              ),
              TextSpan(
                text: 'Go',
                style: TextStyle(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),

        if (showTagline) ...[
          const SizedBox(height: 6),
          const Text(
            AppConstants.appTagline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}