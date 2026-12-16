import 'package:flutter/material.dart';

import '../models/restaurant_model.dart';
import '../services/restaurant_contact_service.dart';

class RestaurantContactSection extends StatefulWidget {
  final RestaurantModel restaurant;
  final RestaurantContactService contactService;

  const RestaurantContactSection({
    super.key,
    required this.restaurant,
    this.contactService = const RestaurantContactService(),
  });

  @override
  State<RestaurantContactSection> createState() =>
      _RestaurantContactSectionState();
}

class _RestaurantContactSectionState extends State<RestaurantContactSection> {
  static const Color primaryColor = Color(0xFFF97316);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color borderColor = Color(0xFFE5E7EB);
  static const Color successColor = Color(0xFF16A34A);
  static const Color errorColor = Color(0xFFDC2626);

  RestaurantContactAction? _activeAction;

  bool get _isBusy => _activeAction != null;

  // Check whether a contact action is available
  bool _isAvailable(RestaurantContactAction action) {
    return widget.contactService.isActionAvailable(
      restaurant: widget.restaurant,
      action: action,
    );
  }

  // Execute the selected contact action
  Future<void> _handleContactAction(RestaurantContactAction action) async {
    if (_isBusy || !_isAvailable(action)) {
      return;
    }

    setState(() {
      _activeAction = action;
    });

    final restaurantId = widget.restaurant.id;

    try {
      final result = await widget.contactService.performAction(
        restaurant: widget.restaurant,
        action: action,
      );

      if (!mounted || widget.restaurant.id != restaurantId) {
        return;
      }

      // Display a message when an action fails
      if (!result.success) {
        _showErrorMessage(result.message);
      }
    } catch (_) {
      if (mounted && widget.restaurant.id == restaurantId) {
        _showErrorMessage('Unable to complete this action. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _activeAction = null;
        });
      }
    }
  }

  // Display a user-friendly error message
  void _showErrorMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Build the contact section heading
  Widget _buildHeader() {
    return const Row(
      children: [
        Icon(Icons.contact_phone_outlined, color: primaryColor, size: 25),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Contact Restaurant',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // Build an individual contact information item
  Widget _buildContactItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required RestaurantContactAction action,
    required Color color,
  }) {
    final available = _isAvailable(action);
    final isLoading = _activeAction == action;

    return Semantics(
      button: true,
      enabled: available && !_isBusy,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('contact_${action.name}'),
          borderRadius: BorderRadius.circular(12),
          onTap: available && !_isBusy
              ? () => _handleContactAction(action)
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: available
                        ? color.withAlpha(25)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: available ? color : textSecondary,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: available ? textPrimary : textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        available ? subtitle : 'Not available',
                        style: const TextStyle(
                          fontSize: 13,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                else
                  Icon(
                    available
                        ? Icons.chevron_right
                        : Icons.remove_circle_outline,
                    color: available ? color : textSecondary,
                    size: 21,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Build a divider between contact items
  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, color: borderColor);
  }

  // Display a message when contact details are missing
  Widget _buildUnavailableMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: textSecondary, size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Contact information is not currently '
              'available for this restaurant.',
              style: TextStyle(color: textSecondary, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  // Build the Google Maps directions button
  Widget _buildDirectionsButton() {
    final available = _isAvailable(RestaurantContactAction.directions);

    final isLoading = _activeAction == RestaurantContactAction.directions;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        key: const ValueKey('contact_directions'),
        onPressed: available && !_isBusy
            ? () => _handleContactAction(RestaurantContactAction.directions)
            : null,
        icon: isLoading
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primaryColor,
                ),
              )
            : const Icon(Icons.directions_outlined, size: 22),
        label: Text(
          isLoading
              ? 'Opening Google Maps...'
              : available
              ? 'Get Directions'
              : 'Directions Unavailable',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE5E7EB),
          disabledForegroundColor: textSecondary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;

    // Do not display contact actions for inactive restaurants
    if (!restaurant.isActive) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          const SizedBox(height: 8),

          const Text(
            'Contact the restaurant directly '
            'for more information.',
            style: TextStyle(color: textSecondary, fontSize: 13, height: 1.5),
          ),

          const SizedBox(height: 16),

          if (!restaurant.hasContactInformation) ...[
            _buildUnavailableMessage(),
            const SizedBox(height: 8),
          ],

          // Phone contact
          _buildContactItem(
            icon: Icons.phone_outlined,
            title: 'Phone Number',
            subtitle: restaurant.normalizedPhoneNumber,
            action: RestaurantContactAction.call,
            color: primaryColor,
          ),

          _buildDivider(),

          // WhatsApp contact
          _buildContactItem(
            icon: Icons.chat_outlined,
            title: 'WhatsApp',
            subtitle: restaurant.normalizedWhatsappNumber,
            action: RestaurantContactAction.whatsapp,
            color: successColor,
          ),

          _buildDivider(),

          // Email contact
          _buildContactItem(
            icon: Icons.email_outlined,
            title: 'Email',
            subtitle: restaurant.email,
            action: RestaurantContactAction.email,
            color: primaryColor,
          ),

          _buildDivider(),

          // Restaurant website
          _buildContactItem(
            icon: Icons.language_outlined,
            title: 'Website',
            subtitle: 'Visit restaurant website',
            action: RestaurantContactAction.website,
            color: primaryColor,
          ),

          const SizedBox(height: 18),

          // Google Maps directions
          _buildDirectionsButton(),

          const SizedBox(height: 10),

          const Center(
            child: Text(
              'Directions provided by Google Maps',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
