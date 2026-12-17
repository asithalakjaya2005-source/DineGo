import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/delivery_method_repository.dart';
import '../../viewmodels/delivery_method_viewmodel.dart';
import '../../widgets/delivery_method_card.dart';

class RestaurantDeliveryMethodsScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  final DeliveryMethodRepository? repository;

  final Future<bool> Function(Uri)? linkLauncher;

  const RestaurantDeliveryMethodsScreen({
    super.key,
    required this.restaurant,
    this.repository,
    this.linkLauncher,
  });

  @override
  State<RestaurantDeliveryMethodsScreen> createState() =>
      _RestaurantDeliveryMethodsScreenState();
}

class _RestaurantDeliveryMethodsScreenState
    extends State<RestaurantDeliveryMethodsScreen> {
  static const Color _primaryColor = Color(0xFF985629);
  static const Color _successColor = Color(0xFF15803D);
  static const Color _dangerColor = Color(0xFFB91C1C);

  late final DeliveryMethodViewModel _viewModel;

  @override
  void initState() {
    super.initState();

    _viewModel = DeliveryMethodViewModel(
      restaurantId: widget.restaurant.id,
      repository: widget.repository,
    );
  }

  // Display a user-friendly error message.
  void _showError(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _dangerColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Open a phone dialer or an external website.
  Future<void> _openLink(
      Uri uri, {
        required String errorMessage,
      }) async {
    try {
      final launcher = widget.linkLauncher;

      final launched = launcher != null
          ? await launcher(uri)
          : await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) {
        return;
      }

      if (!launched) {
        _showError(errorMessage);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showError(errorMessage);
    }
  }

  // Open the phone dialer using a valid contact number.
  Future<void> _callRestaurant(String phoneNumber) async {
    final number = phoneNumber.trim();

    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(number)) {
      _showError(
        'The restaurant contact number is invalid.',
      );

      return;
    }

    final isAvailable = _viewModel.deliveryMethods.any(
          (method) =>
      method.isAvailable &&
          method.hasValidContactNumber &&
          method.contactNumber.trim() == number,
    );

    if (!widget.restaurant.isActive ||
        _viewModel.isLoading ||
        _viewModel.hasError ||
        !isAvailable) {
      _showError(
        'This delivery option is no longer available.',
      );

      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: number,
    );

    await _openLink(
      uri,
      errorMessage:
      'Unable to open the phone dialer. '
          'Please use the displayed contact number.',
    );
  }

  // Open a valid external ordering website.
  Future<void> _openOrderWebsite(String orderUrl) async {
    final value = orderUrl.trim();

    final uri = Uri.tryParse(value);

    if (uri == null ||
        value.length > 2048 ||
        RegExp(r'\s').hasMatch(value) ||
        (uri.scheme != 'http' &&
            uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      _showError(
        'The external ordering link is invalid.',
      );

      return;
    }

    final isAvailable = _viewModel.deliveryMethods.any(
          (method) =>
      method.isAvailable &&
          method.hasValidOrderUrl &&
          method.orderUrl.trim() == value,
    );

    if (!widget.restaurant.isActive ||
        _viewModel.isLoading ||
        _viewModel.hasError ||
        !isAvailable) {
      _showError(
        'This delivery option is no longer available.',
      );

      return;
    }

    await _openLink(
      uri,
      errorMessage:
      'Unable to open the ordering website. '
          'Please try again.',
    );
  }

  // Build the restaurant information header.
  Widget _buildRestaurantHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.delivery_dining,
            size: 44,
            color: Colors.white,
          ),

          const SizedBox(height: 16),

          Text(
            widget.restaurant.name,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            widget.restaurant.category,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Explore available delivery and collection options.',
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Build a delivery method summary card.
  Widget _buildSummaryCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE7E0D9),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: color,
              size: 30,
            ),

            const SizedBox(height: 12),

            Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build responsive delivery method statistics.
  Widget _buildSummaryCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableCard = _buildSummaryCard(
          title: 'Available Methods',
          count: _viewModel.totalDeliveryMethods,
          icon: Icons.local_shipping_outlined,
          color: _primaryColor,
        );

        final freeCard = _buildSummaryCard(
          title: 'Free Methods',
          count: _viewModel.freeDeliveryMethods,
          icon: Icons.account_balance_wallet_outlined,
          color: _successColor,
        );

        if (constraints.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              availableCard,

              const SizedBox(height: 12),

              freeCard,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: availableCard,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: freeCard,
            ),
          ],
        );
      },
    );
  }

  // Display information about free delivery methods.
  Widget _buildFreeDeliveryNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF7EF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline,
            color: _successColor,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Free Options Available',
                  style: TextStyle(
                    color: _successColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'This restaurant offers one or more options '
                      'without an additional delivery fee.',
                  style: TextStyle(
                    color: _successColor,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display the loading state.
  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          CircularProgressIndicator(
            color: _primaryColor,
          ),

          SizedBox(height: 16),

          Text(
            'Loading delivery methods...',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // Display the database error state.
  Widget _buildErrorState() {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: _dangerColor,
              size: 60,
            ),

            const SizedBox(height: 16),

            const Text(
              'Unable to Load Delivery Methods',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              _viewModel.errorMessage ??
                  'Something went wrong. Please try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _viewModel.retry,
              style: FilledButton.styleFrom(
                backgroundColor: _primaryColor,
              ),
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // Display an inactive restaurant message.
  Widget _buildInactiveRestaurantState() {
    return const Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(
              Icons.store_mall_directory_outlined,
              color: _primaryColor,
              size: 60,
            ),

            SizedBox(height: 16),

            Text(
              'Restaurant Currently Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            SizedBox(height: 10),

            Text(
              'Delivery options are not available '
                  'for this restaurant at the moment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Display the empty delivery methods state.
  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              color: _primaryColor,
              size: 64,
            ),

            const SizedBox(height: 16),

            const Text(
              'No Delivery Methods Available',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'This restaurant does not currently have '
                  'any available delivery or collection options.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 20),

            OutlinedButton.icon(
              onPressed: _viewModel.refresh,
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryColor,
              ),
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  // Display available delivery methods using responsive cards.
  Widget _buildDeliveryMethods() {
    final deliveryMethods = _viewModel.deliveryMethods;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
        constraints.maxWidth >= 800 ? 2 : 1;

        const spacing = 16.0;

        final cardWidth =
            (constraints.maxWidth -
                (spacing * (columns - 1))) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: deliveryMethods.map((method) {
            return SizedBox(
              key: ValueKey(method.id),
              width: cardWidth,
              child: DeliveryMethodCard(
                deliveryMethod: method,
                onCall: _callRestaurant,
                onOrder: _openOrderWebsite,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // Explain the purpose of external ordering links.
  Widget _buildInformationNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F3ED),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _primaryColor,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Delivery fees and estimated times are provided '
                  'by the restaurant and may vary. Contact the '
                  'restaurant for further information. DineGo does '
                  'not process orders or payments directly.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Build the main delivery methods content.
  Widget _buildContent() {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1100,
          ),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildRestaurantHeader(),

              const SizedBox(height: 24),

              if (!widget.restaurant.isActive)
                _buildInactiveRestaurantState()
              else if (_viewModel.isLoading)
                _buildLoadingState()
              else if (_viewModel.hasError)
                  _buildErrorState()
                else ...[
                    _buildSummaryCards(),

                    const SizedBox(height: 24),

                    if (_viewModel.hasFreeDelivery) ...[
                      _buildFreeDeliveryNotice(),

                      const SizedBox(height: 24),
                    ],

                    const Text(
                      'Available Delivery Methods',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${_viewModel.totalDeliveryMethods} '
                          '${_viewModel.totalDeliveryMethods == 1 ? 'option' : 'options'} '
                          'available',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (_viewModel.hasDeliveryMethods)
                      _buildDeliveryMethods()
                    else
                      _buildEmptyState(),

                    const SizedBox(height: 24),

                    _buildInformationNotice(),
                  ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Delivery Methods'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _viewModel.isLoading ||
                    !widget.restaurant.isActive
                    ? null
                    : _viewModel.refresh,
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
              ),

              const SizedBox(width: 8),
            ],
          ),
          body: _buildContent(),
        );
      },
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();

    super.dispose();
  }
}