import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/delivery_method_model.dart';

class DeliveryMethodCard extends StatelessWidget {
  final DeliveryMethodModel deliveryMethod;

  final ValueChanged<String>? onCall;
  final ValueChanged<String>? onOrder;

  const DeliveryMethodCard({
    super.key,
    required this.deliveryMethod,
    this.onCall,
    this.onOrder,
  });

  static const Color _primaryColor = Color(0xFF985629);
  static const Color _successColor = Color(0xFF15803D);

  // Select a suitable icon based on the delivery method name.
  IconData get _deliveryIcon {
    final name = deliveryMethod.name.toLowerCase();

    if (name.contains('takeaway') ||
        name.contains('take away') ||
        name.contains('pickup') ||
        name.contains('pick up') ||
        name.contains('collection')) {
      return Icons.shopping_bag_outlined;
    }

    if (name.contains('express') || name.contains('fast')) {
      return Icons.bolt_rounded;
    }

    if (name.contains('third-party') ||
        name.contains('third party') ||
        name.contains('external')) {
      return Icons.local_shipping_outlined;
    }

    return Icons.delivery_dining;
  }

  // Display the delivery fee.
  Widget _buildFeeSection() {
    final isFree = deliveryMethod.isFreeDelivery;

    final color = isFree ? _successColor : _primaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isFree ? const Color(0xFFEDF7EF) : const Color(0xFFF8F3ED),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isFree ? Icons.check_circle_outline : Icons.payments_outlined,
            color: color,
            size: 28,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delivery Fee',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  deliveryMethod.formattedDeliveryFee,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),

                if (isFree) ...[
                  const SizedBox(height: 4),

                  const Text(
                    'No additional delivery fee',
                    style: TextStyle(fontSize: 12, color: _successColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build an information row with an icon and label.
  Widget _buildInformationRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _primaryColor, size: 21),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Display action buttons for contact and external ordering.
  Widget _buildActionButtons() {
    final canCall =
        deliveryMethod.hasContactNumber &&
        deliveryMethod.hasValidContactNumber &&
        onCall != null;

    final canOrder =
        deliveryMethod.hasOrderUrl &&
        deliveryMethod.hasValidOrderUrl &&
        onOrder != null;

    if (!canCall && !canOrder) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),

        const Divider(),

        const SizedBox(height: 8),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (canCall)
              OutlinedButton.icon(
                onPressed: () {
                  onCall?.call(deliveryMethod.contactNumber.trim());
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.phone_outlined),
                label: const Text('Call Restaurant'),
              ),

            if (canOrder)
              FilledButton.icon(
                onPressed: () {
                  onOrder?.call(deliveryMethod.orderUrl.trim());
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Order Online'),
              ),
          ],
        ),

        if (canOrder) ...[
          const SizedBox(height: 10),

          const Text(
            'Online ordering opens an external website.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Do not display unavailable or invalid delivery methods.
    if (!deliveryMethod.isAvailable || !deliveryMethod.hasValidDetails) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 1,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE7E0D9)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Delivery method name and availability.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5E8DD),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_deliveryIcon, color: _primaryColor, size: 30),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deliveryMethod.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F5EA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Available',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _successColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Delivery method description.
            Text(
              deliveryMethod.description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 18),

            _buildFeeSection(),

            // Estimated delivery time.
            if (deliveryMethod.hasEstimatedTime) ...[
              const SizedBox(height: 18),

              _buildInformationRow(
                icon: Icons.schedule_rounded,
                label: 'Estimated Time',
                value: deliveryMethod.formattedEstimatedTime,
              ),
            ],

            // Optional contact number.
            if (deliveryMethod.hasContactNumber &&
                deliveryMethod.hasValidContactNumber) ...[
              const SizedBox(height: 16),

              _buildInformationRow(
                icon: Icons.phone_outlined,
                label: 'Contact Number',
                value: deliveryMethod.contactNumber.trim(),
              ),
            ],

            // Optional external ordering link.
            if (deliveryMethod.hasOrderUrl &&
                deliveryMethod.hasValidOrderUrl) ...[
              const SizedBox(height: 16),

              _buildInformationRow(
                icon: Icons.link_rounded,
                label: 'External Ordering Link',
                value: deliveryMethod.orderUrl.trim(),
              ),
            ],

            _buildActionButtons(),
          ],
        ),
      ),
    );
  }
}
