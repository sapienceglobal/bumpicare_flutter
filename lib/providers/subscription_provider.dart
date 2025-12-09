// ============================================
// 📁 lib/providers/subscription_provider.dart
// ============================================

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/subscription.dart';

class SubscriptionProvider extends ChangeNotifier {
  final ApiService api = ApiService();

  // Available plans
  List<SubscriptionPlan> _plans = [];
  bool _loadingPlans = false;

  // User's current subscription
  UserSubscription? _userSubscription;
  bool _loadingSubscription = false;

  // Getters
  List<SubscriptionPlan> get plans => _plans;
  bool get loadingPlans => _loadingPlans;
  UserSubscription? get userSubscription => _userSubscription;
  bool get loadingSubscription => _loadingSubscription;
  bool get hasActiveSubscription => 
      _userSubscription != null && 
      _userSubscription!.status == 'active' &&
      !_userSubscription!.isExpired;

  SubscriptionPlan? get currentPlan => _userSubscription?.currentPlan;
  SubscriptionFeatures? get currentFeatures => currentPlan?.features;

  // ✅ Fetch all active plans
  Future<void> fetchActivePlans() async {
    _loadingPlans = true;
    notifyListeners();

    try {
      final res = await api.getActivePlans();
      if (res.statusCode == 200 && res.data['success'] == true) {
        final plansList = res.data['data'] as List;
        _plans = plansList.map((e) => SubscriptionPlan.fromJson(e)).toList();
      }
    } catch (e) {
      print('❌ Error fetching plans: $e');
      _plans = [];
    } finally {
      _loadingPlans = false;
      notifyListeners();
    }
  }

  // ✅ Fetch user's current subscription
  Future<void> fetchMySubscription() async {
    _loadingSubscription = true;
    notifyListeners();

    try {
      final res = await api.getMySubscription();
      if (res.statusCode == 200 && res.data['success'] == true) {
        final subData = res.data['data'];
        if (subData != null) {
          _userSubscription = UserSubscription.fromJson(subData);
        } else {
          _userSubscription = null;
        }
      }
    } catch (e) {
      print('❌ Error fetching subscription: $e');
      _userSubscription = null;
    } finally {
      _loadingSubscription = false;
      notifyListeners();
    }
  }

  // ✅ Subscribe to a plan
  Future<bool> subscribeToPlan({
    required String planId,
    String? paymentId,
    String? razorpayOrderId,
    String? razorpaySignature,
  }) async {
    try {
      final res = await api.subscribeToPlan(
        planId: planId,
        paymentId: paymentId,
        razorpayOrderId: razorpayOrderId,
        razorpaySignature: razorpaySignature,
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        // Refresh subscription data
        await fetchMySubscription();
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Error subscribing to plan: $e');
      return false;
    }
  }

  // ✅ Check cart limit
  Future<bool> canAddToCart(int currentCartSize) async {
    if (!hasActiveSubscription) {
      // Default limit for non-subscribers
      return currentCartSize < 5;
    }

    final limit = currentFeatures?.maxCartItems ?? 5;
    if (limit == -1) return true; // Unlimited
    return currentCartSize < limit;
  }

  // ✅ Check wishlist limit
  Future<bool> canAddToWishlist(int currentWishlistSize) async {
    if (!hasActiveSubscription) {
      return currentWishlistSize < 10;
    }

    final limit = currentFeatures?.maxWishlistItems ?? 10;
    if (limit == -1) return true;
    return currentWishlistSize < limit;
  }

  // ✅ Check order limit
  bool canPlaceOrder() {
    if (!hasActiveSubscription) return true;

    final limit = currentFeatures?.maxOrdersPerMonth ?? 10;
    final used = _userSubscription?.usage.ordersThisMonth ?? 0;
    
    if (limit == -1) return true;
    return used < limit;
  }

  // ✅ Get feature value
  dynamic getFeature(String featureName) {
    if (currentFeatures == null) return null;
    
    switch (featureName) {
      case 'maxCartItems':
        return currentFeatures!.maxCartItems;
      case 'maxWishlistItems':
        return currentFeatures!.maxWishlistItems;
      case 'hasAdvancedSearch':
        return currentFeatures!.hasAdvancedSearch;
      case 'hasPrioritySupport':
        return currentFeatures!.hasPrioritySupport;
      case 'shippingType':
        return currentFeatures!.shippingType;
      default:
        return null;
    }
  }

  // ✅ Reset provider
  void reset() {
    _plans = [];
    _userSubscription = null;
    notifyListeners();
  }
}