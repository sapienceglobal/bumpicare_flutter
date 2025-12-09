import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WishlistProvider extends ChangeNotifier {
  final ApiService api = ApiService();
  List<dynamic> items = [];
  bool loading = false;

  WishlistProvider() {
    fetchWishlist();
  }
  int get totalItems => items.length;

  /// ✅ Fetch all wishlist items
  Future<void> fetchWishlist() async {
    loading = true;
    notifyListeners();
    try {
      final res = await api.getWishlist();
      // print("🟢 wishlist response: ${res}");

      if (res.statusCode == 200 && res.data['success'] == true) {
        items = res.data['data'] ?? [];
      } else {
        items = [];
      }
    } catch (e) {
      print("❌ Wishlist fetch error: $e");
      items = [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// ✅ Add product to wishlist
  Future<void> add(String productId) async {
    try {
      final res = await api.addWishlist(productId);
      if (res.statusCode == 200 && res.data['success'] == true) {
        // ⭐ Fix: always refresh correct count
        await fetchWishlist();
      }
    } catch (e) {
      print("❌ Add wishlist error: $e");
    }
  }

  /// ✅ Remove product from wishlist
  Future<void> remove(String productId) async {
    try {
      final res = await api.removeWishlist(productId);
      if (res.statusCode == 200 && res.data['success'] == true) {
        await fetchWishlist(); // already correct
      }
    } catch (e) {
      print("❌ Remove wishlist error: $e");
    }
  }

  /// ✅ Check if product is in wishlist
  bool contains(String productId) {
    return items.any((p) {
      if (p is Map) {
        return (p['_id'] ?? p['id'] ?? '') == productId;
      } else if (p is String) {
        return p == productId;
      } else {
        return false;
      }
    });
  }
}
