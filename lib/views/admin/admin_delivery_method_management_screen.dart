import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/delivery_method_model.dart';
import '../../models/restaurant_model.dart';
import '../../repositories/admin_delivery_method_repository.dart';
import '../../viewmodels/admin_delivery_method_viewmodel.dart';

import 'admin_delivery_method_form_screen.dart';

class AdminDeliveryMethodManagementScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  final AdminDeliveryMethodRepository? repository;

  const AdminDeliveryMethodManagementScreen({
    super.key,
    required this.restaurant,
    this.repository,
  });

  @override
  State<AdminDeliveryMethodManagementScreen> createState() =>
      _AdminDeliveryMethodManagementScreenState();
}

class _AdminDeliveryMethodManagementScreenState
    extends State<AdminDeliveryMethodManagementScreen> {
  static const Color _primaryColor = Color(0xFF985629);
  static const Color _successColor = Color(0xFF15803D);
  static const Color _dangerColor = Color(0xFFB91C1C);
  static const Color _blueColor = Color(0xFF2563EB);

  late final AdminDeliveryMethodViewModel _viewModel;

  final TextEditingController _searchController = TextEditingController();

  bool _isFormOpen = false;

  @override
  void initState() {
    super.initState();

    _viewModel = AdminDeliveryMethodViewModel(
      restaurantId: widget.restaurant.id,
      repository: widget.repository,
    );
  }

  // Display success or error messages after an operation.
  void _showOperationFeedback(bool success) {
    if (!mounted) {
      return;
    }

    final message = success
        ? _viewModel.successMessage
        : _viewModel.errorMessage;

    if (message == null) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success ? _successColor : _dangerColor,
          behavior: SnackBarBehavior.floating,
        ),
      );

    _viewModel.clearMessages();
  }

  // Find the latest delivery method from the current list.
  DeliveryMethodModel? _findDeliveryMethod(String id) {
    for (final method in _viewModel.deliveryMethods) {
      if (method.id == id) {
        return method;
      }
    }

    return null;
  }

  // Open the shared Add / Edit Delivery Method form.
  Future<void> _openDeliveryMethodForm({
    DeliveryMethodModel? existingMethod,
  }) async {
    if (!_viewModel.canManageDeliveryMethods || _isFormOpen) {
      return;
    }

    DeliveryMethodModel? latestMethod;

    if (existingMethod != null) {
      latestMethod = _findDeliveryMethod(existingMethod.id);

      if (latestMethod == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The selected delivery method no longer exists.'),
          ),
        );

        return;
      }
    }

    _isFormOpen = true;

    _viewModel.clearMessages();

    try {
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (context) {
            return AdminDeliveryMethodFormScreen(
              restaurant: widget.restaurant,
              viewModel: _viewModel,
              existingDeliveryMethod: latestMethod,
            );
          },
        ),
      );

      if (!mounted) {
        return;
      }

      if (result == true) {
        _showOperationFeedback(true);
      }
    } finally {
      _isFormOpen = false;
    }
  }

  // Validate delivery fee input.
  String? _validateFee(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Delivery fee is required.';
    }

    final amount = double.tryParse(input);

    if (amount == null || !amount.isFinite || amount < 0 || amount > 100000) {
      return 'Enter a fee between LKR 0 and LKR 100,000.';
    }

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    return null;
  }

  // Update the delivery fee using a confirmation form.
  Future<void> _updateDeliveryFee(DeliveryMethodModel method) async {
    if (!_viewModel.canManageDeliveryMethods) {
      return;
    }

    final formKey = GlobalKey<FormState>();

    String feeInput = method.deliveryFee.toStringAsFixed(2);

    final newFee = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          icon: const Icon(
            Icons.payments_outlined,
            color: _primaryColor,
            size: 36,
          ),
          title: const Text('Update Delivery Fee'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  method.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text('Current fee: ${method.formattedDeliveryFee}'),

                const SizedBox(height: 16),

                TextFormField(
                  initialValue: feeInput,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'New Delivery Fee',
                    prefixText: 'LKR ',
                    border: OutlineInputBorder(),
                    helperText: 'Enter 0 for free delivery.',
                  ),
                  validator: _validateFee,
                  onChanged: (value) {
                    feeInput = value;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _primaryColor),
              onPressed: () {
                if (formKey.currentState?.validate() != true) {
                  return;
                }

                Navigator.pop(dialogContext, double.parse(feeInput.trim()));
              },
              child: const Text('Update Fee'),
            ),
          ],
        );
      },
    );

    if (!mounted || newFee == null || !_viewModel.canManageDeliveryMethods) {
      return;
    }

    final latestMethod = _findDeliveryMethod(method.id);

    if (latestMethod == null ||
        latestMethod.deliveryFee != method.deliveryFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Delivery method data has changed. Please try again.'),
        ),
      );

      return;
    }

    if (newFee == latestMethod.deliveryFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery fee is unchanged.')),
      );

      return;
    }

    final success = await _viewModel.updateDeliveryFee(
      deliveryMethodId: method.id,
      deliveryFee: newFee,
    );

    _showOperationFeedback(success);
  }

  // Enable or disable an existing delivery method.
  Future<void> _changeAvailability(DeliveryMethodModel method) async {
    if (!_viewModel.canManageDeliveryMethods) {
      return;
    }

    final newAvailability = !method.isAvailable;

    final action = newAvailability ? 'Enable' : 'Disable';

    final actionColor = newAvailability ? _successColor : _dangerColor;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          icon: Icon(
            newAvailability ? Icons.check_circle_outline : Icons.block,
            color: actionColor,
            size: 36,
          ),
          title: Text('$action Delivery Method?'),
          content: Text(
            newAvailability
                ? 'Enable "${method.name}" so it can be displayed '
                      'to customers when the restaurant is active?'
                : 'Disable "${method.name}" so it will no longer '
                      'be offered to customers?\n\n'
                      'The delivery method data will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: actionColor),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(action),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || !_viewModel.canManageDeliveryMethods) {
      return;
    }

    final latestMethod = _findDeliveryMethod(method.id);

    if (latestMethod == null ||
        latestMethod.isAvailable != method.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Delivery method data has changed. Please try again.'),
        ),
      );

      return;
    }

    final success = await _viewModel.setDeliveryMethodAvailability(
      deliveryMethodId: method.id,
      isAvailable: newAvailability,
    );

    _showOperationFeedback(success);
  }

  // Reset search and availability filters.
  void _resetFilters() {
    _searchController.clear();

    _viewModel.resetFilters();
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
          const Icon(Icons.delivery_dining, color: Colors.white, size: 40),

          const SizedBox(height: 14),

          Text(
            widget.restaurant.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            widget.restaurant.category,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),

          const SizedBox(height: 12),

          const Text(
            'Manage delivery options, fees and availability.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Build an individual summary card.
  Widget _buildSummaryCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE7E0D9)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),

            const SizedBox(height: 12),

            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  // Build responsive summary cards.
  Widget _buildSummaryCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 800
            ? 4
            : constraints.maxWidth >= 300
            ? 2
            : 1;

        final cardWidth =
            (constraints.maxWidth - ((columns - 1) * 12)) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardWidth,
              child: _buildSummaryCard(
                title: 'Total Methods',
                count: _viewModel.totalDeliveryMethods,
                icon: Icons.local_shipping_outlined,
                color: _primaryColor,
              ),
            ),

            SizedBox(
              width: cardWidth,
              child: _buildSummaryCard(
                title: 'Available',
                count: _viewModel.availableDeliveryMethods,
                icon: Icons.check_circle_outline,
                color: _successColor,
              ),
            ),

            SizedBox(
              width: cardWidth,
              child: _buildSummaryCard(
                title: 'Unavailable',
                count: _viewModel.unavailableDeliveryMethods,
                icon: Icons.block,
                color: _dangerColor,
              ),
            ),

            SizedBox(
              width: cardWidth,
              child: _buildSummaryCard(
                title: 'Free Methods',
                count: _viewModel.freeDeliveryMethods,
                icon: Icons.account_balance_wallet_outlined,
                color: _blueColor,
              ),
            ),
          ],
        );
      },
    );
  }

  // Build search and availability filters.
  Widget _buildSearchAndFilters() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              onChanged: _viewModel.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search delivery methods...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _viewModel.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear Search',
                        onPressed: () {
                          _searchController.clear();

                          _viewModel.clearSearch();
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFilterChip(
                  label: 'All',
                  filter: AdminDeliveryMethodFilter.all,
                ),

                _buildFilterChip(
                  label: 'Available',
                  filter: AdminDeliveryMethodFilter.available,
                ),

                _buildFilterChip(
                  label: 'Unavailable',
                  filter: AdminDeliveryMethodFilter.unavailable,
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              'Showing '
              '${_viewModel.filteredDeliveryMethods.length} '
              'of ${_viewModel.totalDeliveryMethods} '
              'delivery methods',
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // Build an availability filter chip.
  Widget _buildFilterChip({
    required String label,
    required AdminDeliveryMethodFilter filter,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: _viewModel.selectedFilter == filter,
      selectedColor: const Color(0xFFF0DED0),
      onSelected: (selected) {
        if (selected) {
          _viewModel.setFilter(filter);
        }
      },
    );
  }

  // Build the availability status badge.
  Widget _buildAvailabilityBadge(bool isAvailable) {
    final color = isAvailable ? _successColor : _dangerColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAvailable ? 'Available' : 'Unavailable',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Display delivery method information with an icon.
  Widget _buildInformationRow({required IconData icon, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _primaryColor),

        const SizedBox(width: 10),

        Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  // Build an individual delivery method card.
  Widget _buildDeliveryMethodCard(DeliveryMethodModel method) {
    final canManage = _viewModel.canManageDeliveryMethods;

    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5E8DD),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.delivery_dining,
                    color: _primaryColor,
                    size: 28,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      _buildAvailabilityBadge(method.isAvailable),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              method.description,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F3ED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Delivery Fee',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    method.formattedDeliveryFee,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: method.isFreeDelivery
                          ? _successColor
                          : _primaryColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildInformationRow(
              icon: Icons.schedule,
              value: method.formattedEstimatedTime,
            ),

            if (method.hasContactNumber) ...[
              const SizedBox(height: 10),

              _buildInformationRow(
                icon: Icons.phone_outlined,
                value: method.contactNumber,
              ),
            ],

            if (method.hasOrderUrl) ...[
              const SizedBox(height: 10),

              _buildInformationRow(icon: Icons.link, value: method.orderUrl),
            ],

            const SizedBox(height: 16),

            const Divider(),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: canManage
                      ? () => _openDeliveryMethodForm(existingMethod: method)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),

                OutlinedButton.icon(
                  onPressed: canManage
                      ? () => _updateDeliveryFee(method)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                  ),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Update Fee'),
                ),

                OutlinedButton.icon(
                  onPressed: canManage
                      ? () => _changeAvailability(method)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: method.isAvailable
                        ? _dangerColor
                        : _successColor,
                  ),
                  icon: Icon(
                    method.isAvailable
                        ? Icons.block
                        : Icons.check_circle_outline,
                  ),
                  label: Text(method.isAvailable ? 'Disable' : 'Enable'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Display the Add Delivery Method button.
  Widget _buildAddButton() {
    return FilledButton.icon(
      onPressed: _viewModel.canManageDeliveryMethods
          ? () => _openDeliveryMethodForm()
          : null,
      style: FilledButton.styleFrom(
        backgroundColor: _primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      icon: const Icon(Icons.add),
      label: const Text('Add Delivery Method'),
    );
  }

  // Build the delivery methods section heading.
  Widget _buildSectionHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const heading = Text(
          'Delivery Methods',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        );

        if (constraints.maxWidth >= 600) {
          return Row(
            children: [
              const Expanded(child: heading),
              _buildAddButton(),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,

            const SizedBox(height: 12),

            SizedBox(width: double.infinity, child: _buildAddButton()),
          ],
        );
      },
    );
  }

  // Display the loading error state.
  Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: _dangerColor, size: 64),

            const SizedBox(height: 16),

            const Text(
              'Unable to Load Delivery Methods',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(
              _viewModel.loadError ?? 'Something went wrong. Please try again.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _viewModel.isBusy ? null : _viewModel.refresh,
              style: FilledButton.styleFrom(backgroundColor: _primaryColor),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // Display the empty or no matching results state.
  Widget _buildEmptyState() {
    final hasMethods = _viewModel.hasDeliveryMethods;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: [
            Icon(
              hasMethods ? Icons.search_off : Icons.local_shipping_outlined,
              color: _primaryColor,
              size: 56,
            ),

            const SizedBox(height: 14),

            Text(
              hasMethods
                  ? 'No Matching Delivery Methods'
                  : 'No Delivery Methods Yet',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              hasMethods
                  ? 'Try changing the search or availability filter.'
                  : 'Add a delivery method to get started.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 18),

            if (hasMethods)
              OutlinedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Reset Filters'),
              )
            else
              _buildAddButton(),
          ],
        ),
      ),
    );
  }

  // Build the responsive delivery methods list.
  Widget _buildDeliveryMethodsList() {
    final methods = _viewModel.filteredDeliveryMethods;

    if (methods.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 850 ? 2 : 1;

        final cardWidth =
            (constraints.maxWidth - ((columns - 1) * 16)) / columns;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: methods.map((method) {
            return SizedBox(
              width: cardWidth,
              child: _buildDeliveryMethodCard(method),
            );
          }).toList(),
        );
      },
    );
  }

  // Build the main screen content.
  Widget _buildContent() {
    if (_viewModel.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }

    if (_viewModel.loadError != null) {
      return _buildErrorState();
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildRestaurantHeader(),

              const SizedBox(height: 20),

              _buildSummaryCards(),

              const SizedBox(height: 24),

              _buildSectionHeader(),

              const SizedBox(height: 16),

              _buildSearchAndFilters(),

              const SizedBox(height: 16),

              _buildDeliveryMethodsList(),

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
        return PopScope(
          canPop: !_viewModel.isBusy,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: const Text('Manage Delivery Methods'),
              actions: [
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _viewModel.isBusy || _viewModel.isLoading
                      ? null
                      : _viewModel.refresh,
                  icon: const Icon(Icons.refresh),
                ),

                const SizedBox(width: 8),
              ],
            ),
            body: Column(
              children: [
                if (_viewModel.isBusy)
                  const LinearProgressIndicator(color: _primaryColor),

                Expanded(child: _buildContent()),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();

    _viewModel.dispose();

    super.dispose();
  }
}
