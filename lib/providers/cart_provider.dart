// providers/cart_provider.dart

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/coupon.dart';

class CartProvider extends ChangeNotifier {
  final ApiService api = ApiService();
  List<dynamic> items = [];
  bool loading = false;

  // ✅ Coupon State
  String? appliedCouponCode;
  double couponDiscount = 0.0;
  Map<String, dynamic>? couponDetails;

  CartProvider() {
    fetchCart();
  }

  Future<void> fetchCart() async {
    loading = true;
    notifyListeners();
    try {
      final res = await api.getCart();

      if (res.statusCode == 200 && res.data['success'] == true) {
        final cartData = res.data['data'];
        items = cartData != null ? cartData['items'] ?? [] : [];
      } else {
        items = [];
      }
    } catch (e) {
      print("❌ FetchCart Error: $e");
      items = [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> addToCart(
    String productId, {
    int quantity = 1,
    String? selectedColor,
    String? selectedSize,
  }) async {
    try {
      final res = await api.addToCart(
        productId,
        quantity: quantity,
        selectedColor: selectedColor,
        selectedSize: selectedSize,
      );

      if (res.statusCode == 200 && res.data['success'] == true) {
        final cartData = res.data['data'];
        items = cartData != null ? cartData['items'] ?? [] : [];
        notifyListeners();
      }
    } catch (e) {
      print("❌ AddToCart Error: $e");
      rethrow;
    }
  }

  Future<void> removeFromCart(String productId) async {
    try {
      final res = await api.removeFromCart(productId);

      if (res.statusCode == 200 && res.data['success'] == true) {
        final cartData = res.data['data'];
        items = cartData != null ? cartData['items'] ?? [] : [];
        notifyListeners();
      }
    } catch (e) {
      print("❌ RemoveFromCart Error: $e");
      rethrow;
    }
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    final index = items.indexWhere((item) =>
        item['product']['_id'] == productId ||
        item['product']['id'] == productId);

    if (index != -1) {
      final oldQty = items[index]['quantity'];
      items[index]['quantity'] = quantity;
      notifyListeners();

      try {
        final res = await api.updateCart(productId, quantity);

        if (res.statusCode == 200 && res.data['success'] == true) {
          final cartData = res.data['data'];
          items = cartData != null ? cartData['items'] ?? [] : [];
        } else {
          items[index]['quantity'] = oldQty;
        }
      } catch (e) {
        items[index]['quantity'] = oldQty;
      } finally {
        notifyListeners();
      }
    }
  }

  // ✅ Apply Coupon
  Future<String?> applyCoupon(String code) async {
    try {
      final res = await api.applyCoupon(code, totalPrice);

      if (res.statusCode == 200 && res.data['success'] == true) {
        final data = res.data['data'];
        appliedCouponCode = data['couponCode'];
        couponDiscount = (data['discountAmount'] ?? 0).toDouble();
        couponDetails = data;
        notifyListeners();
        return null; // Success
      } else {
        return res.data['message'] ?? 'Failed to apply coupon';
      }
    } catch (e) {
      if (e.toString().contains('400')) {
        // Extract error message from DioException
        return 'Invalid coupon or requirements not met';
      }
      return 'Error applying coupon';
    }
  }

  // ✅ Remove Coupon
  void removeCoupon() {
    appliedCouponCode = null;
    couponDiscount = 0.0;
    couponDetails = null;
    notifyListeners();
  }

  int get totalItems =>
      items.fold<int>(0, (sum, item) => sum + (item['quantity'] ?? 0) as int);

  double get totalPrice => items.fold(
        0.0,
        (sum, item) =>
            sum + ((item['product']['price'] ?? 0) * (item['quantity'] ?? 0)),
      );

  // ✅ Final price after coupon
  double get finalPrice => totalPrice - couponDiscount;
}