// ============================================
// 📁 lib/screens/subscription/my_subscription_screen.dart
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/subscription_provider.dart';
import '../../models/subscription.dart';

class MySubscriptionScreen extends StatefulWidget {
  const MySubscriptionScreen({super.key});

  @override
  State<MySubscriptionScreen> createState() => _MySubscriptionScreenState();
}

class _MySubscriptionScreenState extends State<MySubscriptionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SubscriptionProvider>(context, listen: false)
          .fetchMySubscription();
    });
  }

  @override
  Widget build(BuildContext context) {
    final subProvider = Provider.of<SubscriptionProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Subscription'),
        backgroundColor: const Color(0xFF06A096),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.card_membership),
            onPressed: () => Navigator.pushNamed(context, '/plans'),
          ),
        ],
      ),
      body: subProvider.loadingSubscription
          ? const Center(child: CircularProgressIndicator())
          : !subProvider.hasActiveSubscription
              ? _buildNoSubscription(context)
              : _buildSubscriptionDetails(context, subProvider.userSubscription!),
    );
  }

  Widget _buildNoSubscription(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.card_membership_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Active Subscription',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Subscribe to a plan to unlock premium features',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/plans'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF06A096),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
              ),
              child: const Text(
                'View Plans',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionDetails(BuildContext context, UserSubscription subscription) {
    final plan = subscription.currentPlan;
    final features = plan.features;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status card
          Card(
            color: subscription.status == 'active'
                ? Colors.green.shade50
                : Colors.orange.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    subscription.status == 'active'
                        ? Icons.check_circle
                        : Icons.warning,
                    color: subscription.status == 'active'
                        ? Colors.green
                        : Colors.orange,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Status: ${subscription.status.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Plan details
          _buildSection('Plan Details', [
            _buildInfoRow('Price', '₹${plan.price}/${plan.billingCycle}'),
            _buildInfoRow('Start Date', _formatDate(subscription.startDate)),
            _buildInfoRow('End Date', _formatDate(subscription.endDate)),
            _buildInfoRow('Days Remaining', '${subscription.daysRemaining} days'),
            if (subscription.autoRenew)
              _buildInfoRow('Auto Renew', 'Enabled', valueColor: Colors.green),
          ]),

          const SizedBox(height: 20),

          // Usage statistics
          _buildSection('Usage This Month', [
            _buildUsageBar(
              'Cart Items',
              subscription.usage.cartItemsUsed,
              features.maxCartItems,
            ),
            _buildUsageBar(
              'Wishlist Items',
              subscription.usage.wishlistItemsUsed,
              features.maxWishlistItems,
            ),
            _buildUsageBar(
              'Orders',
              subscription.usage.ordersThisMonth,
              features.maxOrdersPerMonth,
            ),
          ]),

          const SizedBox(height: 20),

          // Features
          _buildSection('Your Features', [
            _buildFeatureItem(
              'Cart Limit',
              features.maxCartItems == -1
                  ? 'Unlimited'
                  : '${features.maxCartItems} items',
            ),
            _buildFeatureItem(
              'Wishlist Limit',
              features.maxWishlistItems == -1
                  ? 'Unlimited'
                  : '${features.maxWishlistItems} items',
            ),
            _buildFeatureItem(
              'Orders/Month',
              features.maxOrdersPerMonth == -1
                  ? 'Unlimited'
                  : '${features.maxOrdersPerMonth} orders',
            ),
            _buildFeatureItem('Shipping Type', features.shippingType.toUpperCase()),
            _buildFeatureItem(
              'Free Shipping Above',
              '₹${features.freeShippingAbove}',
            ),
            if (features.hasAdvancedSearch)
              _buildFeatureItem('Advanced Search', 'Enabled', highlight: true),
            if (features.hasPrioritySupport)
              _buildFeatureItem('Priority Support', 'Enabled', highlight: true),
            if (features.canBulkOrder)
              _buildFeatureItem('Bulk Orders', 'Enabled', highlight: true),
          ]),

          const SizedBox(height: 24),

          // Upgrade button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/plans'),
              icon: const Icon(Icons.upgrade),
              label: const Text('Upgrade Plan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF88E0F),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageBar(String label, int used, int limit) {
    final percentage = limit == -1 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    final isUnlimited = limit == -1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 14),
              ),
              Text(
                isUnlimited ? '$used (Unlimited)' : '$used / $limit',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!isUnlimited)
            LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(
                percentage > 0.8 ? Colors.red : const Color(0xFF06A096),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            highlight ? Icons.star : Icons.check_circle_outline,
            size: 18,
            color: highlight ? Colors.amber : Colors.green,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: $value',
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}