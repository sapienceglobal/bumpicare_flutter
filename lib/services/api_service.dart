import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio dio;
  PersistCookieJar? cookieJar;

  // final String baseUrl = "http://192.168.1.6:3000";
  final String baseUrl = "https://bumpicare-backend.vercel.app";
  // final String baseUrl = "http://192.168.1.5:3000";

  final String apiKey = "bumpicare_flutter_2025_secure_key_xyz123abc456";

  ApiService._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(milliseconds: 10000),
        receiveTimeout: const Duration(milliseconds: 10000),
      ),
    );

    _initCookieJar(); // async method ko call kar rahe hain

    // 🔹 Interceptor for adding auth token in headers
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['X-API-Key'] = apiKey;
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept'] = 'application/json';
          return handler.next(options);
        },
      ),
    );
  }

  // ✅ Proper cookie path setup for emulator/device
  Future<void> _initCookieJar() async {
    try {
      Directory dir = await getApplicationDocumentsDirectory();
      cookieJar = PersistCookieJar(
        storage: FileStorage("${dir.path}/.cookies"),
      );
      dio.interceptors.add(CookieManager(cookieJar!));
    } catch (e) {
      print("Cookie init error: $e");
    }
  }

  // ---------------- PRODUCTS ----------------
  Future getProducts({String? search}) async {
    final path = '/api/products/get';
    final query = (search != null && search.isNotEmpty)
        ? {'search': search}
        : null;
    return dio.get(path, queryParameters: query);
  }

  // ✅ Updated getProduct method with proper debugging

  // ✅ Updated getProduct method with proper debugging
  // Add this import at top if needed: import 'package:flutter/foundation.dart';

  Future getProduct(String id) async {
    try {
      final response = await dio.get('/api/products/$id');
      return response;
    } catch (e) {
      print('❌ API Error in getProduct: $e');
      if (e is DioException) {
        print('❌ DioException type: ${e.type}');
        print('❌ DioException message: ${e.message}');
        print('❌ Response data: ${e.response?.data}');
        print('❌ Status code: ${e.response?.statusCode}');
      }
      rethrow;
    }
  }

  Future getAllProducts([String? category]) async {
    final query = category != null ? {'category': category} : null;
    return dio.get('/api/products/get', queryParameters: query);
  }

  //         category
  Future getCategory() async {
    return dio.get('/api/category/get');
  }

  // ---------------- AUTH ----------------
  Future<Response> me() async {
    return dio.get('/api/auth/me');
  }

  Future<Response> register(
    String name,
    String phone,
    String email,
    String password,
  ) async {
    final res = await dio.post(
      '/api/auth/register',
      data: {
        'name': name,
        "phone": phone,
        'email': email,
        'password': password,
      },
    );
    return res;
  }

  Future<Response> login(String email, String password) async {
    final res = await dio.post(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );

    if (res.data != null &&
        res.data['success'] == true &&
        res.data['data']?['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', res.data['data']['token']);
    }

    return res;
  }

  Future<Response> logout() async {
    final res = await dio.post('/api/auth/logout');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    return res;
  }

  // ---------------- CART ----------------
  Future<Response> getCart() => dio.get('/api/cart/get');

  Future<Response> addToCart(
    String productId, {
    int quantity = 1,
    String? selectedColor,
    String? selectedSize,
  }) async {
    final data = {"productId": productId, "quantity": quantity};

    if (selectedColor != null) data["color"] = selectedColor;
    if (selectedSize != null) data["size"] = selectedSize;

    return dio.post('/api/cart/add', data: data);
  }

  Future<Response> removeFromCart(String productId) =>
      dio.post('/api/cart/remove', data: {'productId': productId});

  Future<Response> updateCart(String productId, int quantity) => dio.put(
    '/api/cart/update',
    data: {'productId': productId, 'quantity': quantity},
  );

  // ---------------- WISHLIST ----------------
  Future<Response> getWishlist() => dio.get('/api/wishlist/get');

  Future<Response> addWishlist(String productId) =>
      dio.post('/api/wishlist/add', data: {'productId': productId});

  Future<Response> removeWishlist(String productId) =>
      dio.post('/api/wishlist/remove', data: {'productId': productId});

  // 🔵 Create Razorpay Order
  Future<Response> createRazorpayOrder({required double amount}) async {
    return await dio.post(
      "$baseUrl/api/payment/order",
      data: {"amount": amount},
    );
  }

  // 🔵 Verify Razorpay Payment

  Future<Response> verifyPayment({
    isCart,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    productId,
    quantity,
    address,
    note,
  }) async {
    return await dio.post(
      "$baseUrl/api/payment/verify",
      data: {
        "isCart": isCart,
        "razorpay_order_id": razorpayOrderId,
        "razorpay_payment_id": razorpayPaymentId,
        "razorpay_signature": razorpaySignature,
        "productId": productId,
        "quantity": quantity,
        "address": address,
        "note": note,
      },
    );
  }

  //create single order
  Future<Response> createSingleOrder({
    required String productId,
    required int quantity,
    required Map<String, dynamic>? address,
    required String note,
  }) async {
    return await dio.post(
      "$baseUrl/api/orders/single",
      data: {
        "productId": productId,
        "quantity": quantity,
        "shippingAddress": address,
        "note": note,
      },
    );
  }

  // create full cart order (for checkout)
  Future<Response> createCartOrder({
    required Map<String, dynamic>? address,
    required String note,
  }) async {
    return await dio.post(
      "$baseUrl/api/orders/create",
      data: {"note": note, "shippingAddress": address},
    );
  }

  // 🟢 Get user's own orders
  Future getMyOrders() async {
    return await dio.get("/api/orders/get");
  }

  // 🔵 Get all orders (Admin only)
  Future getAllOrders() async {
    return await dio.get("/api/orders/getAll");
  }

  // 🟡 Update order status (Admin only)
  Future<Response> updateOrderStatus({
    required String id,
    required String status,
  }) async {
    return await dio.post(
      "/api/orders/update-status",
      data: {"id": id, "status": status},
    );
  }

  // Cancel order
  Future<Response> cancelOrder(String orderId) async {
    return await dio.post("/api/orders/cancel", data: {"orderId": orderId});
  }

  // --- Reviews ---
  Future<Response> getReviews(String productId) async {
    return await dio.get("/api/reviews/get/$productId");
  }

  // Future<Response> addReview(
  //   String productId,
  //   int rating,
  //   String comment,
  // ) async {
  //   return await dio.post(
  //     "/api/reviews/add",
  //     data: {"productId": productId, "rating": rating, "comment": comment},
  //   );
  // }

  Future<Response> addReview(
    String productId,
    int rating,
    String comment,
    List<File> images,
  ) async {
    FormData formData = FormData.fromMap({
      "productId": productId,
      "rating": rating,
      "comment": comment,
    });

    for (var i = 0; i < images.length; i++) {
      final file = await MultipartFile.fromFile(
        images[i].path,
        filename: "image_$i.jpg",
      );
      formData.files.add(MapEntry("images", file));
    }

    return await dio.post("/api/reviews/add", data: formData);
  }

  Future<Response> updateReview(
    String reviewId,
    int rating,
    String comment,
  ) async {
    return await dio.put(
      "/api/reviews/update",
      data: {"reviewId": reviewId, "rating": rating, "comment": comment},
    );
  }

  Future<Response> deleteReview(String reviewId) async {
    return await dio.delete(
      "/api/reviews/delete",
      queryParameters: {"id": reviewId},
    );
  }

  // ✅ Get all addresses
  Future<Response> getAddresses() async {
    return await dio.get('/api/users/address');
  }

  // ✅ Add address
  Future<Response> addAddress(Map<String, dynamic> data) async {
    return await dio.post('/api/users/address', data: data);
  }

  Future<Response> selectAddress(String id) async {
    return dio.patch('/api/users/address/$id/select');
  }

  // ✅ Edit address
  Future<Response> editAddress(
    String id,
    Map<String, dynamic> updatedData,
  ) async {
    return await dio.put('/api/users/address/$id', data: updatedData);
  }

  // ✅ Delete address
  Future<Response> deleteAddress(String id) async {
    return await dio.delete('/api/users/address/$id');
  }

  // ============================================
  // Add these methods to your existing ApiService class
  // in lib/services/api_service.dart
  // ============================================

  // ---------------- SUBSCRIPTION ----------------

  // Get all active plans (Public)
  Future<Response> getActivePlans() async {
    return dio.get('/api/subscription/plans');
  }

  // Get my subscription (User - Protected)
  Future<Response> getMySubscription() async {
    return dio.get('/api/subscription/my-subscription');
  }

  // Subscribe to a plan (User - Protected)
  Future<Response> subscribeToPlan({
    required String planId,
    String? paymentId,
    String? razorpayOrderId,
    String? razorpaySignature,
  }) async {
    return dio.post(
      '/api/subscription/subscribe',
      data: {
        'planId': planId,
        if (paymentId != null) 'paymentId': paymentId,
        if (razorpayOrderId != null) 'razorpayOrderId': razorpayOrderId,
        if (razorpaySignature != null) 'razorpaySignature': razorpaySignature,
      },
    );
  }

  // Check if user can add to cart (based on subscription limit)
  Future<Response> checkCartLimit() async {
    return dio.get('/api/subscription/check-cart-limit');
  }

  // Check if user can add to wishlist (based on subscription limit)
  Future<Response> checkWishlistLimit() async {
    return dio.get('/api/subscription/check-wishlist-limit');
  }

  // ============================================
  // ADMIN - Subscription Management
  // ============================================

  // Get all plans (Admin)
  Future<Response> getAllPlans() async {
    return dio.get('/api/subscription/plans');
  }

  // Create plan (Admin)
  Future<Response> createPlan(Map<String, dynamic> planData) async {
    return dio.post('/api/subscription/plans', data: planData);
  }

  // Update plan (Admin)
  Future<Response> updatePlan(String planId, Map<String, dynamic> data) async {
    return dio.put('/api/subscription/plans/$planId', data: data);
  }

  // Delete plan (Admin)
  Future<Response> deletePlan(String planId) async {
    return dio.delete('/api/subscription/plans/$planId');
  }

  // Toggle plan status (Admin)
  Future<Response> togglePlanStatus(String planId) async {
    return dio.patch('/api/subscription/$planId/toggle');
  }

  // Get all user subscriptions (Admin)
  Future<Response> getAllUserSubscriptions({
    int page = 1,
    int limit = 20,
    String? status,
  }) async {
    return dio.get(
      '/api/subscription/user-subscriptions',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status,
      },
    );
  }

  // Assign subscription to user (Admin)
  Future<Response> assignSubscription({
    required String userId,
    required String planId,
    int? duration,
  }) async {
    return dio.post(
      '/api/subscription/assign-subscription',
      data: {
        'userId': userId,
        'planId': planId,
        if (duration != null) 'duration': duration,
      },
    );
  }

  // Cancel user subscription (Admin)
  Future<Response> cancelUserSubscription(String userId) async {
    return dio.patch('/api/subscription/cancel-subscription/$userId');
  }

  Future<Response> updateUsage({
    int? cartCount,
    int? wishlistCount,
    int? ordersCount,
  }) async {
    final data = {};

    if (cartCount != null) data["cartCount"] = cartCount;
    if (wishlistCount != null) data["wishlistCount"] = wishlistCount;
    if (ordersCount != null) data["ordersCount"] = ordersCount;

    try {
      final res = await dio.post("/subscription/update-usage", data: data);

      return res;
    } catch (e) {
      print("❌ updateUsage Error: $e");
      rethrow;
    }
  }

  // ✅ Get Active Coupons
  Future<Response> getActiveCoupons() async {
    return await dio.get('/api/coupons/active');
  }

  // ✅ Apply Coupon
  Future<Response> applyCoupon(String code, double cartTotal) async {
    return await dio.post(
      '/api/coupons/apply',
      data: {'code': code, 'cartTotal': cartTotal},
    );
  }

  // ✅ Remove Coupon
  Future<Response> removeCoupon() async {
    return await dio.post('/api/coupons/remove');
  }
}
