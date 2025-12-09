// models/coupon.dart

class Coupon {
  final String id;
  final String code;
  final String description;
  final String discountType; // percentage or fixed
  final double discountValue;
  final double minOrderValue;
  final double? maxDiscountAmount;
  final DateTime endDate;

  Coupon({
    required this.id,
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.minOrderValue,
    this.maxDiscountAmount,
    required this.endDate,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) => Coupon(
        id: json['_id'] ?? '',
        code: json['code'] ?? '',
        description: json['description'] ?? '',
        discountType: json['discountType'] ?? 'percentage',
        discountValue: (json['discountValue'] ?? 0).toDouble(),
        minOrderValue: (json['minOrderValue'] ?? 0).toDouble(),
        maxDiscountAmount: json['maxDiscountAmount']?.toDouble(),
        endDate: DateTime.parse(json['endDate']),
      );

  String get discountText {
    if (discountType == 'percentage') {
      return '${discountValue.toInt()}% OFF';
    } else {
      return '₹${discountValue.toInt()} OFF';
    }
  }

  String get validUntil {
    final now = DateTime.now();
    final diff = endDate.difference(now);
    
    if (diff.inDays > 0) {
      return 'Valid for ${diff.inDays} days';
    } else if (diff.inHours > 0) {
      return 'Valid for ${diff.inHours} hours';
    } else {
      return 'Expiring soon';
    }
  }
}