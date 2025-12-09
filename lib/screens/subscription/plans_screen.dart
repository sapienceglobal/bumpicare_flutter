// ============================================
// 📁 lib/screens/subscription/plans_screen.dart
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/subscription.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final subProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      subProvider.fetchActivePlans();
      
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isLoggedIn) {
        subProvider.fetchMySubscription();
      }
    });
  }

  Color _parseColor(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final subProvider = Provider.of<SubscriptionProvider>(context);
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription Plans'),
        backgroundColor: const Color(0xFF06A096),
        foregroundColor: Colors.white,
      ),
      body: subProvider.loadingPlans
          ? const Center(child: CircularProgressIndicator())
          : subProvider.plans.isEmpty
              ? const Center(child: Text('No plans available'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Current subscription card
                    if (auth.isLoggedIn && subProvider.hasActiveSubscription)
                      _buildCurrentSubscriptionCard(subProvider.userSubscription!),
                    
                    const SizedBox(height: 20),
                    
                    const Text(
                      'Choose Your Plan',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Plans list
                    ...subProvider.plans.map((plan) => _buildPlanCard(
                      context,
                      plan,
                      subProvider.currentPlan?.id == plan.id,
                    )),
                  ],
                ),
    );
  }

  Widget _buildCurrentSubscriptionCard(UserSubscription subscription) {
    return Card(
      color: Colors.green.shade50,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                const Text(
                  'Active Subscription',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              subscription.currentPlan.displayName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Expires: ${_formatDate(subscription.endDate)}',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
            Text(
              '${subscription.daysRemaining} days remaining',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(BuildContext context, SubscriptionPlan plan, bool isCurrentPlan) {
    return Card(
      elevation: isCurrentPlan ? 4 : 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          border: isCurrentPlan
              ? Border.all(color: _parseColor(plan.color), width: 2)
              : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Plan header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.displayName,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _parseColor(plan.color),
                          ),
                        ),
                        if (plan.tagline != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            plan.tagline!,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (plan.badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF88E0F),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        plan.badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Price
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${plan.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '/${plan.billingCycle}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              Text(
                plan.description,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              
              // Key features
              _buildFeature('Cart Items', 
                  plan.features.maxCartItems == -1 
                      ? 'Unlimited' 
                      : '${plan.features.maxCartItems}'),
              _buildFeature('Wishlist Items', 
                  plan.features.maxWishlistItems == -1 
                      ? 'Unlimited' 
                      : '${plan.features.maxWishlistItems}'),
              _buildFeature('Orders/Month', 
                  plan.features.maxOrdersPerMonth == -1 
                      ? 'Unlimited' 
                      : '${plan.features.maxOrdersPerMonth}'),
              _buildFeature('Shipping', plan.features.shippingType.toUpperCase()),
              if (plan.features.hasPrioritySupport)
                _buildFeature('Support', 'Priority Support', highlight: true),
              if (plan.features.hasAdvancedSearch)
                _buildFeature('Search', 'Advanced Search', highlight: true),
              
              const SizedBox(height: 16),
              
              // Subscribe button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isCurrentPlan
                      ? null
                      : () => _subscribeToPlan(context, plan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCurrentPlan 
                        ? Colors.grey 
                        : _parseColor(plan.color),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    isCurrentPlan ? 'Current Plan' : 'Subscribe Now',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeature(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            highlight ? Icons.star : Icons.check_circle_outline,
            size: 18,
            color: highlight ? Colors.amber : Colors.green,
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _subscribeToPlan(BuildContext context, SubscriptionPlan plan) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    
    if (!auth.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to subscribe')),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Subscribe to ${plan.displayName}'),
        content: Text(
          'Subscribe to ${plan.displayName} for ₹${plan.price}/${plan.billingCycle}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // TODO: Integrate Razorpay payment here
    // For now, directly subscribe (free/trial)
    
    final subProvider = Provider.of<SubscriptionProvider>(context, listen: false);
    final success = await subProvider.subscribeToPlan(planId: plan.id);

    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully subscribed to ${plan.displayName}!'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {}); // Refresh UI
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to subscribe. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}