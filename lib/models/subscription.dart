// ============================================
// 📁 lib/models/subscription.dart
// ============================================

class SubscriptionFeatures {
  final int maxCartItems;
  final int maxWishlistItems;
  final int maxOrdersPerMonth;
  final bool canBulkOrder;
  final int maxBulkOrderItems;
  final bool canViewAllProducts;
  final int maxProductViews;
  final bool hasAdvancedSearch;
  final bool hasAdvancedFilters;
  final bool canSaveSearches;
  final String shippingType;
  final double freeShippingAbove;
  final bool hasPrioritySupport;
  final bool hasDedicatedManager;
  final String supportResponseTime;
  final bool hasApiAccess;
  final bool canExportData;
  final bool hasAnalyticsDashboard;
  final bool canScheduleOrders;
  final bool hasWhiteLabel;
  final int maxDiscountPercent;
  final bool canStackCoupons;
  final int returnWindow;
  final bool hasEasyReturns;

  SubscriptionFeatures({
    required this.maxCartItems,
    required this.maxWishlistItems,
    required this.maxOrdersPerMonth,
    required this.canBulkOrder,
    required this.maxBulkOrderItems,
    required this.canViewAllProducts,
    required this.maxProductViews,
    required this.hasAdvancedSearch,
    required this.hasAdvancedFilters,
    required this.canSaveSearches,
    required this.shippingType,
    required this.freeShippingAbove,
    required this.hasPrioritySupport,
    required this.hasDedicatedManager,
    required this.supportResponseTime,
    required this.hasApiAccess,
    required this.canExportData,
    required this.hasAnalyticsDashboard,
    required this.canScheduleOrders,
    required this.hasWhiteLabel,
    required this.maxDiscountPercent,
    required this.canStackCoupons,
    required this.returnWindow,
    required this.hasEasyReturns,
  });

  factory SubscriptionFeatures.fromJson(Map<String, dynamic> json) {
    return SubscriptionFeatures(
      maxCartItems: json['maxCartItems'] ?? 5,
      maxWishlistItems: json['maxWishlistItems'] ?? 10,
      maxOrdersPerMonth: json['maxOrdersPerMonth'] ?? 10,
      canBulkOrder: json['canBulkOrder'] ?? false,
      maxBulkOrderItems: json['maxBulkOrderItems'] ?? 0,
      canViewAllProducts: json['canViewAllProducts'] ?? true,
      maxProductViews: json['maxProductViews'] ?? -1,
      hasAdvancedSearch: json['hasAdvancedSearch'] ?? false,
      hasAdvancedFilters: json['hasAdvancedFilters'] ?? false,
      canSaveSearches: json['canSaveSearches'] ?? false,
      shippingType: json['shippingType'] ?? 'standard',
      freeShippingAbove: (json['freeShippingAbove'] ?? 999).toDouble(),
      hasPrioritySupport: json['hasPrioritySupport'] ?? false,
      hasDedicatedManager: json['hasDedicatedManager'] ?? false,
      supportResponseTime: json['supportResponseTime'] ?? '24-48hrs',
      hasApiAccess: json['hasApiAccess'] ?? false,
      canExportData: json['canExportData'] ?? false,
      hasAnalyticsDashboard: json['hasAnalyticsDashboard'] ?? false,
      canScheduleOrders: json['canScheduleOrders'] ?? false,
      hasWhiteLabel: json['hasWhiteLabel'] ?? false,
      maxDiscountPercent: json['maxDiscountPercent'] ?? 10,
      canStackCoupons: json['canStackCoupons'] ?? false,
      returnWindow: json['returnWindow'] ?? 7,
      hasEasyReturns: json['hasEasyReturns'] ?? false,
    );
  }
}

class SubscriptionPlan {
  final String id;
  final String name;
  final String displayName;
  final String description;
  final String? tagline;
  final double price;
  final String currency;
  final int duration;
  final String billingCycle;
  final SubscriptionFeatures features;
  final String color;
  final String icon;
  final String? badge;
  final bool isActive;
  final bool isDefault;
  final int displayOrder;

