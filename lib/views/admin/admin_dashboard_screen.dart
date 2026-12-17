import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/restaurant_model.dart';

import 'admin_restaurant_management_screen.dart';
import 'admin_restaurant_selection_screen.dart';
import 'admin_menu_management_screen.dart';
import 'admin_opening_hours_screen.dart';
import 'admin_delivery_method_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final String fullName;
  final Future<void> Function() onLogout;
  final bool isBusy;

  const AdminDashboardScreen({
    super.key,
    required this.fullName,
    required this.onLogout,
    this.isBusy = false,
  });

  // Open the restaurant management screen.
  void _openRestaurantManagement(BuildContext context) {
    if (isBusy) return;

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const AdminRestaurantManagementScreen(),
      ),
    );
  }

  // Open restaurant selection and food menu management.
  Future<void> _openMenuManagement(BuildContext context) async {
    if (isBusy) return;

    final selectedRestaurant = await Navigator.push<RestaurantModel>(
      context,
      MaterialPageRoute<RestaurantModel>(
        builder: (_) => const AdminRestaurantSelectionScreen(
          module: AdminRestaurantSelectionModule.foodMenus,
        ),
      ),
    );

    if (!context.mounted || selectedRestaurant == null) {
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AdminMenuManagementScreen(restaurant: selectedRestaurant),
      ),
    );
  }

  // Open restaurant selection and opening hours management.
  Future<void> _openOpeningHoursManagement(BuildContext context) async {
    if (isBusy) return;

    final selectedRestaurant = await Navigator.push<RestaurantModel>(
      context,
      MaterialPageRoute<RestaurantModel>(
        builder: (_) => const AdminRestaurantSelectionScreen(
          module: AdminRestaurantSelectionModule.openingHours,
        ),
      ),
    );

    if (!context.mounted || selectedRestaurant == null) {
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AdminOpeningHoursScreen(restaurant: selectedRestaurant),
      ),
    );
  }

  // Open restaurant selection and delivery method management.
  Future<void> _openDeliveryMethodManagement(BuildContext context) async {
    if (isBusy) return;

    final selectedRestaurant = await Navigator.push<RestaurantModel>(
      context,
      MaterialPageRoute<RestaurantModel>(
        builder: (_) => const AdminRestaurantSelectionScreen(
          module: AdminRestaurantSelectionModule.deliveryMethods,
        ),
      ),
    );

    if (!context.mounted || selectedRestaurant == null) {
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AdminDeliveryMethodManagementScreen(restaurant: selectedRestaurant),
      ),
    );
  }

  // Display logout confirmation.
  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Logout'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: isBusy ? null : () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 900;

            if (isDesktop) {
              return Row(
                children: [
                  _buildSidebar(context),

                  const VerticalDivider(width: 1),

                  Expanded(child: _buildDashboard(context)),
                ],
              );
            }

            return _buildDashboard(context);
          },
        ),
      ),
    );
  }

  // Display desktop navigation sidebar.
  Widget _buildSidebar(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      width: 240,
      color: Colors.white,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const SizedBox(height: 24),

                Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 60,
                  color: primaryColor,
                ),

                const SizedBox(height: 12),

                const Text(
                  'DineGo Admin',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 24),

                // Dashboard navigation.
                ListTile(
                  selected: true,
                  selectedColor: primaryColor,
                  leading: const Icon(Icons.dashboard_rounded),
                  title: const Text('Dashboard'),
                ),

                // Restaurant management navigation.
                ListTile(
                  enabled: !isBusy,
                  leading: const Icon(Icons.store_rounded),
                  title: const Text('Restaurants'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy
                      ? null
                      : () => _openRestaurantManagement(context),
                ),

                // Food menu management navigation.
                ListTile(
                  enabled: !isBusy,
                  leading: const Icon(Icons.restaurant_menu_rounded),
                  title: const Text('Food Menus'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy ? null : () => _openMenuManagement(context),
                ),

                // Opening hours management navigation.
                ListTile(
                  enabled: !isBusy,
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Opening Hours'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy
                      ? null
                      : () => _openOpeningHoursManagement(context),
                ),

                // Delivery method management navigation.
                ListTile(
                  enabled: !isBusy,
                  leading: const Icon(Icons.delivery_dining_rounded),
                  title: const Text('Delivery Methods'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy
                      ? null
                      : () => _openDeliveryMethodManagement(context),
                ),
              ],
            ),
          ),

          const Divider(),

          // Administrator logout.
          ListTile(
            enabled: !isBusy,
            leading: const Icon(Icons.logout_rounded),
            title: const Text('Logout'),
            onTap: isBusy ? null : () => _confirmLogout(context),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Display responsive dashboard content.
  Widget _buildDashboard(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Administrator welcome card.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                      size: 48,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Welcome, $fullName',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'DineGo Administration Panel',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),

                    const SizedBox(height: 16),

                    const Chip(
                      avatar: Icon(Icons.verified_user_rounded, size: 18),
                      label: Text('Administrator'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Management Modules',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Manage restaurants and their services.',
                style: TextStyle(color: AppColors.textSecondary),
              ),

              const SizedBox(height: 20),

              // Responsive management cards.
              LayoutBuilder(
                builder: (context, constraints) {
                  final int columns = constraints.maxWidth >= 1000
                      ? 4
                      : constraints.maxWidth >= 600
                      ? 2
                      : 1;

                  const spacing = 16.0;

                  final cardWidth =
                      (constraints.maxWidth - (spacing * (columns - 1))) /
                      columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      // Restaurant management.
                      SizedBox(
                        width: cardWidth,
                        child: _buildManagementCard(
                          context,
                          icon: Icons.store_rounded,
                          title: 'Manage Restaurants',
                          description:
                              'Add, edit and manage '
                              'restaurant information.',
                          onTap: isBusy
                              ? null
                              : () => _openRestaurantManagement(context),
                        ),
                      ),

                      // Food menu and price management.
                      SizedBox(
                        width: cardWidth,
                        child: _buildManagementCard(
                          context,
                          icon: Icons.restaurant_menu_rounded,
                          title: 'Manage Food Menus',
                          description:
                              'Manage food items, '
                              'prices and availability.',
                          onTap: isBusy
                              ? null
                              : () => _openMenuManagement(context),
                        ),
                      ),

                      // Opening hours management.
                      SizedBox(
                        width: cardWidth,
                        child: _buildManagementCard(
                          context,
                          icon: Icons.schedule_rounded,
                          title: 'Opening Hours',
                          description:
                              'Manage restaurant opening '
                              'and closing schedules.',
                          onTap: isBusy
                              ? null
                              : () => _openOpeningHoursManagement(context),
                        ),
                      ),

                      // Delivery method management.
                      SizedBox(
                        width: cardWidth,
                        child: _buildManagementCard(
                          context,
                          icon: Icons.delivery_dining_rounded,
                          title: 'Delivery Methods',
                          description:
                              'Manage delivery options, '
                              'fees and availability.',
                          onTap: isBusy
                              ? null
                              : () => _openDeliveryMethodManagement(context),
                        ),
                      ),
                    ],
                  );
                },
              ),

              if (isBusy) ...[
                const SizedBox(height: 24),

                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Display an interactive management module card.
  Widget _buildManagementCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    VoidCallback? onTap,
  }) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    final isEnabled = onTap != null;

    final isImplemented =
        title == 'Manage Restaurants' ||
        title == 'Manage Food Menus' ||
        title == 'Opening Hours' ||
        title == 'Delivery Methods';

    return Card(
      elevation: 2,
      color: Colors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 34, color: primaryColor),
              ),

              const SizedBox(height: 16),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 16),

              if (isEnabled)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Open Module',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),

                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: primaryColor,
                    ),
                  ],
                )
              else
                Text(
                  isBusy && isImplemented ? 'Please wait' : 'Coming Next',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
