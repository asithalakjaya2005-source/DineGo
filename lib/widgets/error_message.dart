import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class ErrorMessage extends StatelessWidget {
  final String? message;
  final VoidCallback? onDismiss;

  const ErrorMessage({
    super.key,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (message == null ||
        message!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(
            alpha: 0.08,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.error.withValues(
              alpha: 0.25,
            ),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 22,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                message!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 14,
                ),
              ),
            ),

            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Dismiss error',
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}