  SubscriptionPlan({
    required this.id,
    required this.name,
    required this.displayName,
    required this.description,
    this.tagline,
    required this.price,
    required this.currency,
    required this.duration,
    required this.billingCycle,
    required this.features,
    required this.color,
    required this.icon,
    this.badge,
    required this.isActive,
    required this.isDefault,
    required this.displayOrder,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      description: json['description'] ?? '',
      tagline: json['tagline'],
      price: (json['price'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'INR',
      duration: json['duration'] ?? 30,
      billingCycle: json['billingCycle'] ?? 'monthly',
      features: SubscriptionFeatures.fromJson(json['features'] ?? {}),
      color: json['color'] ?? '#14b8a6',
      icon: json['icon'] ?? 'Package',
      badge: json['badge'],
      isActive: json['isActive'] ?? true,
      isDefault: json['isDefault'] ?? false,
      displayOrder: json['displayOrder'] ?? 0,
    );
  }
}

class SubscriptionHistory {
  final String planId;
  final DateTime startDate;
  final DateTime endDate;
  final double amount;
  final String? paymentId;
  final String status;

  SubscriptionHistory({
    required this.planId,
    required this.startDate,
    required this.endDate,
    required this.amount,
    this.paymentId,
    required this.status,
  });

  factory SubscriptionHistory.fromJson(Map<String, dynamic> json) {
    return SubscriptionHistory(
      planId: json['plan'] ?? '',
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      amount: (json['amount'] ?? 0).toDouble(),
      paymentId: json['paymentId'],
      status: json['status'] ?? 'active',
    );
  }
}

class UserSubscription {
  final String id;
  final String userId;
  final SubscriptionPlan currentPlan;
  final DateTime startDate;
  final DateTime endDate;
  final String status;
  final bool autoRenew;
  final String? razorpaySubscriptionId;
  final String? lastPaymentId;
  final double lastPaymentAmount;
  final DateTime? lastPaymentDate;
  final SubscriptionUsage usage;
  final DateTime? trialEndsAt;
  final bool hadTrial;
  final List<SubscriptionHistory> history;

  UserSubscription({
    required this.id,
    required this.userId,
    required this.currentPlan,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.autoRenew,
    this.razorpaySubscriptionId,
    this.lastPaymentId,
    required this.lastPaymentAmount,
    this.lastPaymentDate,
    required this.usage,
    this.trialEndsAt,
    required this.hadTrial,
    required this.history,
  });

  bool get isExpired => endDate.isBefore(DateTime.now());

  int get daysRemaining {
    if (isExpired) return 0;
    return endDate.difference(DateTime.now()).inDays;
  }

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    return UserSubscription(
      id: json['_id'] ?? '',
      userId: json['user'] ?? '',
      currentPlan: SubscriptionPlan.fromJson(json['currentPlan'] ?? {}),
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      status: json['status'] ?? 'active',
      autoRenew: json['autoRenew'] ?? false,
      razorpaySubscriptionId: json['razorpaySubscriptionId'],
      lastPaymentId: json['lastPaymentId'],
      lastPaymentAmount: (json['lastPaymentAmount'] ?? 0).toDouble(),
      lastPaymentDate: json['lastPaymentDate'] != null
          ? DateTime.parse(json['lastPaymentDate'])
          : null,
      usage: SubscriptionUsage.fromJson(json['usage'] ?? {}),
      trialEndsAt: json['trialEndsAt'] != null
          ? DateTime.parse(json['trialEndsAt'])
          : null,
      hadTrial: json['hadTrial'] ?? false,
      history: (json['history'] as List? ?? [])
          .map((e) => SubscriptionHistory.fromJson(e))
          .toList(),
    );
  }
}

class SubscriptionUsage {
  int cartItemsUsed;
  int wishlistItemsUsed;
  int ordersThisMonth;
  int productViewsToday;
  DateTime lastResetDate;

  SubscriptionUsage({
    required this.cartItemsUsed,
    required this.wishlistItemsUsed,
    required this.ordersThisMonth,
    required this.productViewsToday,
    required this.lastResetDate,
  });

  factory SubscriptionUsage.fromJson(Map<String, dynamic> json) {
    return SubscriptionUsage(
      cartItemsUsed: json['cartItemsUsed'] ?? 0,
      wishlistItemsUsed: json['wishlistItemsUsed'] ?? 0,
      ordersThisMonth: json['ordersThisMonth'] ?? 0,
      productViewsToday: json['productViewsToday'] ?? 0,
      lastResetDate: DateTime.parse(
        json['lastResetDate'] ?? DateTime.now().toString(),
      ),
    );
  }
}
